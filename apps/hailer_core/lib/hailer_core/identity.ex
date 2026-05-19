defmodule Hailer.Identity do
  @moduledoc """
  A local identity. Each Hailer install has typically one of these.

  We persist the *private key material* (as opaque bytes — Reticulum will
  deserialize it). The public hash is also stored so we can index by it.
  Display name and other surface attributes live here too.
  """

  use Ecto.Schema
  import Ecto.Changeset

  schema "identities" do
    field :hash, :binary
    field :private_key, :binary
    field :display_name, :string
    field :default, :boolean, default: true

    timestamps(type: :utc_datetime)
  end

  def changeset(identity, attrs) do
    identity
    |> cast(attrs, [:hash, :private_key, :display_name, :default])
    |> validate_required([:hash, :private_key])
    |> unique_constraint(:hash)
  end
end
