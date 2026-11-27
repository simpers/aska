if Code.ensure_loaded?(Nanoid) do
  defmodule Aska.NanoId.Extension do
    @moduledoc """
    A resource extension that sets Postgres up to generate the NanoIDs
    declared with `nanoid generated_by: :database`.

    ```elixir
    use Ash.Resource,
      data_layer: AshPostgres.DataLayer,
      extensions: [Aska.NanoId.Extension]
    ```

    For every such attribute, it adds to what the migration generator writes:

      * without `:retries`, `nanoid()` as the column default;
      * with `:retries`, a `BEFORE INSERT` trigger that generates the ID,
        generates again while it is taken, and warns when a free one took
        more than that many retries.

    Both need the `nanoid()` functions of `Aska.Types.NanoId.PsqlExtension`
    in the database, and the resource to use `AshPostgres.DataLayer`.

    The trigger checks for the ID before the row is inserted, so two
    transactions generating the same ID at the same moment can both pass the
    check. The primary key still refuses the second.
    """

    use Spark.Dsl.Extension, transformers: [Aska.NanoId.Extension.Transformer]
  end

  defmodule Aska.NanoId.Extension.Transformer do
    @moduledoc false

    use Spark.Dsl.Transformer

    alias Ash.Resource.Info
    alias Spark.Dsl.Transformer
    alias Spark.Error.DslError

    @impl Spark.Dsl.Transformer
    def transform(dsl_state) do
      dsl_state
      |> Info.attributes()
      |> Enum.filter(&database_generated?/1)
      |> Enum.reduce_while({:ok, dsl_state}, fn attribute, {:ok, dsl_state} ->
        case set_up(dsl_state, attribute) do
          {:ok, dsl_state} -> {:cont, {:ok, dsl_state}}
          {:error, error} -> {:halt, {:error, error}}
        end
      end)
    end

    # # #
    # ! Private functions
    # # #

    defp database_generated?(attribute) do
      attribute.type == Aska.Types.NanoId and attribute.constraints[:generated_by] == :database
    end

    if Code.ensure_loaded?(AshPostgres.DataLayer) do
      defp set_up(dsl_state, attribute) do
        if Transformer.get_persisted(dsl_state, :data_layer) == AshPostgres.DataLayer do
          case attribute.constraints[:retries] do
            nil -> {:ok, add_default(dsl_state, attribute)}
            retries -> {:ok, add_trigger(dsl_state, attribute, retries)}
          end
        else
          unsupported(dsl_state, attribute)
        end
      end

      defp add_default(dsl_state, attribute) do
        defaults =
          dsl_state
          |> Transformer.get_option([:postgres], :migration_defaults, [])
          |> Keyword.put_new(attribute.name, ~S[fragment("nanoid()")])

        Transformer.set_option(dsl_state, [:postgres], :migration_defaults, defaults)
      end

      defp add_trigger(dsl_state, attribute, retries) do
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
          FOR EACH ROW EXECUTE FUNCTION nanoid_generate('#{column}', '#{retries}')
          """,
          down: "DROP TRIGGER IF EXISTS #{trigger} ON #{qualified_table}",
        }

        Transformer.add_entity(dsl_state, [:postgres, :custom_statements], statement)
      end
    else
      defp set_up(dsl_state, attribute), do: unsupported(dsl_state, attribute)
    end

    defp unsupported(dsl_state, attribute) do
      {:error,
       DslError.exception(
         module: Transformer.get_persisted(dsl_state, :module),
         path: [:attributes, attribute.name],
         message: "`generated_by: :database` needs the resource to use `AshPostgres.DataLayer`"
       )}
    end
  end
end
