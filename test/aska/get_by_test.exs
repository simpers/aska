defmodule Aska.GetByTest do
  @moduledoc false

  use Aska.DataCase, async: true

  use AskaTest.Factory

  alias Ash.Resource.Info

  describe "get_by/2" do
    test "Resource.action.get_by_name exists" do
      _resources =
        [first | _] =
        insert!(Resource, count: 10)

      actions = Info.actions(Resource)
      get_by_name_action = Enum.find(actions, &(&1.name == :get_by_name))

      assert not is_nil(get_by_name_action),
             "expected to have an action called :get_by_name on Resource"

      assert {:ok, _resource} = AskaTest.Domain.resource_by_name(first.name)
    end
  end
end
