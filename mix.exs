defmodule Aska.MixProject do
  use Mix.Project

  def project do
    [
      app: :aska,
      version: "0.1.0",
      elixir: "~> 1.16",
      elixirc_paths: elixirc_paths(Mix.env()),
      start_permanent: Mix.env() == :prod,
      deps: deps(),
      aliases: aliases(),
      preferred_cli_env: preferred_cli_env(),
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

  # Specifies which paths to compile per environment.
  defp elixirc_paths(:test), do: ["lib", "test/support"]
  defp elixirc_paths(_), do: ["lib"]

  # Run "mix help deps" to learn about dependencies.
  defp deps do
    [
      # Ash
      {:ash, "~> 3.0"},

      # data
      {:nanoid, "~> 2.1"},

      # tools & test
      {:ash_postgres, "~> 2.4", only: [:test]},
      {:credo, "~> 1.7", only: [:dev, :test], runtime: false},
      {:ex_doc, "~> 0.31", only: [:dev], runtime: false},
      {:faker, "~> 0.18.0", only: [:test]},
      {:git_ops, "~> 2.6", only: [:dev], runtime: false, optional: true},
      {:freedom_formatter, "~> 2.1", only: [:dev, :test], runtime: false},
      {:smokestack, "~> 0.9.1", only: [:dev, :test]},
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

  defp preferred_cli_env() do
    [
      "test.format": :test,
    ]
  end
end
