defmodule Mix.Tasks.Aska.Install.Docs do
  @moduledoc false

  @spec short_doc() :: String.t()
  def short_doc() do
    "Installs Aska into a project"
  end

  @spec example() :: String.t()
  def example() do
    "mix aska.install"
  end

  @spec long_doc() :: String.t()
  def long_doc() do
    """
    #{short_doc()}

    It changes nothing itself: it runs every patcher of `Aska.Updater`, each
    of which is a task that can also be run alone:

    #{Enum.map_join(Aska.Updater.patchers(), "\n", &"  * `mix #{&1}`")}

    Every patcher only adds what is missing, so this is safe to run again.
    `mix igniter.install aska` runs it after adding the dependency. A project
    that already has Aska can run `mix aska.update` for only what is new.

    ## Example

    ```sh
    #{example()}
    ```
    """
  end
end

if Code.ensure_loaded?(Igniter) do
  defmodule Mix.Tasks.Aska.Install do
    @shortdoc "#{__MODULE__.Docs.short_doc()}"

    @moduledoc __MODULE__.Docs.long_doc()

    use Igniter.Mix.Task

    @impl Igniter.Mix.Task
    def info(_argv, _composing_task) do
      %Igniter.Mix.Task.Info{
        group: :aska,
        example: __MODULE__.Docs.example(),
        composes: Aska.Updater.patchers(),
      }
    end

    @impl Igniter.Mix.Task
    def igniter(igniter) do
      Aska.Updater.run(igniter)
    end
  end
end
