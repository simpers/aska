defmodule Aska.ListActions do
  @moduledoc """
  A DSL for creating a standard list of `:read` actions for listing things.
  """

  @doc """
  Creates two new `:read` actions: `:list` and `:list_paginated`.
  """
  @spec list_actions() :: Macro.t()
  defmacro list_actions() do
    quote do
      read :list do
        primary? false
      end

      read :list_paginated do
        primary? false
        pagination offset?: true, countable: :by_default, default_limit: 10
      end
    end
  end

  @doc false
  @spec __using__(opts :: Keyword.t()) :: Macro.t()
  defmacro __using__(_opts) do
    module = __MODULE__

    quote generated: true, location: :keep do
      require unquote(module)
      import unquote(module), only: [list_actions: 0]
    end
  end
end
