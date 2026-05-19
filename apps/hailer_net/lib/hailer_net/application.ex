defmodule HailerNet.Application do
  @moduledoc """
  hailer_net: the network layer.

  Boots Reticulum (reticulum_ex) with one TCP client interface pointing
  at a configured Transport Node. Loads or creates the default identity,
  registers it as an LXMF delivery destination, starts the LXMF router,
  and bridges inbound LXMF messages into the persistence layer.
  """

  use Application
  require Logger

  @impl true
  def start(_type, _args) do
    children = [
      HailerNet.RNS,
      HailerNet.DestinationStorePersistence,
      HailerNet.LXMF,
      HailerNet.Inbox
    ]

    opts = [strategy: :rest_for_one, name: HailerNet.Supervisor]
    Supervisor.start_link(children, opts)
  end
end
