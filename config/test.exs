import Config

config :aska,
  ash_domains: [AskaTest.Domain],
  ecto_repos: [AskaTest.Repo]

config :ash,
  custom_types: [
    nanoid: Aska.Types.NanoId,
  ],
  known_types: [
    Aska.Types.NanoId,
  ],
  default_belongs_to_type: :string

partition = System.get_env("MIX_TEST_PARTITION", nil)

database_name =
  [
    "aska_test",
    partition,
  ]
  |> Enum.reject(&is_nil/1)
  |> Enum.join("_")

unless is_nil(partition) do
  IO.puts("Mix test partition: #{partition}")
  IO.puts("Database name: #{database_name}")
end

config :aska, AskaTest.Repo,
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  database: database_name,
  pool: Ecto.Adapters.SQL.Sandbox,
  pool_size: 10
