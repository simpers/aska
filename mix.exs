defmodule Aska.MixProject do
  use Mix.Project

  @description "Macros and extensions for Ash resources: NanoID primary keys, timestamps, soft delete, search, and the common get and list actions."

  def project do
    [
      app: :aska,
      version: "0.2.0",
      elixir: "~> 1.18",
      description: @description,
      package: package(),
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: aliases(),
    ]
  end

  # Published only to the private HexVault repository, never to hex.pm.
  #
  # Of `priv`, a project needs the generator's templates and `harness.exs`.
  # The rest is the migrations and snapshots of Aska's own tests.
  defp package() do
    [
      licenses: ["Proprietary"],
      links: %{"GitHub" => "https://github.com/simpers/aska"},
      files: ~w(lib priv/tasks priv/harness.exs .formatter.exs mix.exs README.md),
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    [
      mod: {Aska.Application, []},
      extra_applications: [:logger],
    ]
  end

  def cli() do
    [
      preferred_envs: ["test.format": :test],
    ]
  end

  # Specifies which paths to compile per environment.
  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      # Ash
      {:ash, "~> 3.0"},
      {:telemetry, "~> 1.0"},

      # data
      {:ecto_sql, "~> 3.13", optional: true},
      {:nanoid, "~> 2.1", optional: true},

      # Optional in every environment, not only dev and test: a project's own
      # `ash_postgres` then compiles before Aska, which defines its Postgres
      # modules only when AshPostgres is loaded.
      {:ash_postgres, "~> 2.6", optional: true},

      # Optional in every environment for the same reason: Hex leaves a
      # dependency with `only: [:dev, :test]` out of the package, and Aska
      # defines its tasks only when Igniter is loaded. Igniter needs Sourceror
      # wherever it is itself, and the patchers call it.
      {:igniter, "~> 0.6", optional: true, runtime: false},
      {:sourceror, "~> 1.9", optional: true, runtime: false},

      # tools & test
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:ex_doc, "~> 0.31", only: [:dev], runtime: false},
      {:faker, "~> 0.19", only: [:test]},
      {:freedom_formatter, "~> 2.1", only: [:dev, :test], runtime: false},
      {:git_ops, "~> 2.6", only: [:dev], runtime: false, optional: true},
    ]
  end

  defp aliases() do
    [
      "ecto.setup": ["ecto.create --quiet", "ecto.migrate --quiet"],
      format: ["format lib/*"],
      "test.db": ["ecto.drop --quiet", "ecto.setup"],
      test: ["test.db", "test"],
      "test.format": ["format test/*"],
    ]
  end
end
