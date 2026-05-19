defmodule Hailer.Message do
  @moduledoc """
  A single LXMF message, persisted.

  Direction is `:inbound` or `:outbound`. The `lxmf_hash` is the
  32-byte message hash from LXMF — useful for deduplication of inbound
  messages and for delivery-receipt tracking later.

  Status:
    :queued    — outbound, not yet sent
    :sending   — outbound, in-flight
    :sent      — outbound, handed to the network
    :delivered — outbound, receipt received
    :failed    — outbound, gave up
    :received  — inbound, just arrived
    :read      — inbound, operator has seen it
  """

  use Ecto.Schema
  import Ecto.Changeset

  schema "messages" do
    belongs_to :contact, Hailer.Contact

    field :direction, Ecto.Enum, values: [:inbound, :outbound]

    field :status, Ecto.Enum,
      values: [:queued, :sending, :sent, :delivered, :failed, :received, :read],
      default: :queued

    field :lxmf_hash, :binary
    field :content, :string
    field :title, :string

    field :sent_at, :utc_datetime
    field :received_at, :utc_datetime

    timestamps(type: :utc_datetime)
  end

  def changeset(message, attrs) do
    message
    |> cast(attrs, [
      :contact_id,
      :direction,
      :status,
      :lxmf_hash,
      :content,
      :title,
      :sent_at,
      :received_at
    ])
    |> validate_required([:contact_id, :direction])
  end
end
