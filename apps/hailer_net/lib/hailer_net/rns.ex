defmodule HailerNet.RNS do
  @moduledoc """
  Boots reticulum_ex with a single TCP client interface pointing at
  the configured Transport Node (axed).

  Pattern mirrors axed's RNSBridge: we trap exits, start RNS.Reticulum
  as a linked supervisor, and surface its death as our own death so
  hailer_net's supervisor restarts the whole subtree.
  """

  use GenServer
  require Logger

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @impl true
  def init(_opts) do
    Process.flag(:trap_exit, true)
    config = build_rns_config()

    case RNS.Reticulum.start_link(config, wait: true) do
      {:ok, pid} ->
        Logger.info("RNS started, connected to transport node")
        {:ok, %{rns_pid: pid}}

      {:error, reason} ->
        Logger.error("RNS failed to start: #{inspect(reason)}")
        {:stop, reason}
    end
  end

  @impl true
  def handle_info({:EXIT, _pid, reason}, state) do
    Logger.error("RNS exited: #{inspect(reason)}")
    {:stop, reason, state}
  end

  def handle_info(_msg, state), do: {:noreply, state}

  defp build_rns_config do
    %{host: host, port: port} = Application.fetch_env!(:hailer_net, :transport_node)

    interfaces = [
      {RNS.Interface.TCPClient, %{"host" => host, "port" => port}}
    ]

    data_dir =
      Application.get_env(:hailer_net, :data_dir) ||
        Path.expand("~/.hailer/rns")

    File.mkdir_p!(data_dir)

    RNS.Config.new(
      interfaces: interfaces,
      transport: false,
      data_directory: data_dir
    )
  end
end
