defmodule Aska.GetRandom do
  @moduledoc """
  Adds a read action called `:get_random`
  """

  defmacro get_random() do
    get_random_block()
  end

  def get_random_block() do
    quote do
      read :get_random do
        get? true

        prepare fn query, _ctx ->
          query
          |> Ash.Query.sort(Ash.Sort.expr_sort(fragment("RANDOM()")))
          |> Ash.Query.limit(1)
        end
      end
    end
  end

  @doc """
  Imports the `get_random/0` macro
  """
  @spec __using__(opts :: Keyword.t()) :: Macro.t()
  defmacro __using__(_opts) do
    module = __MODULE__

    quote generated: true, location: :keep do
      require unquote(module)
      import unquote(module), only: [get_random: 0]
    end
  end
end
