defmodule Mix.Tasks.Aska.Upgrade.Docs do
  @moduledoc false

  @spec short_doc() :: String.t()
  def short_doc() do
    "Makes the changes a project needs between two versions of the Aska package"
  end

  @spec example() :: String.t()
  def example() do
    "mix aska.upgrade 0.1.0 0.2.0"
  end

  @spec long_doc() :: String.t()
  def long_doc() do
    """
    #{short_doc()}

    `mix igniter.upgrade aska` runs this with the version the project had and
    the one it got. It works out the update version each of them is at, and
    does what `mix aska.update` does between those. See `Aska.Updater`.

    ## Example

    ```sh
    #{example()}
    ```
    """
  end
end

if Code.ensure_loaded?(Igniter) do
  defmodule Mix.Tasks.Aska.Upgrade do
    @shortdoc "#{__MODULE__.Docs.short_doc()}"

    @moduledoc __MODULE__.Docs.long_doc()

    use Igniter.Mix.Task

    @impl Igniter.Mix.Task
    def info(_argv, _composing_task) do
      %Igniter.Mix.Task.Info{
        group: :aska,
        example: __MODULE__.Docs.example(),
        composes: Aska.Updater.patchers(),
        positional: [:from, :to],
      }
    end

    @impl Igniter.Mix.Task
    def igniter(igniter) do
      %{from: from, to: to} = igniter.args.positional

      from = Aska.Updater.version_at(from)
      to = Aska.Updater.version_at(to)

      # Going back to an older Aska is not something to patch for.
      if to > from,
        do: Aska.Updater.run(igniter, from, to),
        else: igniter
    rescue
      error in Version.InvalidVersionError -> Igniter.add_issue(igniter, Exception.message(error))
    end
  end
end
