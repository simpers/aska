# What Aska adds to a project managed by `simpers_harness`.
#
# Keys name the variables of the project's `.formatter.exs`; `config` entries
# set keys in the project's config files, only when every dependency listed in
# `requires` is present.
#
# What needs a change to the project's code, such as the Postgres extension
# for `nanoid()`, is installed by `mix aska.install` instead.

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

[
  formatter: formatter,
  config: config,
]
