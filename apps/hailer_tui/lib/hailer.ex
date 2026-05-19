defmodule Hailer do
  @moduledoc """
  hailer_tui: the operator-facing TUI.

  Call `Hailer.run/0` from iex to open the messenger console. The TUI is
  a polling render loop similar to axed's Patchbay; an input-reader
  subprocess handles key events.

  Tonight the UI is intentionally a stub — it shows the local identity,
  list of contacts, and the most recent inbound messages, refreshing
  every second. Compose-and-send and the four-pane mode-switching layout
  land in the next iteration.
  """

  import Ecto.Query, only: [from: 2]

  alias Hailer.{Contacts, Messages}

  @tick_ms 1_000

  def run do
    HailerNet.Inbox.subscribe()
    IO.write(IO.ANSI.clear() <> IO.ANSI.home())

    parent = self()
    reader = spawn_link(fn -> input_loop(parent) end)

    loop(reader)
  after
    IO.write(IO.ANSI.reset() <> "\e[?25h")
  end

  # ==========================================================================
  # Render loop
  # ==========================================================================

  defp loop(reader) do
    render()

    receive do
      :hailer_quit ->
        Process.exit(reader, :kill)
        :ok

      {:hailer_inbound, _msg} ->
        # An inbound message arrived; just loop and re-render. The next
        # tick will pick up the new state from the DB.
        loop(reader)
    after
      @tick_ms -> loop(reader)
    end
  end

  defp input_loop(parent) do
    case IO.getn("", 1) do
      :eof -> :ok
      {:error, _} -> :ok
      "q" -> send(parent, :hailer_quit)
      "Q" -> send(parent, :hailer_quit)
      _ -> input_loop(parent)
    end
  end

  # ==========================================================================
  # Rendering
  # ==========================================================================

  defp render do
    IO.write(IO.ANSI.home())

    header = header_block()
    contacts = contacts_block()
    recent = recent_block()
    footer = footer_block()

    rows = [header, "", contacts, "", recent, "", footer]
    IO.write([Owl.Data.unlines(rows), "\n"])
  end

  defp header_block do
    hash = HailerNet.LXMF.local_destination_hash()
    hex = if hash, do: Base.encode16(hash, case: :lower), else: "(no identity)"
    name = Application.get_env(:hailer_net, :display_name, "Anon")

    " hailer 0.1.0 — #{name} — #{hex}"
  end

  defp contacts_block do
    rows =
      case Contacts.list() do
        [] ->
          ["  no contacts yet — add one with Hailer.add_contact/2"]

        contacts ->
          for c <- contacts do
            tag = String.pad_trailing(c.display_name || "(unnamed)", 24)
            hex = Base.encode16(c.hash, case: :lower)
            "  #{tag} #{String.slice(hex, 0, 12)}…"
          end
      end

    Owl.Box.new(Owl.Data.unlines(rows), title: "Contacts", border_style: :solid_rounded)
  end

  defp recent_block do
    rows =
      Hailer.Repo.all(
        from m in Hailer.Message,
          order_by: [desc: m.inserted_at],
          limit: 10
      )
      |> Enum.reverse()
      |> Enum.map(&format_message/1)

    rows = if rows == [], do: ["  (no messages yet)"], else: rows

    Owl.Box.new(Owl.Data.unlines(rows), title: "Recent", border_style: :solid_rounded)
  end

  defp format_message(%Hailer.Message{} = m) do
    arrow = if m.direction == :inbound, do: "←", else: "→"
    ts = m.inserted_at |> Calendar.strftime("%H:%M:%S")
    preview = (m.content || "") |> String.slice(0, 60)
    "  #{ts}  #{arrow}  #{preview}"
  end

  defp footer_block do
    Owl.Data.tag(
      " [q]uit — more interactive keys coming soon ",
      :light_black
    )
  end

  # ==========================================================================
  # Convenience helpers (call these from iex while the TUI is closed)
  # ==========================================================================

  @doc """
  Add a contact by hex-encoded hash. Lower-case or upper-case both fine.
  """
  def add_contact(hex_hash, display_name) do
    case Base.decode16(hex_hash, case: :mixed) do
      {:ok, hash} when byte_size(hash) == 16 ->
        Contacts.upsert(hash, %{display_name: display_name, source: "manual"})

      _ ->
        {:error, :invalid_hash}
    end
  end

  @doc """
  Send a message by hex-encoded destination hash. Named `send_to` to avoid clashing with Kernel.send/2. The recipient must
  already be reachable via the connected transport node.
  """
  def send_to(hex_hash, content) do
    with {:ok, hash} <- Base.decode16(hex_hash, case: :mixed),
         16 <- byte_size(hash),
         {:ok, contact} <- Contacts.upsert(hash, %{}),
         {:ok, lxmf_hash} <- HailerNet.LXMF.send(hash, content) do
      Messages.insert(%{
        contact_id: contact.id,
        direction: :outbound,
        status: :sent,
        lxmf_hash: lxmf_hash,
        content: content,
        sent_at: DateTime.utc_now() |> DateTime.truncate(:second)
      })
    end
  end
end
