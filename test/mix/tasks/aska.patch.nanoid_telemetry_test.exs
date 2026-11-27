defmodule Mix.Tasks.Aska.Patch.NanoidTelemetryTest do
  use ExUnit.Case, async: true

  import Igniter.Test

  @repo """
  defmodule Test.Repo do
    use AshPostgres.Repo, otp_app: :test
  end
  """

  @application """
  defmodule Test.Application do
    use Application

    @impl true
    def start(_type, _args) do
      children = [
        Test.Repo
      ]

      Supervisor.start_link(children, strategy: :one_for_one, name: Test.Supervisor)
    end
  end
  """

  defp mix_exs(deps) do
    """
    defmodule Test.MixProject do
      use Mix.Project

      def project do
        [app: :test, version: "0.1.0", deps: deps()]
      end

      def application do
        [mod: {Test.Application, []}]
      end

      defp deps do
        [
          #{Enum.join(deps, ",\n      ")}
        ]
      end
    end
    """
  end

  defp project(deps \\ [~s({:ash_postgres, "~> 2.6"}), ~s({:nanoid, "~> 2.1"})]) do
    test_project(
      files: %{
        "mix.exs" => mix_exs(deps),
        "lib/test/repo.ex" => @repo,
        "lib/test/application.ex" => @application,
      }
    )
  end

  defp patch(igniter), do: Igniter.compose_task(igniter, "aska.patch.nanoid_telemetry", [])

  defp application_source(igniter) do
    igniter.rewrite
    |> Rewrite.source!("lib/test/application.ex")
    |> Rewrite.Source.get(:content)
  end

  test "adds the child with the project's repos, after them" do
    source = project() |> patch() |> application_source()

    assert source =~ "{Aska.NanoId.Telemetry, [repos: [Test.Repo]]}"

    assert [_before, after_repo] = String.split(source, "Test.Repo,", parts: 2)
    assert after_repo =~ "Aska.NanoId.Telemetry"
  end

  test "changes nothing when run again" do
    {:ok, igniter, _} = project() |> patch() |> apply_igniter()

    igniter |> patch() |> assert_unchanged()
  end

  test "leaves the application alone without nanoid" do
    project([~s({:ash_postgres, "~> 2.6"})])
    |> patch()
    |> assert_unchanged()
  end
end
