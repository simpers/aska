defmodule Aska.Timestamps do
  @moduledoc """
  A DSL for creating timestamp attributes.
  """

  @doc false
  def timestamp_block(name, type, opts) do
    quote generated: true, location: :keep do
      attribute unquote(name), unquote(type), unquote(opts)
    end
  end

  @doc """
  Creates a new timestamp attribute with the name `deleted_at`,
  following the project's conventions.
  """
  @spec deleted_at() :: Macro.t()
  defmacro deleted_at() do
    quote generated: true do
      Aska.Timestamps.timestamp_block(:deleted_at,
        public?: false,
        writable?: false,
        allow_nil?: true,
        default: nil,
        description: "The timestamp for when the record was deleted."
      )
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

    Aska.Timestamps.timestamp_block(name, datetime_type, opts)
  end

  @spec set_defaults(opts :: Keyword.t()) :: Keyword.t()
  defp set_defaults(opts) do
    [
      allow_nil?: false,
      datetime_type: :utc_datetime_usec,
      default: &DateTime.utc_now/0,
      match_other_defaults?: false,
      public?: false,
      writable?: false
    ]
    |> Keyword.merge(opts)
  end

  @doc false
  @spec __using__(Keyword.t()) :: Macro.t()
  defmacro __using__(opts \\ []) do
    module = __MODULE__

    except = Keyword.get(opts, :except, [])
    only = Keyword.get(opts, :only, [])

    if Keyword.has_key?(opts, :except) && Enum.empty?(except) do
      raise ArgumentError,
        message: "expects a list of functions to exclude from importing when passing `:except`"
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
