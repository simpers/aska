defmodule Aska.Types.NanoIdTest do
  @moduledoc false

  use ExUnit.Case, async: true

  alias Aska.Types.NanoId

  describe "acts_as/1" do
    test "stands in for a string" do
      assert Ash.Type.acts_as(NanoId, []) == :string
    end
  end
end
