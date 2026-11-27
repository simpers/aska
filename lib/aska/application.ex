defmodule Aska.Application do
  @moduledoc false

  use Application

  # Aska's own tests need a repo. A project that depends on Aska compiles it
  # in `:prod`, and gets no children.
  @children if Mix.env() == :test, do: [AskaTest.Repo], else: []

  @impl true
  def start(_type, _args) do
    :ok = Aska.NanoId.Telemetry.setup()

    Supervisor.start_link(@children, strategy: :one_for_one, name: Aska.Supervisor)
  end
end
