defmodule CustomPrimaryKeyNameResource do
  @moduledoc false

  use Ash.Resource,
    domain: AskaTest.Domain,
    data_layer: AshPostgres.DataLayer,
    extensions: []

  use Aska.GetBy
  use Aska.GetById
  use Aska.ListActions
  use Aska.NanoId

  actions do
    get_by_id field: :custom_id

    get_by :name, prepare: [load: [:belongs_to_resources]]
  end

  attributes do
    nanoid :custom_id, []

    attribute :name, :string, public?: true, allow_nil?: false
  end

  identities do
    identity :name, :name
  end

  postgres do
    repo AskaTest.Repo

    table "custom_resources"
  end
end
