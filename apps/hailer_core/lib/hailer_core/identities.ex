defmodule Hailer.Identities do
  @moduledoc """
  Public API for managing local identities.

  Hailer typically has exactly one identity per install. The first time
  the application boots, `ensure_default/1` generates a fresh Reticulum
  identity, serializes it with `:erlang.term_to_binary/1`, and persists
  it. On subsequent boots, the same identity is loaded from disk.

  Note: we serialize the entire RNS.Identity record. reticulum_ex doesn't
  expose a portable byte format yet, so this approach is BEAM-specific —
  you can't load these identities from non-Elixir Reticulum clients. A
  future migration to the wire-format identity bytes (per the upstream
  Python implementation) would change this.
  """

  import Ecto.Query
  alias Hailer.{Repo, Identity}

  @doc """
  Get the default identity, creating one if none exists.

  Returns `{:ok, identity, rns_identity}` where `rns_identity` is the
  deserialized RNS.Identity record ready for use with reticulum_ex.
  """
  def ensure_default(opts \\ []) do
    case get_default() do
      nil ->
        create_new(opts)

      %Identity{private_key: blob} = identity ->
        rns_identity = :erlang.binary_to_term(blob)
        {:ok, identity, rns_identity}
    end
  end

  @doc "Return the default identity row, or nil."
  def get_default do
    Repo.one(from i in Identity, where: i.default == true, limit: 1)
  end

  defp create_new(opts) do
    rns_identity = RNS.Identity.new()
    blob = :erlang.term_to_binary(rns_identity)
    hash = RNS.Identity.hash(rns_identity)

    attrs = %{
      hash: hash,
      private_key: blob,
      display_name: Keyword.get(opts, :display_name, "Anon"),
      default: true
    }

    case %Identity{} |> Identity.changeset(attrs) |> Repo.insert() do
      {:ok, identity} -> {:ok, identity, rns_identity}
      {:error, changeset} -> {:error, changeset}
    end
  end
end
