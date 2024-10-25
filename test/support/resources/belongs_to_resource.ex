defmodule BelongsToResource do
  @moduledoc false

  use Ash.Resource,
    domain: AskaTest.Domain,
    data_layer: AshPostgres.DataLayer,
    extensions: []

  use Aska.GetBy
  use Aska.GetById
  use Aska.ListActions
  use Aska.NanoId
  use Aska.SoftDelete
  use Aska.Timestamps

  actions do
    create :create do
      primary? true
      accept [:*]
    end

    get_by_id()
    get_by :name, prepare: [load: [:one, :two]]

    list_actions list_paginated_primary?: true

    soft_delete primary?: true
  end

  attributes do
    nanoid()

    timestamps public?: true
    deleted_at public?: true

    attribute :name, :string do
      public? true
      allow_nil? false
    end
  end

  identities do
    identity :name, [:name]
  end

  relationships do
    belongs_to :resource, Resource
  end

  postgres do
    repo AskaTest.Repo

    table "belongs_to_resources"
  end
end
