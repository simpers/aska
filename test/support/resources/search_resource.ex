defmodule SearchResource do
  @moduledoc false

  use Ash.Resource,
    domain: AskaTest.Domain,
    data_layer: AshPostgres.DataLayer

  use Aska.GetBy
  use Aska.GetById
  use Aska.GetRandom
  use Aska.NanoId
  use Aska.Search

  actions do
    defaults [:read, :destroy, create: :*, update: :*]

    get_by :given_names
    get_random()

    search_action :search
  end

  attributes do
    nanoid()

    attribute :given_names, :string do
      public? true
      allow_nil? false
    end

    attribute :family_names, :string do
      public? true
      allow_nil? false
    end

    attribute :email, :string do
      public? true
      allow_nil? false
    end

    timestamps()
  end

  calculations do
    search_calculation :search, [id, given_names, family_names, email]
  end

  identities do
    identity :given_names, :given_names
    identity :family_names, :family_names
    identity :full_names, [:given_names, :family_names]
  end

  postgres do
    repo AskaTest.Repo

    table "search_resources"
  end
end
