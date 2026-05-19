defmodule HailerTUI.MixProject do
  use Mix.Project

  def project do
    [
      app: :hailer_tui,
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
    [extra_applications: [:logger]]
  end

  defp deps do
    [
      {:hailer_core, in_umbrella: true},
      {:hailer_net, in_umbrella: true},
      {:owl, "~> 0.12"}
    ]
  end
end
