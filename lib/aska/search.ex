defmodule Aska.Search do
  @moduledoc """
  A DSL for creating a `search` action that takes
  a `query` string, which will be queried against
  the list of fields included in the call to this
  macro.
  """

  @default_pagination_opts [
    keyset?: true,
    offset?: true,
    required?: false,
  ]

  @doc """
  Creates a new `search` action that takes a `query` string, and returns the
  records whose `calculation_name` score for it is above a threshold, best
  match first.

  The resource needs the calculation, declared with `search_calculation/2`,
  and an `updated_at` attribute, which orders equal scores.

  ## Options

    * `:default_limit` - the default of the action's `limit` argument.
      Defaults to `10`.
    * `:default_limit_min` - the lowest `limit` the action accepts. Defaults
      to `1`.
    * `:default_threshold` - the default of the action's `threshold`
      argument, the score a record has to exceed. Defaults to `0.75`.
    * `:calculation_arg_name` - the name of the calculation's argument that
      takes the query. Defaults to `:query`.
    * `:pagination` - the options of the action's `pagination`, or `false`
      for an action that cannot be paginated. Defaults to
      `#{inspect(@default_pagination_opts)}`: pagination is optional, so the
      action returns a list unless it is called with `page:`.

  The `limit` argument caps the search as a whole, also when paginating: a
  page never holds more than `limit` records.

  The following code is injected in-place, with the defaults:

    ```elixir
    read :search do
      argument :query, :string do
        allow_nil? false
      end

      argument :threshold, :float do
        allow_nil? false
        default 0.75
      end

      argument :limit, :integer do
        allow_nil? false
        default 10

        constraints min: 1
      end

      pagination keyset?: true, offset?: true, required?: false

      prepare build(
                filter: [search_score: {%{query: arg(:query)}, greater_than: arg(:threshold)}],
                limit: arg(:limit),
                sort: [
                  search_score: {%{query: arg(:query)}, :desc},
                  updated_at: :desc,
                ]
              )
    end
    ```
  """
  @spec search_action(calculation_name :: atom(), opts :: Keyword.t()) :: Macro.t()
  defmacro search_action(calculation_name, opts \\ []) do
    default_limit = Keyword.get(opts, :default_limit, 10)
    default_limit_min = Keyword.get(opts, :default_limit_min, 1)
    default_threshold = Keyword.get(opts, :default_threshold, 0.75)
    calculation_arg_name = Keyword.get(opts, :calculation_arg_name, :query)

    pagination =
      case Keyword.get(opts, :pagination, @default_pagination_opts) do
        false -> nil
        pagination -> pagination
      end

    pagination_block =
      if pagination do
        quote generated: true, location: :keep do
          pagination unquote(pagination)
        end
      end

    quote generated: true, location: :keep do
      read :search do
        unquote(pagination_block)

        argument :query, :string do
          allow_nil? false
        end

        argument :threshold, :float do
          allow_nil? false
          default unquote(default_threshold)
        end

        argument :limit, :integer do
          allow_nil? false
          default unquote(default_limit)

          constraints min: unquote(default_limit_min)
        end

        prepare build(
                  filter: [
                    {unquote(calculation_name),
                     {%{unquote(calculation_arg_name) => arg(:query)},
                      greater_than: arg(:threshold)}},
                  ],
                  limit: arg(:limit),
                  sort: [
                    {unquote(calculation_name),
                     {%{unquote(calculation_arg_name) => arg(:query)}, :desc}},
                    {:updated_at, :desc},
                  ]
                )
      end
    end
  end

  defp build_trgm_call({name, :cast}) do
    quote do
      trigram_similarity(type(unquote(name), :string), ^arg(:query))
    end
  end

  defp build_trgm_call(name) do
    quote do
      trigram_similarity(unquote(name), ^arg(:query))
    end
  end

  defp build_trgm_calls(fields) do
    fields
    |> Enum.map(&build_trgm_call/1)
  end

  defmacro search_calculation(calculation_name, fields) do
    question_marks =
      1..Enum.count(fields)
      |> Enum.map_join(", ", fn _ -> "?" end)

    greatest = "greatest(#{question_marks})"
    trgm_calls = build_trgm_calls(fields)

    quote generated: true, location: :keep do
      calculate unquote(calculation_name),
                :float,
                expr(
                  fragment(
                    unquote(greatest),
                    unquote_splicing(trgm_calls)
                  )
                ) do
        argument :query, :string do
          allow_nil? false
        end
      end
    end
  end

  @doc false
  @spec __using__(opts :: Keyword.t()) :: Macro.t()
  defmacro __using__(_opts) do
    module = __MODULE__

    quote generated: true, location: :keep do
      require unquote(module)

      import unquote(module),
        only: [
          search_action: 1,
          search_action: 2,
          search_calculation: 2,
        ]
    end
  end
end
