defmodule Aska.Timestamps do
  @moduledoc """
  A DSL for creating timestamp attributes.
  """

  @doc """
  Creates a new timestamp attribute with the name `deleted_at`,
  following the project's conventions.
  """
  @spec deleted_at() :: Macro.t()
  defmacro deleted_at() do
    module = __MODULE__

    quote generated: true do
      unquote(module).timestamp :deleted_at,
        public?: false,
        writable?: false,
        allow_nil?: true,
        default: nil,
        description: "The timestamp for when the record was deleted."
    end
  end

  @doc """
  Creates a new timestamp attribute with the given `name` and `opts`.
  """
  @spec timestamp(name :: atom(), opts :: Keyword.t()) :: Macro.t()
  defmacro timestamp(name, opts \\ []) do
    {datetime_type, opts} =
      opts
      |> set_defaults()
      |> Keyword.pop!(:datetime_type)

    quote generated: true do
      attribute unquote(name), unquote(datetime_type), unquote(opts)
    end
  end

  @spec set_defaults(opts :: Keyword.t()) :: Keyword.t()
  defp set_defaults(opts) do
    opts
    |> Keyword.put_new(:datetime_type, :utc_datetime_usec)
    |> Keyword.put_new(:allow_nil?, false)
    |> Keyword.put_new(:default, &DateTime.utc_now/0)
    |> Keyword.put_new(:match_other_defaults?, false)
    |> Keyword.put_new(:public?, false)
    |> Keyword.put_new(:writable?, false)
  end

  @doc false
  @spec __using__(Keyword.t()) :: Macro.t()
  defmacro __using__(opts \\ []) do
    module = __MODULE__

    except = Keyword.get(opts, :except, [])
    only = Keyword.get(opts, :only, [])

    if Keyword.has_key?(opts, :except) && Enum.empty?(except) do
      raise ArgumentError, message: "expects a list of functions to exclude from importing when passing `:except`"
    end

    if Keyword.has_key?(opts, :only) && Enum.empty?(only) do
      raise ArgumentError, message: "expects a list of functions to import when passing `:only`"
    end

    quote generated: true, location: :keep do
      require unquote(module)
      import unquote(module), unquote(opts)
    end
  end
end
