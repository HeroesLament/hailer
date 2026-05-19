defmodule HailerCore.MixProject do
  use Mix.Project

  def project do
    [
      app: :hailer_core,
      version: "0.1.0",
      build_path: "../../_build",
      config_path: "../../config/config.exs",
      deps_path: "../../deps",
      lockfile: "../../mix.lock",
      elixir: "~> 1.16",
      start_permanent: Mix.env() == :prod,
      deps: deps()
    ]
  end

  def application do
    [
      mod: {HailerCore.Application, []},
      extra_applications: [:logger, :crypto]
    ]
  end

  defp deps do
    [
      {:ecto_sql, "~> 3.11"},
      {:ecto_sqlite3, "~> 0.17"},
      {:rns, git: "https://codeberg.org/heroeslament/reticulum_ex.git", branch: "feat/announce-forwarding"}
    ]
  end
end
