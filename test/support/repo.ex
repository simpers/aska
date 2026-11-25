defmodule AskaTest.Repo do
  @moduledoc false

  use AshPostgres.Repo,
    otp_app: :aska

  def installed_extensions() do
    [
      "ash-functions",
      "citext",
      "pg_trgm",
      "uuid-ossp",
      Aska.Types.NanoId.PsqlExtension,
    ]
  end

  def min_pg_version() do
    %Version{major: 14, minor: 0, patch: 0}
  end
end
