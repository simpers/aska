import Config

config :aska,
  ash_domains: [AskaTest.Domain],
  ecto_repos: [AskaTest.Repo]

config :ash,
  known_types: [
    Aska.Types.NanoId,
  ],
  custom_types: [
    nanoid: Aska.Types.NanoId,
  ]
