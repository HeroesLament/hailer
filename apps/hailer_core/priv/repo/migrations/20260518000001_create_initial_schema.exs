defmodule Hailer.Repo.Migrations.CreateInitialSchema do
  use Ecto.Migration

  def change do
    create table(:identities) do
      add :hash, :binary, null: false
      add :private_key, :binary, null: false
      add :display_name, :string
      add :default, :boolean, default: true, null: false
      timestamps(type: :utc_datetime)
    end

    create unique_index(:identities, [:hash])

    create table(:contacts) do
      add :hash, :binary, null: false
      add :display_name, :string
      add :source, :string, default: "manual", null: false
      add :last_seen_at, :utc_datetime
      timestamps(type: :utc_datetime)
    end

    create unique_index(:contacts, [:hash])

    create table(:messages) do
      add :contact_id, references(:contacts, on_delete: :delete_all), null: false
      add :direction, :string, null: false
      add :status, :string, null: false
      add :lxmf_hash, :binary
      add :content, :text
      add :title, :string
      add :sent_at, :utc_datetime
      add :received_at, :utc_datetime
      timestamps(type: :utc_datetime)
    end

    create index(:messages, [:contact_id])
    create index(:messages, [:lxmf_hash])
    create index(:messages, [:inserted_at])
  end
end
