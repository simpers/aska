defmodule NanoIdOptResource do
  @moduledoc false

  use Ash.Resource,
    domain: AskaTest.Domain,
    data_layer: AshPostgres.DataLayer,
    extensions: []

  use Aska.GetBy
  use Aska.GetById
  use Aska.ListActions
  use Aska.NanoId

  @nanoid_public? false

  actions do
    get_by_id()

    get_by :name, prepare: [load: [:belongs_to_resources]]
  end

  attributes do
    nanoid public?: @nanoid_public?

    nanoid :second_id
    nanoid :third_id, public?: false

    attribute :name, :string, public?: true, allow_nil?: false
    attribute :one, :string, public?: true, allow_nil?: true
    attribute :two, :string, public?: true, allow_nil?: true
  end

  identities do
    identity :name, :name
  end

  postgres do
    repo AskaTest.Repo

    table "nano_id_opt_resources"
  end
end
