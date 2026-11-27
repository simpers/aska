# What Aska adds to a project managed by `simpers_harness`.
#
# Keys name the variables of the project's `.formatter.exs`; `config` entries
# set keys in the project's config files, and `postgres_extensions` entries are
# added to the `installed_extensions/0` of the project's AshPostgres repos,
# both only when every dependency listed in `requires` is present.

formatter_import_deps = [:aska]

formatter = [
  import_deps: formatter_import_deps,
]

# `Aska.Types.NanoId` only exists when `nanoid` is a dependency.
nanoid_type = [
  file: "config.exs",
  app: :ash,
  path: [:custom_types, :nanoid],
  value: Aska.Types.NanoId,
  requires: [:nanoid],
]

nanoid_known_type = [
  file: "config.exs",
  app: :ash,
  path: [:known_types],
  value: [Aska.Types.NanoId],
  requires: [:nanoid],
]

config = [
  nanoid_type,
  nanoid_known_type,
]

# Installs the `nanoid()` function in Postgres, through the migration that
# `mix ash_postgres.generate_migrations` writes once the extension is listed.
# The module only exists when both `nanoid` and `ash_postgres` are dependencies.
nanoid_postgres_extension = [
  extension: Aska.Types.NanoId.PsqlExtension,
  requires: [:nanoid, :ash_postgres],
]

postgres_extensions = [
  nanoid_postgres_extension,
]

[
  formatter: formatter,
  config: config,
  postgres_extensions: postgres_extensions,
]
