if Code.ensure_loaded?(Nanoid) do
  defmodule Aska.NanoId do
    @moduledoc """
    Generates NanoIDs, and holds the size and alphabet they are made with.

    `use Aska.NanoId` imports a `nanoid` macro for `attributes`, which always
    generates the ID in Elixir. It is the older way to declare one:
    `Aska.NanoId.Extension` adds the same `nanoid` to a resource, and lets
    the data layer generate the ID where it can. `mix aska.patch.nanoid_dsl`
    moves a project's resources over. A resource uses one or the other, not
    both.
    """

    @default_quote_opts location: :keep, generated: true

    defp defaults() do
      [
        # Ash opts
        allow_nil?: false,
        default: &Aska.NanoId.generate/0,
        description: "A NanoID string. They're easier to copy-paste and makes for nicer links.",
        public?: false,
        primary_key?: true,
      ]
    end

    defp nanoid_block(field_name, opts) do
      quote [{:bind_quoted, field_name: field_name, opts: opts} | @default_quote_opts] do
        attribute unquote(field_name), :nanoid, unquote(opts)
      end
    end

    @doc """
    Generates an `id` attribute of type `NanoID`, which is a string generated from
    a pre-configured alphabet and size

    The name of the field can be customized by passing an atom as the first
    argument, `field_name`.
    """
    defmacro nanoid(field_name, opts) do
      opts = Keyword.merge(defaults(), Macro.prewalk(opts, &Macro.expand(&1, __CALLER__)))

      nanoid_block(field_name, opts)
    end

    @doc """
    See `nanoid/2` for more information.
    """
    defmacro nanoid(field_name) when is_atom(field_name) do
      quote @default_quote_opts do
        nanoid unquote(field_name), []
      end
    end

    defmacro nanoid(opts) when is_list(opts) do
      quote @default_quote_opts do
        nanoid :id, unquote(opts)
      end
    end

    @doc """
    See `nanoid/2` for more information.
    """
    defmacro nanoid() do
      quote @default_quote_opts do
        nanoid :id, []
      end
    end

    @doc false
    defmacro __using__(_opts) do
      id_module = __MODULE__

      quote @default_quote_opts do
        require unquote(id_module)
        import unquote(id_module), only: [nanoid: 0, nanoid: 1, nanoid: 2]
      end
    end

    ###
    # Public interface
    ###

    @default_alphabet "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ"

    @alphabet Application.compile_env(:aska, :default_alphabet, @default_alphabet)
    @default_size Application.compile_env(:aska, :default_size, 12)

    @doc "Returns the default alphabet used to generate NanoIDs."
    def alphabet() do
      @alphabet
    end

    @doc "Returns the default size used to generate NanoIDs."
    def default_size() do
      @default_size
    end

    @doc """
    Generates a new `Nanoid` of the pre-configured length/size.
    """
    def generate(size \\ default_size(), alphabet \\ alphabet()) do
      Nanoid.generate(size, alphabet)
    end
  end
end
