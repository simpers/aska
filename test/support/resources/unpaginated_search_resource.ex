defmodule UnpaginatedSearchResource do
  @moduledoc false

  use Ash.Resource, domain: nil

  use Aska.Search

  actions do
    search_action :score, pagination: false, default_limit: 20, default_limit_min: 5
  end

  attributes do
    uuid_primary_key :id

    timestamps()
  end

  calculations do
    calculate :score, :float, expr(1.0) do
      argument :query, :string, allow_nil?: false
    end
  end
end
