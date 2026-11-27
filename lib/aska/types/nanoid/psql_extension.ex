if Code.ensure_loaded?(Nanoid) and Code.ensure_loaded?(AshPostgres.CustomExtension) do
  defmodule Aska.Types.NanoId.PsqlExtension do
    @moduledoc """
    An `AshPostgres.CustomExtension` that installs a `nanoid()` function in
    Postgres, so the database can generate NanoIDs itself: as a column
    default, or for rows inserted outside of Ash.

    To install, add this module to your repo's `installed_extensions/0`:

    ```elixir
    def installed_extensions() do
      ["ash-functions", Aska.Types.NanoId.PsqlExtension]
    end
    ```

    And run `mix ash_postgres.generate_migrations` to generate the migration.

    The function is `nanoid(size, alphabet)`, and neither argument has a
    default. What calls it says how long the ID is and what it is made of:
    `Aska.NanoId.Extension` writes both into the column default or the
    trigger of every resource, so a change to a size or to the alphabet shows
    up in the next `mix ash_postgres.generate_migrations` instead of being
    hidden in the function. `call/2` builds such a call.

    The function needs `gen_random_bytes()`, so the migration also installs
    the `pgcrypto` extension.

    The SQL is that of [nanoid-postgres](https://github.com/viascom/nanoid-postgres).
    """

    use AshPostgres.CustomExtension, name: "aska_nanoid", latest_version: 1

    # A trigger gives up when this many generated IDs in a row were taken.
    @max_attempts 64

    # The SQLSTATE of the warning a trigger raises when a free ID took more
    # retries than its threshold.
    @retries_code Aska.NanoId.Telemetry.retries_code()

    @default_additional_bytes_factor 1.6

    @additional_bytes_factor Application.compile_env(
                               :aska,
                               :default_additional_bytes_factor,
                               @default_additional_bytes_factor
                             )

    # Characters that would end the SQL literal or the Elixir string the
    # alphabet is written into.
    @unsafe_characters ["'", "\"", "\\", "#"]

    @impl AshPostgres.CustomExtension
    def install(0) do
      """
      execute("CREATE EXTENSION IF NOT EXISTS pgcrypto")

      #{nanoid_optimized()}

      #{nanoid(@additional_bytes_factor)}

      #{nanoid_generate()}
      """
    end

    @impl AshPostgres.CustomExtension
    def uninstall(_version) do
      """
      execute("DROP FUNCTION IF EXISTS nanoid_generate()")
      execute("DROP FUNCTION IF EXISTS nanoid(int, text)")
      execute("DROP FUNCTION IF EXISTS nanoid_optimized(int, text, int, int)")
      """
    end

    @doc """
    The SQL call that generates a NanoID of `size` characters of `alphabet`.

        iex> Aska.Types.NanoId.PsqlExtension.call(4, "ab")
        "nanoid(4, 'ab')"
    """
    @spec call(pos_integer(), String.t()) :: String.t()
    def call(size \\ Aska.NanoId.default_size(), alphabet \\ Aska.NanoId.alphabet())
        when is_integer(size) and size > 0 do
      "nanoid(#{size}, '#{safe_alphabet!(alphabet)}')"
    end

    @doc """
    The arguments of the `nanoid_generate()` trigger function, as SQL: the
    column to fill, the number of retries after which finding a free ID is
    worth a warning, and the size and alphabet of the ID.
    """
    @spec trigger_arguments(atom() | String.t(), non_neg_integer(), pos_integer(), String.t()) ::
            String.t()
    def trigger_arguments(
          column,
          retries,
          size \\ Aska.NanoId.default_size(),
          alphabet \\ Aska.NanoId.alphabet()
        )
        when is_integer(retries) and retries >= 0 and is_integer(size) and size > 0 do
      "'#{column}', '#{retries}', '#{size}', '#{safe_alphabet!(alphabet)}'"
    end

    # # #
    # ! Private functions
    # # #

    defp safe_alphabet!(alphabet) do
      if String.contains?(alphabet, @unsafe_characters) do
        raise ArgumentError,
              "the NanoID alphabet cannot be written into a migration, as it contains one of " <>
                "#{Enum.join(@unsafe_characters, " ")}: #{inspect(alphabet)}"
      end

      alphabet
    end

    # Generates the ID from an alphabet, mask and step that are already
    # worked out. No checks are performed.
    defp nanoid_optimized() do
      """
      execute(\"\"\"
      CREATE OR REPLACE FUNCTION nanoid_optimized(
          size int,
          alphabet text,
          mask int,
          step int
      )
          RETURNS text
          LANGUAGE plpgsql
          VOLATILE
          PARALLEL SAFE
      AS
      $$
      DECLARE
          idBuilder      text := '';
          counter        int  := 0;
          bytes          bytea;
          alphabetIndex  int;
          alphabetArray  text[];
          alphabetLength int  := 64;
      BEGIN
          alphabetArray := regexp_split_to_array(alphabet, '');
          alphabetLength := array_length(alphabetArray, 1);

          LOOP
              bytes := gen_random_bytes(step);
              FOR counter IN 0..step - 1
                  LOOP
                      alphabetIndex := (get_byte(bytes, counter) & mask) + 1;
                      IF alphabetIndex <= alphabetLength THEN
                          idBuilder := idBuilder || alphabetArray[alphabetIndex];
                          IF length(idBuilder) = size THEN
                              RETURN idBuilder;
                          END IF;
                      END IF;
                  END LOOP;
          END LOOP;
      END
      $$;
      \"\"\")
      """
    end

    # The `BEFORE INSERT` trigger function behind `nanoid retries: n`. Its
    # arguments are those of `trigger_arguments/4`.
    #
    # It only fills in a column that is NULL: an ID the insert provides is
    # left alone, for the primary key to judge.
    defp nanoid_generate() do
      """
      execute(\"\"\"
      CREATE OR REPLACE FUNCTION nanoid_generate()
          RETURNS trigger
          LANGUAGE plpgsql
      AS
      $$
      DECLARE
          columnName text := TG_ARGV[0];
          warnAfter  int  := TG_ARGV[1]::int;
          candidate  text;
          taken      boolean;
          retries    int  := 0;
      BEGIN
          IF to_jsonb(NEW) ->> columnName IS NOT NULL THEN
              RETURN NEW;
          END IF;

          LOOP
              candidate := nanoid(TG_ARGV[2]::int, TG_ARGV[3]);

              EXECUTE format(
                  'SELECT EXISTS (SELECT 1 FROM %I.%I WHERE %I = $1)',
                  TG_TABLE_SCHEMA, TG_TABLE_NAME, columnName
              ) INTO taken USING candidate;

              EXIT WHEN NOT taken;

              retries := retries + 1;

              IF retries >= #{@max_attempts} THEN
                  RAISE EXCEPTION 'nanoid: no free ID for %.%.% after % attempts. Raise the size of the IDs.',
                      TG_TABLE_SCHEMA, TG_TABLE_NAME, columnName, retries;
              END IF;
          END LOOP;

          IF retries > warnAfter THEN
              RAISE WARNING 'nanoid: a free ID for %.%.% took % retries. The IDs are running out: raise their size.',
                  TG_TABLE_SCHEMA, TG_TABLE_NAME, columnName, retries
                  USING ERRCODE = '#{@retries_code}',
                        SCHEMA = TG_TABLE_SCHEMA,
                        TABLE = TG_TABLE_NAME,
                        COLUMN = columnName,
                        DETAIL = retries::text;
          END IF;

          RETURN jsonb_populate_record(NEW, jsonb_build_object(columnName, candidate));
      END
      $$;
      \"\"\")
      """
    end

    # Checks its arguments, works out the mask and step, and generates the ID.
    # The additional bytes factor only tunes how many random bytes are
    # fetched at a time, not what the ID looks like, so it is not an argument.
    defp nanoid(additional_bytes_factor) do
      """
      execute(\"\"\"
      CREATE OR REPLACE FUNCTION nanoid(
          size int,
          alphabet text
      )
          RETURNS text
          LANGUAGE plpgsql
          VOLATILE
          PARALLEL SAFE
      AS
      $$
      DECLARE
          additionalBytesFactor float := #{additional_bytes_factor};
          alphabetArray         text[];
          alphabetLength        int := 64;
          mask                  int := 63;
          step                  int := 34;
      BEGIN
          IF size IS NULL OR size < 1 THEN
              RAISE EXCEPTION 'The size must be defined and greater than 0!';
          END IF;

          IF alphabet IS NULL OR length(alphabet) = 0 OR length(alphabet) > 255 THEN
              RAISE EXCEPTION 'The alphabet can''t be undefined, zero or bigger than 255 symbols!';
          END IF;

          alphabetArray := regexp_split_to_array(alphabet, '');
          alphabetLength := array_length(alphabetArray, 1);
          mask := (2 << cast(floor(log(alphabetLength - 1) / log(2)) as int)) - 1;
          step := cast(ceil(additionalBytesFactor * mask * size / alphabetLength) AS int);

          IF step > 1024 THEN
              step := 1024;
          END IF;

          RETURN nanoid_optimized(size, alphabet, mask, step);
      END
      $$;
      \"\"\")
      """
    end
  end
end
