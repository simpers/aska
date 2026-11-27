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
and listed in its `known_types`. With `ash_postgres` as well, it declares
`Aska.Types.NanoId.PsqlExtension` for the repos' `installed_extensions/0`,
which installs the `nanoid()` function in Postgres.

