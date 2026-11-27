defmodule Aska.MixProject do
  use Mix.Project

  def project do
    [
      app: :aska,
      version: "0.1.0",
      elixir: "~> 1.18",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: aliases(),
    ]
  end

  # Run "mix help compile.app" to learn about applications.
  def application do
    case Mix.env() do
      :test -> [mod: {AskaTest.Application, []}]
      _ -> []
    end
    |> Keyword.merge(extra_applications: [:logger])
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

      # tools & test
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:ex_doc, "~> 0.31", only: [:dev], runtime: false},
      {:faker, "~> 0.19", only: [:test]},
      {:freedom_formatter, "~> 2.1", only: [:dev, :test], runtime: false},
      {:git_ops, "~> 2.6", only: [:dev], runtime: false, optional: true},
      {:igniter, "~> 0.6", only: [:dev, :test], runtime: false, optional: true},
      {:sourceror, "~> 1.9", only: [:dev, :test]},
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
