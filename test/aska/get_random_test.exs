defmodule Aska.GetRandomTest do
  @moduledoc false

  use Aska.DataCase, async: true

  alias Ash.Resource.Info
  alias AskaTest.Domain

  describe "get_random/0" do
    test "declares a :get_random action that returns one record" do
      assert %{type: :read, get?: true} = Info.action(SearchResource, :get_random)
    end

    test "returns one of the records" do
      ids =
        for index <- 1..5 do
          Domain.create_search_resource!(%{
            given_names: "Given#{index}",
            family_names: "Family#{index}",
            email: "p#{index}@example.com",
          }).id
        end

      assert {:ok, %SearchResource{id: id}} = Domain.get_random_search_resource()
      assert id in ids
    end
  end
end
