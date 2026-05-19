defmodule HailerNet.LXMF do
  @moduledoc """
  LXMF lifecycle.

  After RNS is up:
    1. Load or create the local identity (Hailer.Identities.ensure_default).
    2. Start LXMF.Router with our Inbox module as the delivery handler.
    3. Register the identity, which creates the delivery destination and
       announces it on the network.
    4. Expose `send/2` for the TUI to call.
  """

  use GenServer
  require Logger

  alias Hailer.Identities

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @doc """
  Send a message to a destination hash. Stores nothing locally; the caller
  is responsible for persisting via Hailer.Messages first if it wants a
  record.

  Returns {:ok, lxmf_hash} on queued, {:error, reason} on failure.
  """
  @spec send(binary(), String.t(), keyword()) :: {:ok, binary()} | {:error, term()}
  def send(destination_hash, content, opts \\ []) do
    GenServer.call(__MODULE__, {:send, destination_hash, content, opts})
  end

  @doc "Returns the local identity's delivery destination hash."
  @spec local_destination_hash() :: binary() | nil
  def local_destination_hash do
    GenServer.call(__MODULE__, :local_destination_hash)
  end

  @doc "Returns the local identity's destination record."
  @spec local_destination() :: term() | nil
  def local_destination do
    GenServer.call(__MODULE__, :local_destination)
  end

  # ==========================================================================
  # GenServer
  # ==========================================================================

  @impl true
  def init(_opts) do
    display_name = Application.get_env(:hailer_net, :display_name, "Anon")
    {:ok, _identity_row, rns_identity} = Identities.ensure_default(display_name: display_name)

    {:ok, _router_pid} =
      LXMF.Router.start_link(
        handler: HailerNet.Inbox,
        storage_path: storage_path()
      )

    {:ok, destination} =
      LXMF.Router.register_identity(LXMF.Router, rns_identity,
        display_name: display_name,
        announce: true
      )

    destination_hash = RNS.Destination.hash(destination)
    hex = Base.encode16(destination_hash, case: :lower)
    Logger.info("LXMF delivery destination: #{hex}")

    {:ok, %{rns_identity: rns_identity, destination: destination, destination_hash: destination_hash}}
  end

  @impl true
  def handle_call({:send, dest_hash, content, opts}, _from, state) do
    title = Keyword.get(opts, :title)
    desired_method = Keyword.get(opts, :desired_method, :direct)

    message =
      LXMF.Message.new(dest_hash, state.destination, content,
        title: title,
        desired_method: desired_method
      )

    case LXMF.Router.send(LXMF.Router, message) do
      {:ok, lxmf_hash} -> {:reply, {:ok, lxmf_hash}, state}
      {:error, reason} -> {:reply, {:error, reason}, state}
    end
  end

  def handle_call(:local_destination_hash, _from, state) do
    {:reply, state.destination_hash, state}
  end

  def handle_call(:local_destination, _from, state) do
    {:reply, state.destination, state}
  end

  defp storage_path do
    Application.get_env(:hailer_net, :data_dir, Path.expand("~/.hailer"))
    |> Path.join("lxmf")
  end
end
