if Code.ensure_loaded?(Nanoid) do
  defmodule Aska.NanoId.Declaration do
    @moduledoc false

    # What `nanoid` in `attributes` is read into, before it becomes an
    # `Ash.Resource.Attribute`: Spark drops the options the struct it builds
    # has no field for, and an attribute has none for these three.
    @own_options [
      generated_by: [
        type: {:in, [:auto, :elixir, :data_layer]},
        default: :auto,
        doc: """
        Where the ID is generated. `:data_layer` leaves it to Postgres, also
        for bulk inserts and rows inserted outside of Ash, and `:elixir`
        generates it when a record is created. `:auto` is `:data_layer` when
        the resource uses `AshPostgres.DataLayer`, and `:elixir` otherwise.
        """,
      ],
      retries: [
        type: :non_neg_integer,
        doc: """
        When the data layer generates: check that the ID is free and generate
        again when it is taken, reporting it (see `Aska.NanoId.Telemetry`)
        when a free one took more than this many retries. Without it, the ID
        is a plain column default, and a collision fails the insert.
        """,
      ],
      size: [
        type: :pos_integer,
        doc: "The number of characters. The default is `Aska.NanoId.default_size/0`.",
      ],
    ]

    @schema Ash.Resource.Attribute.attribute_schema()
            |> Keyword.drop([:type, :constraints, :generated?])
            |> Spark.Options.Helpers.set_default!(:allow_nil?, false)
            |> Spark.Options.Helpers.set_default!(:public?, false)
            |> Spark.Options.Helpers.set_default!(:primary_key?, true)
            |> Spark.Options.Helpers.set_default!(
              :description,
              "A NanoID string. They're easier to copy-paste and makes for nicer links."
            )
            |> Keyword.merge(@own_options)

    defstruct Keyword.keys(@schema) ++ [:__spark_metadata__]

    @spec schema() :: keyword()
    def schema(), do: @schema

    @doc """
    Turns the declaration into the attribute. Who generates the ID is settled
    later, by `Aska.NanoId.Extension.Transformer`, which can see the data
    layer.
    """
    @spec to_attribute(struct()) :: {:ok, Ash.Resource.Attribute.t()} | {:error, term()}
    def to_attribute(%__MODULE__{} = declaration) do
      constraints =
        declaration
        |> Map.take(Keyword.keys(@own_options))
        |> Enum.reject(fn {_option, value} -> is_nil(value) end)

      fields =
        declaration
        |> Map.from_struct()
        |> Map.drop(Keyword.keys(@own_options))
        |> Map.merge(%{type: Aska.Types.NanoId, constraints: constraints, generated?: false})

      Ash.Resource.Attribute
      |> struct(fields)
      |> Ash.Resource.Attribute.transform()
    end
  end

  defmodule Aska.NanoId.Extension do
    @nanoid %Spark.Dsl.Entity{
      name: :nanoid,
      describe: """
      Declares a non-nil, private primary key of type `Aska.Types.NanoId`,
      named `id` unless a name is given.

      Accepts the options of `d:Ash.Resource.Dsl.attributes.attribute` except
      `type`, `constraints` and `generated?`.
      """,
      examples: [
        "nanoid()",
        "nanoid :slug, primary_key?: false",
        "nanoid retries: 4, size: 16",
      ],
      args: [{:optional, :name, :id}],
      target: Aska.NanoId.Declaration,
      schema: Aska.NanoId.Declaration.schema(),
      transform: {Aska.NanoId.Declaration, :to_attribute, []},
    }

    @moduledoc """
    A resource extension that adds `nanoid` to `attributes`, and sets up
    whatever generates the ID.

    ```elixir
    use Ash.Resource,
      data_layer: AshPostgres.DataLayer,
      extensions: [Aska.NanoId.Extension]

    attributes do
      nanoid()
    end
    ```

    ## Who generates the ID

    A resource that uses `AshPostgres.DataLayer` has Postgres generate it, so
    bulk inserts and rows inserted outside of Ash get one too. Any other
    resource generates it in Elixir, with `Aska.NanoId.generate/0`.
    `generated_by: :elixir` or `generated_by: :data_layer` overrides that.

    In Postgres, the migration generator is given:

      * without `:retries`, a call to `nanoid()` as the column default;
      * with `:retries`, a `BEFORE INSERT` trigger that generates the ID,
        generates again while it is taken, and reports it when a free one
        took more than that many retries. See `Aska.NanoId.Telemetry` for the
        report.

    Both pass the size and the alphabet of the ID to Postgres, so a change to
    `:size`, or to `:default_size` or `:default_alphabet` in the config, is in
    the next `mix ash_postgres.generate_migrations`. IDs that already exist
    are left as they are: the column is text, and the type does not check the
    length.

    Both need the functions of `Aska.Types.NanoId.PsqlExtension` in the
    database, which `mix aska.install` adds to the repo.

    The trigger checks for the ID before the row is inserted, so two
    transactions generating the same ID at the same moment can both pass the
    check. The primary key still refuses the second.

    ## Options

    #{Spark.Options.docs(Aska.NanoId.Declaration.schema())}
    """

    use Spark.Dsl.Extension,
      dsl_patches: [%Spark.Dsl.Patch.AddEntity{section_path: [:attributes], entity: @nanoid}],
      transformers: [Aska.NanoId.Extension.Transformer]
  end

  defmodule Aska.NanoId.Extension.Transformer do
    @moduledoc false

    use Spark.Dsl.Transformer

    alias Ash.Resource.Info
    alias Spark.Dsl.Transformer
    alias Spark.Error.DslError

    # The attributes change here, so this runs before anything reads them.
    @impl Spark.Dsl.Transformer
    def before?(_transformer), do: true

    @impl Spark.Dsl.Transformer
    def transform(dsl_state) do
      dsl_state
      |> Info.attributes()
      |> Enum.filter(&declared?/1)
      |> Enum.reduce_while({:ok, dsl_state}, fn attribute, {:ok, dsl_state} ->
        case set_up(dsl_state, attribute, generated_by(dsl_state, attribute)) do
          {:ok, dsl_state} -> {:cont, {:ok, dsl_state}}
          {:error, error} -> {:halt, {:error, error}}
        end
      end)
    end

    # # #
    # ! Private functions
    # # #

    # Only what `nanoid` declared says who generates it. A plain attribute of
    # the type, such as a foreign key, is left alone.
    defp declared?(attribute) do
      attribute.type == Aska.Types.NanoId and
        Keyword.has_key?(attribute.constraints, :generated_by)
    end

    defp generated_by(dsl_state, attribute) do
      case attribute.constraints[:generated_by] do
        :auto ->
          # A default of its own generates the ID.
          if is_nil(attribute.default) and postgres?(dsl_state),
            do: :data_layer,
            else: :elixir

        generated_by ->
          generated_by
      end
    end

    defp set_up(dsl_state, attribute, :elixir) do
      if attribute.constraints[:retries] do
        error(dsl_state, attribute, "`:retries` needs the data layer to generate the ID")
      else
        {:ok,
         replace(dsl_state, attribute, %{
           default: attribute.default || generator(attribute.constraints[:size]),
         })}
      end
    end

    defp set_up(dsl_state, attribute, :data_layer) do
      if postgres?(dsl_state) do
        {:ok,
         dsl_state
         |> replace(attribute, %{default: nil, generated?: true})
         |> generate_in_postgres(attribute)}
      else
        error(
          dsl_state,
          attribute,
          "`generated_by: :data_layer` needs the resource to use `AshPostgres.DataLayer`"
        )
      end
    end

    defp generator(nil), do: &Aska.NanoId.generate/0
    defp generator(size), do: {Aska.NanoId, :generate, [size]}

    defp replace(dsl_state, attribute, changes) do
      generated_by = if changes[:generated?], do: :data_layer, else: :elixir
      constraints = Keyword.put(attribute.constraints, :generated_by, generated_by)

      Transformer.replace_entity(
        dsl_state,
        [:attributes],
        struct(attribute, Map.put(changes, :constraints, constraints)),
        &(&1.name == attribute.name)
      )
    end

    if Code.ensure_loaded?(AshPostgres.DataLayer) do
      alias Aska.Types.NanoId.PsqlExtension

      defp postgres?(dsl_state) do
        Transformer.get_persisted(dsl_state, :data_layer) == AshPostgres.DataLayer
      end

      defp generate_in_postgres(dsl_state, attribute) do
        size = attribute.constraints[:size] || Aska.NanoId.default_size()

        case attribute.constraints[:retries] do
          nil -> add_default(dsl_state, attribute, size)
          retries -> add_trigger(dsl_state, attribute, retries, size)
        end
      end

      defp add_default(dsl_state, attribute, size) do
        defaults =
          dsl_state
          |> Transformer.get_option([:postgres], :migration_defaults, [])
          |> Keyword.put_new(attribute.name, ~s[fragment("#{PsqlExtension.call(size)}")])

        Transformer.set_option(dsl_state, [:postgres], :migration_defaults, defaults)
      end

      defp add_trigger(dsl_state, attribute, retries, size) do
        table = Transformer.get_option(dsl_state, [:postgres], :table)
        schema = Transformer.get_option(dsl_state, [:postgres], :schema)
        column = attribute.source || attribute.name
        trigger = ~s("#{table}_#{column}_nanoid")

        qualified_table =
          if schema, do: ~s("#{schema}"."#{table}"), else: ~s("#{table}")

        statement = %AshPostgres.Statement{
          name: :"#{column}_nanoid_trigger",
          code?: false,
          up: """
          CREATE TRIGGER #{trigger}
          BEFORE INSERT ON #{qualified_table}
          FOR EACH ROW EXECUTE FUNCTION nanoid_generate(#{PsqlExtension.trigger_arguments(column, retries, size)})
          """,
          down: "DROP TRIGGER IF EXISTS #{trigger} ON #{qualified_table}",
        }

        Transformer.add_entity(dsl_state, [:postgres, :custom_statements], statement)
      end
    else
      defp postgres?(_dsl_state), do: false

      defp generate_in_postgres(dsl_state, _attribute), do: dsl_state
    end

    defp error(dsl_state, attribute, message) do
      {:error,
       DslError.exception(
         module: Transformer.get_persisted(dsl_state, :module),
         path: [:attributes, attribute.name],
         message: message
       )}
    end
  end
end
