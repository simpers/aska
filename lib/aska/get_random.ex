defmodule Aska.GetRandom do
  @moduledoc """
  Adds a read action called `:get_random`
  """

  @doc """
  Returns the actual code block that declares the read action
  """
  def get_random_block() do
    quote generated: true, location: :keep do
      read :get_random do
        get? true

        prepare fn query, _ctx ->
          require Ash.Sort

          query
          |> Ash.Query.sort(Ash.Sort.expr_sort(fragment("RANDOM()")))
          |> Ash.Query.limit(1)
        end
      end
    end
  end

  @doc """
  Adds a read action called `:get_random`, that will sort with the `"RANDOM()"`
  function in a fragment, limiting the result to `1` and returning that.
  """
  defmacro get_random() do
    get_random_block()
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
