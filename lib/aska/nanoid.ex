if Code.ensure_loaded?(Nanoid) do
  defmodule Aska.NanoId do
    @moduledoc """
    Provides a DSL module for generating NanoID:s on Ash resources.
    """

    @default_quote_opts location: :keep, generated: true

    @description "A NanoID string. They're easier to copy-paste and makes for nicer links."

    defp defaults(:elixir, nil) do
      [
        # Ash opts
        allow_nil?: false,
        default: &Aska.NanoId.generate/0,
        description: @description,
        public?: false,
        primary_key?: true,
      ]
    end

    defp defaults(:elixir, _retries) do
      raise ArgumentError, "`:retries` needs `generated_by: :database`"
    end

    # As `integer_primary_key`: the database fills it in, so there is no
    # default and it cannot be written.
    defp defaults(:database, retries) do
      constraints =
        if is_nil(retries),
          do: [generated_by: :database],
          else: [generated_by: :database, retries: retries]

      [
        allow_nil?: false,
        constraints: constraints,
        description: @description,
        generated?: true,
        public?: false,
        primary_key?: true,
        writable?: false,
      ]
    end

    defp defaults(generated_by, _retries) do
      raise ArgumentError,
            "`:generated_by` is `:elixir` or `:database`, got: #{Macro.to_string(generated_by)}"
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

    ## Options

    Any option of `attribute`, and:

      * `:generated_by` - `:elixir`, the default, generates the ID in Elixir
        when a record is created. `:database` leaves it to Postgres, also for
        bulk inserts and rows inserted outside of Ash.
      * `:retries` - with `generated_by: :database`: check that the ID is
        free and generate again when it is taken, warning in the Postgres log
        when a free one took more than this many retries. Without it, the ID
        is a plain column default, and a collision fails the insert.

    ## Generating in the database

    `generated_by: :database` needs three things:

      * `Aska.Types.NanoId.PsqlExtension` in the repo's
        `installed_extensions/0`, which `mix aska.install` adds;
      * `Aska.NanoId.Extension` among the resource's extensions, which writes
        the column default or the trigger into its migrations:

        ```elixir
        use Ash.Resource,
          data_layer: AshPostgres.DataLayer,
          extensions: [Aska.NanoId.Extension]
        ```

      * `mix ash_postgres.generate_migrations` afterwards.
    """
    defmacro nanoid(field_name, opts) do
      opts = Macro.prewalk(opts, &Macro.expand(&1, __CALLER__))
      {generated_by, opts} = Keyword.pop(opts, :generated_by, :elixir)
      {retries, opts} = Keyword.pop(opts, :retries)
      opts = Keyword.merge(defaults(generated_by, retries), opts)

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
