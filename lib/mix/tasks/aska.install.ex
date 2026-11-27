defmodule Mix.Tasks.Aska.Install.Docs do
  @moduledoc false

  @patchers ["aska.patch.nanoid_extension"]

  @spec patchers() :: [String.t()]
  def patchers(), do: @patchers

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

    It changes nothing itself: it runs Aska's patchers, each of which is a
    task that can also be run alone, for example on a project that already
    has Aska:

    #{Enum.map_join(@patchers, "\n", &"  * `mix #{&1}`")}

    Every patcher only adds what is missing, so this is safe to run again.
    `mix igniter.install aska` runs it after adding the dependency.

    ## Example

    ```sh
    #{example()}
    ```
    """
  end
end

defmodule Mix.Tasks.Aska.Install do
  @patchers __MODULE__.Docs.patchers()

  @doc "The tasks `mix aska.install` runs, in order."
  @spec patchers() :: [String.t()]
  def patchers(), do: @patchers

  if Code.ensure_loaded?(Igniter) do
    @shortdoc "#{__MODULE__.Docs.short_doc()}"

    @moduledoc __MODULE__.Docs.long_doc()

    use Igniter.Mix.Task

    @impl Igniter.Mix.Task
    def info(_argv, _composing_task) do
      %Igniter.Mix.Task.Info{
        group: :aska,
        example: __MODULE__.Docs.example(),
        composes: @patchers,
      }
    end

    @impl Igniter.Mix.Task
    def igniter(igniter) do
      Enum.reduce(@patchers, igniter, &Igniter.compose_task(&2, &1, []))
    end
  end
end
