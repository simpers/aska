defmodule Mix.Tasks.Aska.Gen.ResourceTest do
  use ExUnit.Case, async: true
  import Igniter.Test

  test "it warns when run" do
    # generate a test project
    test_project()
    # run our task
    |> Igniter.compose_task("aska.gen.resource", ["Test.Domain.Resource"])
  end
end
