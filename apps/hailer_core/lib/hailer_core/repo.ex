defmodule Hailer.Repo do
  use Ecto.Repo,
    otp_app: :hailer_core,
    adapter: Ecto.Adapters.SQLite3
end
