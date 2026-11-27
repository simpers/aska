defmodule Mix.Tasks.Aska.Patch.NanoidDslTest do
  use ExUnit.Case, async: true

  import Igniter.Test

  @resource """
  defmodule Test.Post do
    use Ash.Resource,
      domain: Test.Domain,
      data_layer: AshPostgres.DataLayer

    use Aska.GetById
    use Aska.NanoId

    attributes do
      nanoid()

      attribute :title, :string
    end
  end
  """

  @resource_with_extensions """
  defmodule Test.Comment do
    use Ash.Resource,
      domain: Test.Domain,
      extensions: [Test.Other]

    use Aska.NanoId

    attributes do
      nanoid :slug, public?: true
    end
  end
  """

  @moved """
  defmodule Test.Moved do
    use Ash.Resource,
      domain: Test.Domain,
      extensions: [Aska.NanoId.Extension]

    attributes do
      nanoid()
    end
  end
  """

  @not_a_resource """
  defmodule Test.Helper do
    use Aska.NanoId
  end
  """

  defp project() do
    test_project(
      files: %{
        "lib/test/post.ex" => @resource,
        "lib/test/comment.ex" => @resource_with_extensions,
        "lib/test/moved.ex" => @moved,
        "lib/test/helper.ex" => @not_a_resource,
      }
    )
  end

  defp patch(igniter), do: Igniter.compose_task(igniter, "aska.patch.nanoid_dsl", [])

  defp source(igniter, path) do
    igniter.rewrite |> Rewrite.source!(path) |> Rewrite.Source.get(:content)
  end

  test "replaces the use with the extension" do
    source = project() |> patch() |> source("lib/test/post.ex")

    refute source =~ "use Aska.NanoId"
    assert source =~ "extensions: [Aska.NanoId.Extension]"
    assert source =~ "use Aska.GetById"
    assert source =~ "nanoid()"
  end

  test "adds to the extensions a resource already has" do
    source = project() |> patch() |> source("lib/test/comment.ex")

    refute source =~ "use Aska.NanoId"
    assert source =~ "extensions: [Aska.NanoId.Extension, Test.Other]"
    # The test project's formatter does not know `nanoid`, hence the parens.
    assert source =~ "nanoid(:slug, public?: true)"
  end

  test "leaves alone what is moved already, and what is not a resource" do
    project()
    |> patch()
    |> assert_unchanged(["lib/test/moved.ex", "lib/test/helper.ex"])
  end

  test "says which resources it moved, and what to run" do
    igniter = project() |> patch()

    assert [notice] = igniter.notices
    assert notice =~ "Test.Post"
    assert notice =~ "Test.Comment"
    refute notice =~ "Test.Moved"
    assert notice =~ "mix ash_postgres.generate_migrations"
  end

  test "changes nothing when run again" do
    {:ok, igniter, _} = project() |> patch() |> apply_igniter()

    igniter = patch(igniter)

    assert_unchanged(igniter)
    assert igniter.notices == []
  end
end
