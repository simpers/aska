defmodule Aska.SearchTest do
  @moduledoc false

  use Aska.DataCase, async: true

  alias Ash.Resource.Info
  alias AskaTest.Domain

  @matching ["Annabel", "Annabell", "Annabella", "Annabelle", "Annabelo"]

  defp create_people(_context) do
    people =
      for {given_names, index} <- Enum.with_index(@matching ++ ["Zzyzx"]) do
        Domain.create_search_resource!(%{
          given_names: given_names,
          family_names: "Qwrt#{index}",
          email: "p#{index}@example.com",
        })
      end

    %{people: people}
  end

  describe "search_calculation/2" do
    test "declares the calculation" do
      assert [%Ash.Resource.Calculation{name: :search}] = Info.calculations(SearchResource)
    end
  end

  describe "search_action/2" do
    test "paginates optionally by default" do
      assert %{pagination: %{keyset?: true, offset?: true, required?: false}} =
               Info.action(SearchResource, :search)
    end

    test "takes the limits and can turn pagination off" do
      action = Info.action(UnpaginatedSearchResource, :search)
      limit = Enum.find(action.arguments, &(&1.name == :limit))

      assert action.pagination == false
      assert limit.default == 20
      assert limit.constraints[:min] == 5
    end
  end

  describe "the search action" do
    setup :create_people

    test "returns a list of the matches, best first, when not paginating" do
      assert {:ok, results} = Domain.search_search_resources("annabel", %{threshold: 0.3})

      assert hd(results).given_names == "Annabel"
      assert Enum.sort(Enum.map(results, & &1.given_names)) == @matching
    end

    test "leaves out what scores under the threshold" do
      assert {:ok, [%{given_names: "Annabel"}]} =
               Domain.search_search_resources("annabel", %{threshold: 0.95})
    end

    test "caps the results at the limit argument" do
      assert {:ok, results} =
               Domain.search_search_resources("annabel", %{threshold: 0.3, limit: 2})

      assert length(results) == 2
    end

    test "returns offset pages" do
      assert {:ok, %Ash.Page.Offset{results: first, more?: true}} =
               Domain.search_search_resources("annabel", %{threshold: 0.3},
                 page: [limit: 2, offset: 0]
               )

      assert {:ok, %Ash.Page.Offset{results: second}} =
               Domain.search_search_resources("annabel", %{threshold: 0.3},
                 page: [limit: 2, offset: 2]
               )

      assert length(first) == 2
      assert length(second) == 2
      assert MapSet.disjoint?(MapSet.new(first, & &1.id), MapSet.new(second, & &1.id))
    end

    test "returns keyset pages" do
      # With both kinds on, Ash pages by offset until a keyset is given.
      assert {:ok, %{results: first}} =
               Domain.search_search_resources("annabel", %{threshold: 0.3}, page: [limit: 2])

      keyset = List.last(first).__metadata__.keyset

      assert {:ok, %Ash.Page.Keyset{results: second, more?: true}} =
               Domain.search_search_resources("annabel", %{threshold: 0.3},
                 page: [limit: 2, after: keyset]
               )

      assert {:ok, all} = Domain.search_search_resources("annabel", %{threshold: 0.3})

      assert Enum.map(first ++ second, & &1.id) == all |> Enum.take(4) |> Enum.map(& &1.id)
    end
  end
end
