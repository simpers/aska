defmodule Aska.SearchTest do
  @moduledoc false

  use ExUnit.Case, async: true

  test "search works" do
    assert [one] = Ash.Resource.Info.calculations(SearchResource)

    assert %Ash.Resource.Calculation{} = one
  end
end
