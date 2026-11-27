defmodule Mix.Tasks.Aska.Patch.NanoidExtensionTest do
  use ExUnit.Case, async: true

  import Igniter.Test

  @extension "Aska.Types.NanoId.PsqlExtension"

  @repo_with_extensions """
  defmodule Test.Repo do
    use AshPostgres.Repo, otp_app: :test

    def installed_extensions() do
      ["ash-functions", "citext"]
    end
  end
  """

  @repo_without_extensions """
  defmodule Test.Repo do
    use AshPostgres.Repo, otp_app: :test
  end
  """

  defp mix_exs(deps) do
    """
    defmodule Test.MixProject do
      use Mix.Project

      def project do
        [app: :test, version: "0.1.0", deps: deps()]
      end

      defp deps do
        [
          #{Enum.join(deps, ",\n      ")}
        ]
      end
    end
    """
  end

  defp project(repo, deps \\ [~s({:ash_postgres, "~> 2.6"}), ~s({:nanoid, "~> 2.1"})]) do
    test_project(files: %{"mix.exs" => mix_exs(deps), "lib/test/repo.ex" => repo})
  end

  defp install(igniter), do: Igniter.compose_task(igniter, "aska.patch.nanoid_extension", [])

  defp repo_source(igniter) do
    igniter.rewrite |> Rewrite.source!("lib/test/repo.ex") |> Rewrite.Source.get(:content)
  end

  test "adds the nanoid extension to the repo's installed extensions" do
    igniter = project(@repo_with_extensions) |> install()

    assert repo_source(igniter) =~ ~s(["ash-functions", "citext", #{@extension}])
    assert Enum.any?(igniter.notices, &(&1 =~ "mix ash_postgres.generate_migrations"))
  end

  test "defines installed_extensions/0 when the repo has none" do
    source = project(@repo_without_extensions) |> install() |> repo_source()

    assert source =~ "def installed_extensions do"
    assert source =~ "[#{@extension}]"
  end

  test "changes nothing when run again" do
    {:ok, igniter, _} = project(@repo_with_extensions) |> install() |> apply_igniter()

    igniter = install(igniter)

    assert_unchanged(igniter)
    assert igniter.notices == []
  end

  test "leaves the repo alone without nanoid" do
    project(@repo_with_extensions, [~s({:ash_postgres, "~> 2.6"})])
    |> install()
    |> assert_unchanged()
  end
end
