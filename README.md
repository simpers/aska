# Aska

**TODO: Add description**

## Installation

If [available in Hex](https://hex.pm/docs/publish), the package can be installed
by adding `aska` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:aska, "~> 0.1.0"}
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

## Installer

`mix aska.install` makes the changes to a project's code that Aska needs, and
`mix igniter.install aska` runs it after adding the dependency. It changes
nothing itself: it runs Aska's patchers, each a task that can also be run
alone, for example on a project that already has Aska.

- `mix aska.patch.nanoid_extension`: with `nanoid` as a dependency, adds
  `Aska.Types.NanoId.PsqlExtension` to the `installed_extensions/0` of every
  AshPostgres repo; the migration that `mix ash_postgres.generate_migrations`
  then writes creates the `nanoid()` functions in Postgres.

Every patcher only adds what is missing, so all of them are safe to run again.

