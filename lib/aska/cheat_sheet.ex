defmodule Aska.CheatSheet do
  @moduledoc """
  Provides a bunch of short macros for declaring most the common `Ash.Resource`
  things more neatly
  """

  @optional_opts [
    allow_nil?: true,
    public?: true,
  ]

  @required_opts [
    allow_nil?: false,
    public?: true,
  ]

  @default_quote_opts location: :keep, generated: true

  @macro_types %{
                 atom: :atom,
                 bool: :boolean,
                 ci_string: :ci_string,
                 date: :date,
                 decimal: :decimal,
                 int: :integer,
                 string: :string,
                 tz: :timestamptz,
                 tz_usec: :timestamptz_usec,
                 utc: :utc_datetime,
                 utc_usec: :utc_datetime_usec,
                 map: :map,
               }
               |> Stream.flat_map(fn {name, type} ->
                 [{name, type}, {String.to_atom("#{name}!"), type}]
               end)
               |> Enum.into(%{})

  @generate_macros [
                     {:array, nil, 3},
                     {:array!, nil, 3},
                     {:optional, nil, 3},
                     {:required!, nil, 3},
                   ] ++
                     (@macro_types
                      |> Stream.map(fn {name, type} ->
                        {name, type, 2}
                      end)
                      |> Enum.into([])
                      |> Enum.sort_by(&(elem(&1, 0) || elem(&1, 2))))
  @optional_arities @generate_macros
                    |> Enum.map(&update_in(&1, [Access.elem(2)], fn arity -> arity - 1 end))
                    |> Enum.sort_by(&elem(&1, 0))

  @all_macros (@generate_macros ++ @optional_arities)
              |> Enum.sort_by(&elem(&1, 0))

  @doc "The default attribute opts for an optional field"
  def def_optional_opts(), do: @optional_opts

  @doc "The default attribute opts for a requred field"
  def def_required_opts(), do: @required_opts

  @doc "A list of all the macros"
  def macros(), do: @all_macros

  bang_fun? = fn name -> String.ends_with?(to_string(name), "!") end

  for {macro_name, type, arity} <- @generate_macros do
    {default_opts, doc_desc} =
      if bang_fun?.(macro_name),
        do: {@required_opts, "required"},
        else: {@optional_opts, "optional"}

    cond do
      macro_name in [:array, :array!] ->
        @doc """
        Returns an attribute of type `{:array, type}` that is #{doc_desc}
        """
        defmacro unquote(macro_name)(name, type, opts \\ []) do
          primitive_block(name, {:array, type}, prew(opts, __CALLER__, unquote(default_opts)))
        end

      arity == 3 ->
        @doc """
        Returns an attribute of type `type` that is #{doc_desc}
        """
        defmacro unquote(macro_name)(name, type, opts \\ []) do
          primitive_block(name, type, prew(opts, __CALLER__, unquote(default_opts)))
        end

      arity == 2 ->
        @doc """
        Returns an attribute of type `#{inspect(type)}` that is #{doc_desc}
        """
        defmacro unquote(macro_name)(name, opts \\ []) do
          primitive_block(name, unquote(type), prew(opts, __CALLER__, unquote(default_opts)))
        end

      true ->
        nil
    end
  end

  @doc """
  Performs a prewalk, expanding completely, merging the result with `default`
  """
  def prew(opts, caller, default, fun \\ &Macro.expand/2) do
    Keyword.merge(default, Macro.prewalk(opts, &fun.(&1, caller)))
  end

  @doc "Performs a prewalk, expanding once"
  def prew_once(opts, caller, default) do
    prew(opts, caller, &Macro.expand_once/2, default)
  end

  @doc """
  Automatically import a bunch of shortcut macros for eeeez coding
  """
  defmacro __using__(opts) do
    opts = prew(opts, __CALLER__, [])

    quote @default_quote_opts do
      import unquote(__MODULE__), unquote(opts)
    end
  end

  # # #
  # ! Private functions
  # # #

  defp primitive_block(name, type, opts) do
    quote @default_quote_opts do
      attribute unquote(name), unquote(type), unquote(opts)
    end
  end
end
