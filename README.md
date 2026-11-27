# Aska

**TODO: Add description**

## Installation

If [available in Hex](https://hex.pm/docs/publish), the package can be installed
by adding `aska` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:aska, "~> 0.2.0"}
  ]
end
```

Documentation can be generated with [ExDoc](https://github.com/elixir-lang/ex_doc)
and published on [HexDocs](https://hexdocs.pm). Once published, the docs can
be found at <https://hexdocs.pm/aska>.

## Harness

`priv/harness.exs` declares what Aska adds to projects managed by
`simpers_harness`: `:aska` in the formatter's `import_deps`, and, when `nanoid`
is a dependency, `Aska.Types.NanoId` registered as Ash's `:nanoid` custom type
and listed in its `known_types`.

## NanoIDs

`Aska.NanoId.Extension` adds `nanoid` to a resource's `attributes`: a private,
non-nil primary key called `id`, unless told otherwise.

```elixir
use Ash.Resource,
  data_layer: AshPostgres.DataLayer,
  extensions: [Aska.NanoId.Extension]

attributes do
  nanoid()
end
```

A resource that uses `AshPostgres.DataLayer` has Postgres generate the ID, so
bulk inserts and rows inserted outside of Ash get one too. Any other resource
generates it in Elixir. `generated_by: :elixir` or `generated_by: :data_layer`
overrides that.

- `nanoid retries: 4` checks in Postgres that the ID is free and generates
  again when it is taken. A free ID that took more than 4 retries is reported
  as the telemetry event `[:aska, :nanoid, :retries]` and logged; see
  `Aska.NanoId.Telemetry`. Without `retries`, a taken ID fails the insert.
- `nanoid size: 16` sets the length for that attribute. `:default_size` and
  `:default_alphabet` in the config of `:aska` set it for all of them.

The size and the alphabet are passed to Postgres by each column, so after
changing one, `mix ash_postgres.generate_migrations` writes the change. IDs
that already exist stay as they are: shorter and longer IDs live in the same
column.

`use Aska.NanoId` with the same `nanoid` is the older way, and always generates
in Elixir.

## Installer

`mix aska.install` makes the changes to a project's code that Aska needs, and
`mix igniter.install aska` runs it after adding the dependency. It changes
nothing itself: it runs Aska's patchers, each a task that can also be run
alone.

- `mix aska.patch.nanoid_extension`: with `nanoid` as a dependency, adds
  `Aska.Types.NanoId.PsqlExtension` to the `installed_extensions/0` of every
  AshPostgres repo; the migration that `mix ash_postgres.generate_migrations`
  then writes creates the `nanoid()` functions in Postgres.
- `mix aska.patch.nanoid_dsl`: replaces `use Aska.NanoId` in a resource with
  `Aska.NanoId.Extension` among its extensions.
- `mix aska.patch.nanoid_telemetry`: adds `{Aska.NanoId.Telemetry, repos:
  [...]}` to the application's children.

Every patcher only adds what is missing, so all of them are safe to run again.

### Updating a project that already has Aska

Aska counts its changes to projects in update versions, integers that each
list the patchers to run; `Aska.Updater` holds the list.

- `mix aska.update --from-version 0 --to-version 1` runs the patchers after
  the first version, up to and including the second. Without options it runs
  all of them.
- `mix aska.upgrade 0.1.0 0.2.0` does the same from versions of the package.
  `mix igniter.upgrade aska` runs it.

