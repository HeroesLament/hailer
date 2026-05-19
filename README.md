# Hailer

An LXMF messenger client for Reticulum, written in Elixir/OTP.

Connects to a Reticulum Transport Node (typically [axed](https://codeberg.org/heroeslament/axed))
as a TCP peer, generates and persists a local identity, registers it as
an LXMF delivery destination, and sends/receives messages with persistent
storage in SQLite.

## Status

Early development. v0.1 targets:

- ✅ Persistent local identity (SQLite)
- ✅ Persistent contacts and messages (SQLite)
- ✅ Embedded reticulum_ex + lxmf_ex stack
- ✅ Direct delivery to known destinations
- 🚧 Minimum-viable Owl TUI
- ⏭️ Compose-and-send keybindings in the TUI
- ⏭️ Announces-discovered contacts
- ⏭️ Multiple identities
- ⏭️ Propagation node support
- ⏭️ Attachments
- ⏭️ Delivery receipts

## Quickstart

Requires Elixir 1.16+, Erlang/OTP 26+, and a running Reticulum Transport
Node listening on `127.0.0.1:4965` (the default `axed` port).

```bash
mix setup       # deps + create + migrate
iex -S mix
```

In iex:

```elixir
# Open the (placeholder) TUI
Hailer.run()

# In another hailer, send a message to the first one's hash:
Hailer.add_contact("a1b2c3d4...", "Alice")
Hailer.send_to("a1b2c3d4...", "Hello over Reticulum")
```

## Architecture

Three umbrella apps:

- **hailer_core** — Ecto + SQLite. Schema and public data API.
  Identities, Contacts, Messages.
- **hailer_net** — Embeds reticulum_ex and lxmf_ex. Brings up RNS with
  a TCP client to the configured transport node, registers our LXMF
  delivery destination, bridges inbound messages to the persistence
  layer via `HailerNet.Inbox`.
- **hailer_tui** — Owl-based operator console.

## License

TBD.
