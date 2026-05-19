defmodule Hailer.Contact do
  @moduledoc """
  A known correspondent. Either added manually (paste-the-hash) or
  discovered via an announce.

  The `hash` is the LXMF *delivery destination hash* (16 bytes), not the
  identity hash. That's what you send LXMF messages to.
  """

  use Ecto.Schema
  import Ecto.Changeset

  schema "contacts" do
    field :hash, :binary
    field :display_name, :string
    field :source, :string, default: "manual"  # "manual" | "announce"
    field :last_seen_at, :utc_datetime

    has_many :messages, Hailer.Message, foreign_key: :contact_id

    timestamps(type: :utc_datetime)
  end

  def changeset(contact, attrs) do
    contact
    |> cast(attrs, [:hash, :display_name, :source, :last_seen_at])
    |> validate_required([:hash])
    |> validate_hash_length()
    |> unique_constraint(:hash)
  end

  defp validate_hash_length(changeset) do
    validate_change(changeset, :hash, fn :hash, hash ->
      case is_binary(hash) and byte_size(hash) == 16 do
        true -> []
        false -> [hash: "must be a 16-byte binary"]
      end
    end)
  end
end
