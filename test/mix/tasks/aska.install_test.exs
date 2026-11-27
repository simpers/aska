defmodule Mix.Tasks.Aska.InstallTest do
  use ExUnit.Case, async: true

  import Igniter.Test

  alias Aska.Updater

  @mix_exs """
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
        {:ash_postgres, "~> 2.6"},
        {:nanoid, "~> 2.1"}
      ]
    end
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

  @repo """
  defmodule Test.Repo do
    use AshPostgres.Repo, otp_app: :test

    def installed_extensions() do
      ["ash-functions"]
    end
  end
  """

  @resource """
  defmodule Test.Post do
    use Ash.Resource,
      domain: Test.Domain,
      data_layer: AshPostgres.DataLayer

    use Aska.NanoId

    attributes do
      nanoid()
    end
  end
  """

  defp project() do
    test_project(
      files: %{
        "mix.exs" => @mix_exs,
        "lib/test/application.ex" => @application,
        "lib/test/repo.ex" => @repo,
        "lib/test/post.ex" => @resource,
      }
    )
  end

  defp run(task, argv \\ []), do: Igniter.compose_task(project(), task, argv)

  defp changes(igniter), do: igniter |> diff() |> IO.iodata_to_binary()

  defp patched(patchers) do
    Enum.reduce(patchers, project(), &Igniter.compose_task(&2, &1, []))
  end

  describe "mix aska.install" do
    test "every patcher is a task of its own" do
      for patcher <- Updater.patchers() do
        assert Mix.Task.get(patcher), "#{patcher} is not a Mix task"
      end
    end

    test "changes what the patchers change, and nothing more" do
      installed = run("aska.install")
      patched = patched(Updater.patchers())

      assert changes(installed) =~ "Aska.Types.NanoId.PsqlExtension"
      assert changes(installed) =~ "Aska.NanoId.Telemetry"
      assert changes(installed) =~ "Aska.NanoId.Extension"
      assert changes(installed) == changes(patched)
      assert installed.notices == patched.notices
    end

    test "changes nothing when run again" do
      {:ok, igniter, _} = run("aska.install") |> apply_igniter()

      igniter |> Igniter.compose_task("aska.install", []) |> assert_unchanged()
    end
  end

  describe "mix aska.update" do
    test "runs everything by default" do
      assert changes(run("aska.update")) == changes(run("aska.install"))
    end

    test "runs the patchers between two update versions" do
      updated = run("aska.update", ["--from-version", "0", "--to-version", "1"])

      assert changes(updated) == changes(patched(Updater.patchers(0, 1)))
    end

    test "changes nothing for a project that is up to date" do
      latest = to_string(Updater.latest())

      run("aska.update", ["--from-version", latest]) |> assert_unchanged()
    end

    test "refuses versions that do not exist" do
      beyond = to_string(Updater.latest() + 1)

      igniter = run("aska.update", ["--to-version", beyond])

      assert [issue] = igniter.issues
      assert issue =~ "update versions go from 0 to #{Updater.latest()}"
    end
  end

  describe "mix aska.upgrade" do
    test "runs the patchers between two versions of the package" do
      upgraded = run("aska.upgrade", ["0.1.0", "0.2.0"])

      assert changes(upgraded) == changes(patched(Updater.patchers(0, 1)))
    end

    test "changes nothing between versions at the same update version" do
      run("aska.upgrade", ["0.2.0", "0.2.5"]) |> assert_unchanged()
    end

    test "changes nothing when going back" do
      run("aska.upgrade", ["0.2.0", "0.1.0"]) |> assert_unchanged()
    end
  end
end
