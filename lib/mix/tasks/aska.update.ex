defmodule Mix.Tasks.Aska.Update.Docs do
  @moduledoc false

  @spec short_doc() :: String.t()
  def short_doc() do
    "Makes the changes a project needs between two of Aska's update versions"
  end

  @spec example() :: String.t()
  def example() do
    "mix aska.update --from-version 0 --to-version #{Aska.Updater.latest()}"
  end

  @spec long_doc() :: String.t()
  def long_doc() do
    """
    #{short_doc()}

    Runs the patchers of every update version after `--from-version`, up to
    and including `--to-version`. See `Aska.Updater` for what an update
    version is. The newest is #{Aska.Updater.latest()}.

    `mix aska.upgrade` does the same from versions of the Aska package.

    ## Options

      * `--from-version` - the update version the project is at. The default
        is 0, a project without Aska, which runs everything.
      * `--to-version` - the update version to get to. The default is the
        newest.

    ## Example

    ```sh
    #{example()}
    ```
    """
  end
end

if Code.ensure_loaded?(Igniter) do
  defmodule Mix.Tasks.Aska.Update do
    @shortdoc "#{__MODULE__.Docs.short_doc()}"

    @moduledoc __MODULE__.Docs.long_doc()

    use Igniter.Mix.Task

    @impl Igniter.Mix.Task
    def info(_argv, _composing_task) do
      %Igniter.Mix.Task.Info{
        group: :aska,
        example: __MODULE__.Docs.example(),
        composes: Aska.Updater.patchers(),
        schema: [from_version: :integer, to_version: :integer],
        defaults: [from_version: 0, to_version: Aska.Updater.latest()],
      }
    end

    @impl Igniter.Mix.Task
    def igniter(igniter) do
      options = igniter.args.options

      Aska.Updater.run(igniter, options[:from_version], options[:to_version])
    rescue
      error in ArgumentError -> Igniter.add_issue(igniter, Exception.message(error))
    end
  end
end
