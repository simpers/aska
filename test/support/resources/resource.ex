defmodule Resource do
  @moduledoc false

  use Ash.Resource,
    domain: AskaTest.Domain,
    data_layer: AshPostgres.DataLayer,
    extensions: []

  use Aska.CheatSheet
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

    # Pages by keyset only, so every page needs a keyset for each record.
    read :list_keyset_paginated do
      pagination keyset?: true, default_limit: 10
    end
  end

  attributes do
    nanoid :id

    attribute :name, :string, public?: true, allow_nil?: false
    attribute :one, :string, public?: true, allow_nil?: true
    attribute :two, :string, public?: true, allow_nil?: true

    string :four, allow_nil?: true

    tz :tz
    tz_usec :tz_usec

    tz! :tz_req, default: &DateTime.utc_now/0
    tz_usec! :tz_usec_req, default: &DateTime.utc_now/0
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
