defmodule Mix.Tasks.Aska.Patch.NanoidExtension.Docs do
  @moduledoc false

  @spec short_doc() :: String.t()
  def short_doc() do
    "Adds the NanoID Postgres extension to the project's repos"
  end

  @spec example() :: String.t()
  def example() do
    "mix aska.patch.nanoid_extension"
  end

  @spec long_doc() :: String.t()
  def long_doc() do
    """
    #{short_doc()}

    When the project has `nanoid` as a dependency and AshPostgres repos, it
    adds `Aska.Types.NanoId.PsqlExtension` to the `installed_extensions/0` of
    every repo, which installs the `nanoid()` functions in Postgres. The
    functions are created by the migration `mix
    ash_postgres.generate_migrations` writes afterwards.

    It only adds what is missing, so it is safe to run again, and on a project
    that had Aska before the extension existed. `mix aska.install` runs it.

    ## Example

    ```sh
    #{example()}
    ```
    """
  end
end

if Code.ensure_loaded?(Igniter) do
  defmodule Mix.Tasks.Aska.Patch.NanoidExtension do
    @shortdoc "#{__MODULE__.Docs.short_doc()}"

    @moduledoc __MODULE__.Docs.long_doc()

    use Igniter.Mix.Task

    alias Igniter.Project.Deps

    @nanoid_extension Aska.Types.NanoId.PsqlExtension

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
        do: add_to_repos(igniter),
        else: igniter
    end

    # # #
    # ! Private functions
    # # #

    if Code.ensure_loaded?(AshPostgres.Igniter) do
      defp add_to_repos(igniter) do
        {igniter, repos} = AshPostgres.Igniter.list_repos(igniter)

        Enum.reduce(repos, igniter, fn repo, igniter ->
          {igniter, before} = repo_source(igniter, repo)
          igniter = AshPostgres.Igniter.add_postgres_extension(igniter, repo, @nanoid_extension)
          {igniter, afterwards} = repo_source(igniter, repo)

          # Adding is a no-op when the extension is already listed.
          if before == afterwards,
            do: igniter,
            else:
              Igniter.add_notice(igniter, """
              #{inspect(@nanoid_extension)} was added to #{inspect(repo)}.installed_extensions/0.
              Run `mix ash_postgres.generate_migrations` and migrate to create `nanoid()` in Postgres.
              """)
        end)
      end

      defp repo_source(igniter, repo) do
        {:ok, {igniter, source, _zipper}} = Igniter.Project.Module.find_module(igniter, repo)

        {igniter, Rewrite.Source.get(source, :content)}
      end
    else
      defp add_to_repos(igniter), do: igniter
    end
  end
end
