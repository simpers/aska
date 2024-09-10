import Config

config :ash,
  known_types: [
    Aska.Types.NanoId,
  ],
  custom_types: [
    nanoid: Aska.Types.NanoId,
  ]
