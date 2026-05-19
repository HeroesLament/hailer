# Three-Node Mesh — Hailer Side

Three hailer instances designed to pair with axed's three-node-mesh
example (see ../axed/examples/three-node-mesh/ in the matching axed
checkout).

Each hailer connects to one axed transit node:

```
hailer-a (Anon)   → axed-1 on TCP 4965
hailer-b (Bob)    → axed-2 on TCP 4966
hailer-c (Carol)  → axed-3 on TCP 4967
```

## Running

From the hailer repository root, in three separate terminals (after
all three axeds are up):

```bash
# Terminal 1 — Anon
HAILER_DATA_DIR=$PWD/hailer-a HAILER_NAME=Anon \
  HAILER_TRANSPORT_PORT=4965 \
  iex --name hailer-a@127.0.0.1 -S mix

# Terminal 2 — Bob
HAILER_DATA_DIR=$PWD/hailer-b HAILER_NAME=Bob \
  HAILER_TRANSPORT_PORT=4966 \
  iex --name hailer-b@127.0.0.1 -S mix

# Terminal 3 — Carol
HAILER_DATA_DIR=$PWD/hailer-c HAILER_NAME=Carol \
  HAILER_TRANSPORT_PORT=4967 \
  iex --name hailer-c@127.0.0.1 -S mix
```

Each hailer announces its LXMF destination on boot. After ~30 seconds
the three transit nodes will have propagated all three destinations
across the mesh.

## Sending a message

In any hailer's iex, get the recipient's LXMF destination hash from
their startup log (look for "LXMF delivery destination: ..."), then:

```elixir
Hailer.send_to("<recipient-hash>", "Hello over the three-node mesh")
```

The message traverses the appropriate two-axed transit path. Check
the recipient's inbox:

```elixir
# In the recipient's iex
Hailer.Repo.all(Hailer.Message)
|> Enum.filter(& &1.direction == :inbound)
```
