defmodule Resource do
  @moduledoc false

  use Ash.Resource,
    domain: AskaTest.Domain,
    data_layer: AshPostgres.DataLayer,
    extensions: []

  use Aska.GetBy
  use Aska.GetById
  use Aska.ListActions
  use Aska.ListBy
  use Aska.NanoId

  actions do
    defaults create: :*, update: :*

    get_by_id()

    get_by :name, prepare: [load: [:belongs_to_resources]]

    list_actions()
    list_by_ids()

    list_by :name, :string
  end

  attributes do
    nanoid :id

    attribute :name, :string, public?: true, allow_nil?: false
    attribute :one, :string, public?: true, allow_nil?: true
    attribute :two, :string, public?: true, allow_nil?: true
  end

  identities do
    identity :name, :name
  end

  relationships do
    has_many :belongs_to_resources, BelongsToResource
  end

  postgres do
    repo AskaTest.Repo

    table "resources"
  end
end
