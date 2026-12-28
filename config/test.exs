import Config

config :logger, level: :warning

config :aska,
  ash_domains: [AskaTest.Domain],
  ecto_repos: [AskaTest.Repo]

config :ash,
  custom_types: [
    nanoid: Aska.Types.NanoId,
    timestamptz: AshPostgres.Timestamptz,
    timestamptz_usec: AshPostgres.TimestamptzUsec,
  ],
  known_types: [
    Aska.Types.NanoId,
  ],
  default_belongs_to_type: :string,
  # Required since Ash 3.43: a resource does not compile without it.
  default_string_length_count: :codepoints

partition = System.get_env("MIX_TEST_PARTITION", nil)

database_name =
  [
    "aska_test",
    partition,
  ]
  |> Enum.reject(&is_nil/1)
  |> Enum.join("_")

config :aska, AskaTest.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: database_name,
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: 10

config :aska,
  default_compile_time_limit: 10

# The tests attach the handlers themselves.
config :aska, :nanoid_telemetry, false
