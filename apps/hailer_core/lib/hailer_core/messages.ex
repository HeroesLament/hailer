defmodule Hailer.Messages do
  @moduledoc "Public API for messages."

  import Ecto.Query
  alias Hailer.{Repo, Message, Contact}

  @doc "List messages for a contact, oldest first."
  def for_contact(%Contact{id: id}, opts \\ []) do
    limit = Keyword.get(opts, :limit, 200)

    Repo.all(
      from m in Message,
        where: m.contact_id == ^id,
        order_by: [asc: m.inserted_at],
        limit: ^limit
    )
  end

  @doc "Insert a new message."
  def insert(attrs) do
    %Message{} |> Message.changeset(attrs) |> Repo.insert()
  end

  @doc "Update an existing message (e.g. status transitions)."
  def update(%Message{} = msg, attrs) do
    msg |> Message.changeset(attrs) |> Repo.update()
  end

  @doc "Check if we've already received this lxmf_hash (deduplication)."
  def known?(lxmf_hash) when is_binary(lxmf_hash) do
    Repo.exists?(from m in Message, where: m.lxmf_hash == ^lxmf_hash)
  end
end
