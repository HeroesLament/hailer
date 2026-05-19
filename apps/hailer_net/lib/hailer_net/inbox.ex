defmodule HailerNet.Inbox do
  @moduledoc """
  Inbound LXMF delivery handler.

  Implements `LXMF.Handler.handle_delivery/2`. When LXMF.Router receives
  a message destined for our local identity, it invokes this module.

  We:
    1. Upsert the source as a Contact if not known.
    2. Dedupe by lxmf_hash — drop if already seen.
    3. Persist the message.
    4. Broadcast to any subscribed processes (the TUI).

  Subscribers register via `subscribe/0` and receive
    {:hailer_inbound, %Hailer.Message{}}
  """

  @behaviour LXMF.Handler

  use GenServer
  require Logger

  alias Hailer.{Contacts, Messages}

  @registry __MODULE__.Registry

  # ==========================================================================
  # Public API
  # ==========================================================================

  def start_link(opts \\ []) do
    case Registry.start_link(keys: :duplicate, name: @registry) do
      {:ok, pid} -> {:ok, pid}
      {:error, {:already_started, pid}} -> {:ok, pid}
    end
  end

  def child_spec(_arg) do
    %{
      id: __MODULE__,
      start: {__MODULE__, :start_link, []},
      type: :supervisor
    }
  end

  @doc "Subscribe the caller to inbound message notifications."
  def subscribe do
    Registry.register(@registry, :inbound, [])
  end

  @doc "Unsubscribe the caller."
  def unsubscribe do
    Registry.unregister(@registry, :inbound)
  end

  # ==========================================================================
  # LXMF.Handler
  # ==========================================================================

  @impl LXMF.Handler
  def handle_delivery(%LXMF.Message{} = lxmf_message, _destination_hash) do
    case ingest(lxmf_message) do
      {:ok, message} ->
        broadcast(message)
        :ok

      {:error, reason} ->
        Logger.warning("inbox: failed to ingest message: #{inspect(reason)}")
        {:error, reason}
    end
  end

  # Optional callback — we don't track outbound status here for now.
  def handle_status(_message_id, _status), do: :ok

  # ==========================================================================
  # Internals
  # ==========================================================================

  defp ingest(%LXMF.Message{} = lxmf_message) do
    lxmf_hash = lxmf_message.hash
    source_hash = LXMF.Message.source_hash(lxmf_message)

    cond do
      Messages.known?(lxmf_hash) ->
        {:error, :duplicate}

      true ->
        with {:ok, contact} <- Contacts.upsert(source_hash, %{}),
             {:ok, _} <- Contacts.touch(contact),
             {:ok, message} <- persist(contact, lxmf_message) do
          {:ok, message}
        end
    end
  end

  defp persist(contact, lxmf_message) do
    Messages.insert(%{
      contact_id: contact.id,
      direction: :inbound,
      status: :received,
      lxmf_hash: lxmf_message.hash,
      content: lxmf_message.content,
      title: lxmf_message.title,
      received_at: DateTime.utc_now() |> DateTime.truncate(:second)
    })
  end

  defp broadcast(message) do
    Registry.dispatch(@registry, :inbound, fn entries ->
      for {pid, _} <- entries, do: send(pid, {:hailer_inbound, message})
    end)
  end
end
