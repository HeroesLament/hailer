import Config

to_int = fn
  nil, default -> default
  s, _default -> String.to_integer(s)
end

if config_env() == :prod do
  data_dir =
    System.get_env("HAILER_DATA_DIR") ||
      Path.join(System.user_home!(), ".hailer")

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
end
