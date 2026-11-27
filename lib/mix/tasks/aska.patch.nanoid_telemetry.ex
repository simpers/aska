defmodule Mix.Tasks.Aska.Patch.NanoidTelemetry.Docs do
  @moduledoc false

  @spec short_doc() :: String.t()
  def short_doc() do
    "Adds Aska.NanoId.Telemetry to the application's supervision tree"
  end

  @spec example() :: String.t()
  def example() do
    "mix aska.patch.nanoid_telemetry"
  end

  @spec long_doc() :: String.t()
  def long_doc() do
    """
    #{short_doc()}

    When the project has `nanoid` as a dependency and AshPostgres repos, it
    adds `{Aska.NanoId.Telemetry, repos: [...]}` with those repos to the
    children of the application, so a trigger that had to retry to find a
    free NanoID is reported and logged. See `Aska.NanoId.Telemetry`.

    It leaves a child that is already there as it is, so it is safe to run
    again. `mix aska.install` runs it.

    ## Example

    ```sh
    #{example()}
    ```
    """
  end
end

if Code.ensure_loaded?(Igniter) do
  defmodule Mix.Tasks.Aska.Patch.NanoidTelemetry do
    @shortdoc "#{__MODULE__.Docs.short_doc()}"

    @moduledoc __MODULE__.Docs.long_doc()

    use Igniter.Mix.Task

    alias Igniter.Project.Deps

    @impl Igniter.Mix.Task
    def info(_argv, _composing_task) do
      %Igniter.Mix.Task.Info{
        group: :aska,
        example: __MODULE__.Docs.example(),
      }
    end

    @impl Igniter.Mix.Task
    def igniter(igniter) do
      if Deps.has_dep?(igniter, :nanoid),
        do: add_child(igniter),
        else: igniter
    end

    # # #
    # ! Private functions
    # # #

    if Code.ensure_loaded?(AshPostgres.Igniter) do
      defp add_child(igniter) do
        case AshPostgres.Igniter.list_repos(igniter) do
          {igniter, []} ->
            igniter

          {igniter, repos} ->
            Igniter.Project.Application.add_new_child(
              igniter,
              {Aska.NanoId.Telemetry, [repos: repos]},
              after: repos
            )
        end
      end
    else
      defp add_child(igniter), do: igniter
    end
  end
end
