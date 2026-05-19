defmodule HailerCore.Application do
  @moduledoc """
  hailer_core: persistence and the public data API.

  Owns the Ecto Repo, the schema, and the functions for working with
  identity, contacts, and messages. Knows nothing about the network.
  """

  use Application

  @impl true
  def start(_type, _args) do
    children = [
      Hailer.Repo
    ]

    opts = [strategy: :one_for_one, name: HailerCore.Supervisor]
    Supervisor.start_link(children, opts)
  end
end
