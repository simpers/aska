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

    The function is `nanoid(size, alphabet, additionalBytesFactor)`, where
    every argument is optional. The defaults of `size` and `alphabet` are the
    ones `Aska.NanoId` generates with (see `Aska.NanoId.default_size/0` and
    `Aska.NanoId.alphabet/0`), so a NanoID looks the same wherever it was
    made. They are written into the migration when it is generated, so a
    later change to `:default_size` or `:default_alphabet` in the config does
    not reach the database by itself: write a migration that creates the
    function again, or pass the arguments in the call.

    The function needs `gen_random_bytes()`, so the migration also installs
    the `pgcrypto` extension.

    The SQL is that of [nanoid-postgres](https://github.com/viascom/nanoid-postgres).
    """

    use AshPostgres.CustomExtension, name: "aska_nanoid", latest_version: 1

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
      size = Aska.NanoId.default_size()
      alphabet = safe_alphabet!(Aska.NanoId.alphabet())

      """
      execute("CREATE EXTENSION IF NOT EXISTS pgcrypto")

      #{nanoid_optimized()}

      #{nanoid(size, alphabet, @additional_bytes_factor)}
      """
    end

    @impl AshPostgres.CustomExtension
    def uninstall(_version) do
      """
      execute("DROP FUNCTION IF EXISTS nanoid(int, text, float)")
      execute("DROP FUNCTION IF EXISTS nanoid_optimized(int, text, int, int)")
      """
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

    # Checks its arguments, works out the mask and step, and generates the ID.
    defp nanoid(size, alphabet, additional_bytes_factor) do
      """
      execute(\"\"\"
      CREATE OR REPLACE FUNCTION nanoid(
          size int DEFAULT #{size},
          alphabet text DEFAULT '#{alphabet}',
          additionalBytesFactor float DEFAULT #{additional_bytes_factor}
      )
          RETURNS text
          LANGUAGE plpgsql
          VOLATILE
          PARALLEL SAFE
      AS
      $$
      DECLARE
          alphabetArray  text[];
          alphabetLength int := 64;
          mask           int := 63;
          step           int := 34;
      BEGIN
          IF size IS NULL OR size < 1 THEN
              RAISE EXCEPTION 'The size must be defined and greater than 0!';
          END IF;

          IF alphabet IS NULL OR length(alphabet) = 0 OR length(alphabet) > 255 THEN
              RAISE EXCEPTION 'The alphabet can''t be undefined, zero or bigger than 255 symbols!';
          END IF;

          IF additionalBytesFactor IS NULL OR additionalBytesFactor < 1 THEN
              RAISE EXCEPTION 'The additional bytes factor can''t be less than 1!';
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
