defmodule DatabaseNanoIdRetryResource do
  @moduledoc false

  use Ash.Resource,
    domain: AskaTest.Domain,
    data_layer: AshPostgres.DataLayer,
    extensions: [Aska.NanoId.Extension]

  use Aska.NanoId

  actions do
    defaults [:read, create: :*]
  end

  attributes do
    nanoid generated_by: :database, retries: 4

    attribute :name, :string, public?: true, allow_nil?: false
  end

  postgres do
    repo AskaTest.Repo

    table "database_nanoid_retry_resources"
  end
end
