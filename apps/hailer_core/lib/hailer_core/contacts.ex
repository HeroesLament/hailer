defmodule Hailer.Contacts do
  @moduledoc "Public API for managing contacts."

  import Ecto.Query
  alias Hailer.{Repo, Contact}

  @doc "List all contacts, most recently seen first."
  def list do
    Repo.all(from c in Contact, order_by: [desc_nulls_last: c.last_seen_at, asc: c.display_name])
  end

  @doc "Look up by destination hash."
  def get_by_hash(hash) when is_binary(hash) do
    Repo.get_by(Contact, hash: hash)
  end

  @doc "Find an existing contact or insert a new one with the given attrs."
  def upsert(hash, attrs \\ %{}) when is_binary(hash) do
    case get_by_hash(hash) do
      nil ->
        attrs = Map.merge(%{hash: hash}, attrs)
        %Contact{} |> Contact.changeset(attrs) |> Repo.insert()

      existing ->
        existing |> Contact.changeset(attrs) |> Repo.update()
    end
  end

  @doc "Mark a contact as seen now."
  def touch(%Contact{} = contact) do
    contact |> Contact.changeset(%{last_seen_at: DateTime.utc_now() |> DateTime.truncate(:second)}) |> Repo.update()
  end
end
