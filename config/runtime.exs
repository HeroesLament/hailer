import Config

# Runtime configuration for hailer. Honors environment variables in
# both dev and prod, so multiple hailer instances can run side-by-side
# on one machine (each pointing at a different data dir and a different
# transport node port).

to_int = fn
  nil, default -> default
  s, _default -> String.to_integer(s)
end

data_dir =
  System.get_env("HAILER_DATA_DIR") ||
    if config_env() == :prod do
      Path.join(System.user_home!(), ".hailer")
    else
      Path.join(File.cwd!(), "hailer-dev")
    end

File.mkdir_p!(data_dir)

config :hailer_core, Hailer.Repo,
  database: Path.join(data_dir, "hailer.db"),
  pool_size: 5

host = System.get_env("HAILER_TRANSPORT_HOST") || "127.0.0.1"
port = to_int.(System.get_env("HAILER_TRANSPORT_PORT"), 4965)

config :hailer_net,
  transport_node: %{host: host, port: port},
  display_name: System.get_env("HAILER_NAME") || "Anon",
  data_dir: data_dir
