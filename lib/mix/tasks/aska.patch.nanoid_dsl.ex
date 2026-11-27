defmodule Mix.Tasks.Aska.Patch.NanoidDsl.Docs do
  @moduledoc false

  @spec short_doc() :: String.t()
  def short_doc() do
    "Moves resources from `use Aska.NanoId` to Aska.NanoId.Extension"
  end

  @spec example() :: String.t()
  def example() do
    "mix aska.patch.nanoid_dsl"
  end

  @spec long_doc() :: String.t()
  def long_doc() do
    """
    #{short_doc()}

    In every resource that has `use Aska.NanoId`, it removes that line and
    adds `Aska.NanoId.Extension` to the resource's extensions. The `nanoid`
    in `attributes` stays as it is written.

    The extension lets the data layer generate the ID on a resource that uses
    `AshPostgres.DataLayer`, where the macro always generated it in Elixir. So
    run `mix ash_postgres.generate_migrations` afterwards, which gives those
    columns their default. The repo needs the functions that `mix
    aska.patch.nanoid_extension` installs.

    A resource that is already moved is left alone, so it is safe to run
    again. `mix aska.install` runs it.

    ## Example

    ```sh
    #{example()}
    ```
    """
  end
end

if Code.ensure_loaded?(Igniter) do
  defmodule Mix.Tasks.Aska.Patch.NanoidDsl do
    @shortdoc "#{__MODULE__.Docs.short_doc()}"

    @moduledoc __MODULE__.Docs.long_doc()

    use Igniter.Mix.Task

    alias Igniter.Code.Module, as: CodeModule
    alias Igniter.Project.Module, as: ProjectModule
    alias Sourceror.Zipper

    @impl Igniter.Mix.Task
    def info(_argv, _composing_task) do
      %Igniter.Mix.Task.Info{
        group: :aska,
        example: __MODULE__.Docs.example(),
      }
    end

    @impl Igniter.Mix.Task
    def igniter(igniter) do
      {igniter, resources} =
        ProjectModule.find_all_matching_modules(igniter, fn _module, zipper ->
          uses?(zipper, Aska.NanoId) and uses?(zipper, Ash.Resource)
        end)

      case resources do
        [] ->
          igniter

        resources ->
          resources
          |> Enum.reduce(igniter, &move/2)
          |> Igniter.add_notice("""
          Moved from `use Aska.NanoId` to Aska.NanoId.Extension:
          #{Enum.map_join(resources, "\n", &"  * #{inspect(&1)}")}
          Those that use AshPostgres.DataLayer now have Postgres generate their IDs.
          Run `mix ash_postgres.generate_migrations` and migrate.
          """)
      end
    end

    # # #
    # ! Private functions
    # # #

    defp uses?(zipper, module), do: match?({:ok, _zipper}, CodeModule.move_to_use(zipper, module))

    defp move(resource, igniter) do
      igniter
      |> ProjectModule.find_and_update_module!(resource, fn zipper ->
        with {:ok, zipper} <- CodeModule.move_to_use(zipper, Aska.NanoId) do
          {:ok, Zipper.remove(zipper)}
        end
      end)
      |> Spark.Igniter.add_extension(resource, Ash.Resource, :extensions, Aska.NanoId.Extension)
    end
  end
end
