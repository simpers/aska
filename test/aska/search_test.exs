defmodule Aska.SearchTest do
  @moduledoc false

  defmodule Res do
    @moduledoc false
    use Ash.Resource,
      data_layer: :embedded

    use Aska.Search

    actions do
      defaults [:read, :destroy, create: :*, update: :*]

      search_action(:search)
    end

    attributes do
      attribute :id, :string do
        primary_key? true
        allow_nil? false
      end

      attribute :given_names, :string do
        allow_nil? false
      end

      attribute :family_names, :string do
        allow_nil? false
      end

      attribute :email, :string do
        allow_nil? false
      end
    end

    calculations do
      search_calculation(:search, [id, given_names, family_names, email])
    end
  end

  use ExUnit.Case, async: true

  test "search works" do
    assert [one] = Ash.Resource.Info.calculations(Res)
      |> IO.inspect(label: "calculations ~>", pretty: true)
  end
end
