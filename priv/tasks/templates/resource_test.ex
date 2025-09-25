@moduledoc false

use <APP_ROOT_MODULE>.DataCase, async: true

import ExUnitProperties

import <APP_ROOT_MODULE>Test.Generator

alias Ash.Generator

alias <DOMAIN>
alias <RESOURCE_FULL>

doctest <RESOURCE_ALIAS>

defp actor!() do
  register_user_with_password()
  |> generate()
end

defp action_input_generators() do
  %{}
end

describe "<RESOURCE_ALIAS>.create/0" do
  property "accepts all valid inputs" do
    actor = actor!()

    check all(input <- Generator.action_input(<RESOURCE_ALIAS>, :create, action_input_generators())) do
      assert <DOMAIN_ALIAS>.changeset_to_create_<RESOURCE_STRING>(
                  input,
                  actor: actor
                ).valid?
    end
  end
end
