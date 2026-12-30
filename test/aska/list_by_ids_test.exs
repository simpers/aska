defmodule Aska.ListByIdsTest do
  @moduledoc false

  use Aska.DataCase, async: true

  import AskaTest.Generator

  alias Ash.Resource.Info

  describe "Aska.ListBy.list_by/3" do
    test "Resource.action.list_by_ids exists" do
      actions = Info.actions(Resource)
      list_by_ids_action = Enum.find(actions, &(&1.name == :list_by_ids))

      assert not is_nil(list_by_ids_action),
             "expected to have an action called :list_by_ids on Resource"
    end

    test "Resource.action.list_by_ids filters as expected" do
      all_resources = generate_many(resource(), 10)

      ids =
        all_resources
        |> Enum.map(& &1.id)
        |> Enum.take(3)

      resources = AskaTest.Domain.list_resources_by_ids!(ids)
      resource_count = Enum.count(resources)

      assert resource_count == 3, "expected 3 results, got #{resource_count}"

      assert resource_count < Enum.count(all_resources),
             "apparently we have more than we started with?"
    end

    test "Resource.action.list_paginated_by_ids filters as expected" do
      all_resources = generate_many(resource(), 10)

      ids =
        all_resources
        |> Enum.map(& &1.id)

      %Ash.Page.Offset{results: resources} =
        AskaTest.Domain.list_paginated_resources_by_ids!(
          ids,
          page: [limit: 3, offset: 0]
        )

      resource_count = Enum.count(resources)

      assert resource_count == 3, "expected 3 results, got #{resource_count}"

      assert resource_count < Enum.count(all_resources),
             "apparently we have more than we started with?"

      %Ash.Page.Offset{results: second_chunk} =
        AskaTest.Domain.list_paginated_resources_by_ids!(
          ids,
          page: [limit: 3, offset: 3]
        )

      second_chunk_count = Enum.count(resources)

      assert second_chunk_count == 3, "expected 3 results, got #{second_chunk_count}"

      assert second_chunk_count < Enum.count(all_resources),
             "apparently we have more than we started with?"

      assert MapSet.disjoint?(MapSet.new(resources), MapSet.new(second_chunk)),
             "looks like there are things in common here"
    end

    test "Resource.action.list_by_ids refuses a list holding a text that is no id" do
      refute String.contains?(Aska.NanoId.alphabet(), "!")

      [%{id: id}] = generate_many(resource(), 1)

      assert {:error, %Ash.Error.Invalid{errors: errors}} =
               AskaTest.Domain.list_resources_by_ids([id, "abc!"])

      assert %Ash.Error.Query.InvalidArgument{vars: vars} =
               Enum.find(errors, &match?(%Ash.Error.Query.InvalidArgument{field: :ids}, &1))

      assert vars[:index] == 1
    end
  end
end
