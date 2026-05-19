defmodule HailerNet.DestinationStorePersistence do
  @moduledoc """
  Snapshot persistence for the `:destinations` ETS table owned by
  RNS.DestinationStore.

  Approach:

  We do NOT use `:ets.tab2file/2` / `:ets.file2tab/1` — those bake the
  table name into the file and fight us on load because RNS already
  created an empty `:destinations` table by the time we run.

  Instead we treat the file as an opaque list of records:
    * save: `:ets.tab2list/1` → `:erlang.term_to_binary/2` → File.write
    * load: File.read → `:erlang.binary_to_term/2` (safe) → `:ets.insert/2`

  This means the load operation merges into whatever the table already
  contains (rather than replacing it). For the boot case this is the
  same as a load, because the table is empty when we start. For any
  hypothetical mid-life reload, it would be a union, which is the
  right semantics: persisted state augments live state.

  The format is BEAM-version-portable. Records are wrapped in a
  versioned envelope so future format changes can be migrated:

    {:hailer_destinations_v1, [destination_record, ...]}

  When reticulum_ex changes destination record shape, we bump the
  version tag and add migration logic to `decode/1`.

  Limitations:

    * Hard crashes (SIGKILL, OOM, kernel panic) lose data — no
      incremental checkpointing here. The save fires only on
      graceful supervised shutdown.

    * If `:hailer_net, :data_dir` is unset, persistence silently
      no-ops.
  """

  use GenServer
  require Logger

  @snapshot_filename "destinations.bin"
  @snapshot_subdir "rns"
  @format_version :hailer_destinations_v1

  def start_link(_opts \\ []) do
    GenServer.start_link(__MODULE__, [], name: __MODULE__)
  end

  @impl true
  def init(_) do
    Process.flag(:trap_exit, true)
    load_snapshot()
    {:ok, %{}}
  end

  @impl true
  def terminate(reason, _state) do
    Logger.info("HailerNet.DestinationStorePersistence: terminating (reason=#{inspect(reason)}); saving snapshot")
    save_snapshot()
    :ok
  end

  defp load_snapshot do
    case snapshot_path() do
      nil ->
        Logger.debug("HailerNet.DestinationStorePersistence: no data_dir; persistence disabled")
        :ok

      path ->
        if File.exists?(path) do
          load_from(path)
        else
          Logger.info("HailerNet.DestinationStorePersistence: no snapshot at #{path}; starting empty")
          :ok
        end
    end
  end

  defp load_from(path) do
    try do
      with {:ok, binary} <- File.read(path),
           {:ok, records} <- decode(binary) do
        Enum.each(records, &:ets.insert(:destinations, &1))
        Logger.info("HailerNet.DestinationStorePersistence: loaded #{length(records)} destinations from #{path}")
        :ok
      else
        {:error, reason} ->
          Logger.warning("HailerNet.DestinationStorePersistence: load failed: #{inspect(reason)}; starting empty")
          :ok
      end
    rescue
      e ->
        Logger.warning("HailerNet.DestinationStorePersistence: load crashed: #{Exception.message(e)}; starting empty")
        :ok
    end
  end

  defp save_snapshot do
    case snapshot_path() do
      nil ->
        :ok

      path ->
        try do
          File.mkdir_p!(Path.dirname(path))
          records = :ets.tab2list(:destinations)
          binary = encode(records)

          # Atomic-ish write: write to .tmp, then rename.
          tmp_path = path <> ".tmp"
          File.write!(tmp_path, binary)
          File.rename!(tmp_path, path)

          Logger.info("HailerNet.DestinationStorePersistence: saved #{length(records)} destinations to #{path}")
        rescue
          e ->
            Logger.warning("HailerNet.DestinationStorePersistence: save failed: #{Exception.message(e)}")
        catch
          kind, reason ->
            Logger.warning("HailerNet.DestinationStorePersistence: save crashed: #{inspect({kind, reason})}")
        end
    end
  end

  defp encode(records) do
    :erlang.term_to_binary({@format_version, records}, [:compressed])
  end

  defp decode(binary) do
    case :erlang.binary_to_term(binary, [:safe]) do
      {@format_version, records} when is_list(records) ->
        {:ok, records}

      {other_version, _records} ->
        {:error, {:unknown_format, other_version}}

      _ ->
        {:error, :malformed_snapshot}
    end
  rescue
    ArgumentError ->
      {:error, :corrupt_binary}
  end

  defp snapshot_path do
    case Application.get_env(:hailer_net, :data_dir) do
      nil -> nil
      data_dir -> Path.join([data_dir, @snapshot_subdir, @snapshot_filename])
    end
  end
end
