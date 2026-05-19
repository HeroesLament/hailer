defmodule Hailer.MixProject do
  use Mix.Project

  @version "0.1.0"

  def project do
    [
      apps_path: "apps",
      version: @version,
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      releases: releases(),
      aliases: aliases()
    ]
  end

  defp deps do
    [
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false}
    ]
  end

  defp releases do
    [
      hailer: [
        version: @version,
        applications: [
          hailer_core: :permanent,
          hailer_net: :permanent,
          hailer_tui: :load
        ],
        include_erts: true,
        strip_beams: false,
        steps: [:assemble, :tar]
      ]
    ]
  end

  defp aliases do
    [
      setup: ["deps.get", "ecto.setup"],
      "ecto.setup": [
        "do --app hailer_core ecto.create",
        "do --app hailer_core ecto.migrate"
      ],
      "ecto.reset": ["do --app hailer_core ecto.drop", "ecto.setup"]
    ]
  end
end
