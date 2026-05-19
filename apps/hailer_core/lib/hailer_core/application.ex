defmodule HailerCore.Application do
  @moduledoc """
  hailer_core: persistence and the public data API.

  Owns the Ecto Repo, the schema, and the functions for working with
  identity, contacts, and messages. Knows nothing about the network.
  """

  use Application
  require Logger

  @impl true
  def start(_type, _args) do
    children = [
      Hailer.Repo
    ]

    opts = [strategy: :one_for_one, name: HailerCore.Supervisor]

    case Supervisor.start_link(children, opts) do
      {:ok, sup_pid} ->
        migrate!()
        {:ok, sup_pid}

      other ->
        other
    end
  end

  # Auto-migrate on boot. Idempotent — Ecto.Migrator skips
  # already-applied migrations. This lets multiple hailer instances
  # spin up against fresh data dirs without manual `mix ecto.migrate`.
  defp migrate! do
    migrations_path = Application.app_dir(:hailer_core, "priv/repo/migrations")

    case Ecto.Migrator.run(Hailer.Repo, migrations_path, :up, all: true) do
      [] ->
        :ok

      applied ->
        Logger.info("Hailer.Repo: applied #{length(applied)} migration(s)")
        :ok
    end
  end
end
