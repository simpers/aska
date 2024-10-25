defmodule Resource do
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
    get_by_id()

    get_by :name, prepare: [load: [:one, :two]]
  end

  attributes do
    nanoid()

    attribute :name, :string
    attribute :one, :string
    attribute :two, :string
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
