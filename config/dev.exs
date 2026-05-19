import Config

# Dev defaults — SQLite database at ./hailer-dev.db
data_dir = System.get_env("HAILER_DATA_DIR") || Path.expand("..", __DIR__)
File.mkdir_p!(data_dir)

config :hailer_core, Hailer.Repo,
  database: Path.join(data_dir, "hailer-dev.db"),
  pool_size: 5,
  show_sensitive_data_on_connection_error: true

config :hailer_net, data_dir: data_dir

config :logger, level: :debug

# Network defaults — wire to local axed by default
config :hailer_net,
  transport_node: %{
    host: "127.0.0.1",
    port: 4965
  },
  display_name: System.get_env("HAILER_NAME") || "Anon"
