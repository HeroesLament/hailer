import Config

config :hailer_core, Hailer.Repo,
  database: Path.expand("../hailer-test.db", __DIR__),
  pool: Ecto.Adapters.SQL.Sandbox

config :logger, level: :warning
