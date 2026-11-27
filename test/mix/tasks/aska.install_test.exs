defmodule Mix.Tasks.Aska.InstallTest do
  use ExUnit.Case, async: true

  import Igniter.Test

  @mix_exs """
  defmodule Test.MixProject do
    use Mix.Project

    def project do
      [app: :test, version: "0.1.0", deps: deps()]
    end

    defp deps do
      [
        {:ash_postgres, "~> 2.6"},
        {:nanoid, "~> 2.1"}
      ]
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

  defp project() do
    test_project(files: %{"mix.exs" => @mix_exs, "lib/test/repo.ex" => @repo})
  end

  defp changes(igniter), do: igniter |> diff() |> IO.iodata_to_binary()

  test "every patcher is a task of its own" do
    for patcher <- Mix.Tasks.Aska.Install.patchers() do
      assert Mix.Task.get(patcher), "#{patcher} is not a Mix task"
    end
  end

  test "changes what its patchers change, and nothing more" do
    installed = Igniter.compose_task(project(), "aska.install", [])

    patched =
      Enum.reduce(Mix.Tasks.Aska.Install.patchers(), project(), fn patcher, igniter ->
        Igniter.compose_task(igniter, patcher, [])
      end)

    assert changes(installed) =~ "Aska.Types.NanoId.PsqlExtension"
    assert changes(installed) == changes(patched)
    assert installed.notices == patched.notices
  end
end
