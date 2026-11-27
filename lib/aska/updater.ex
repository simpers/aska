defmodule Aska.Updater do
  @moduledoc """
  Knows which changes a project needs to keep up with Aska, and makes them.

  Aska counts its changes to projects in **update versions**: integers that
  start at 1. Each one names the patchers a project runs to get there, and
  every patcher is a Mix task that can also be run alone. A project that
  never had Aska is at 0.

  Three tasks run them:

    * `mix aska.install` runs every patcher, from 0 to `latest/0`;
    * `mix aska.update --from-version 1 --to-version 2` runs those after
      update version 1, up to and including 2;
    * `mix aska.upgrade 0.1.0 0.2.0` takes versions of the Aska package, for
      `mix igniter.upgrade`, and works out the update versions with
      `version_at/1`.

  Every patcher only changes what is missing, so running more of them than
  needed does no harm.

  ## Adding a change

  Write the patcher as `mix aska.patch.<name>`, add an update version that
  lists it to `@versions`, raise the version of Aska in `mix.exs`, and add
  that version to `@releases`.
  """

  # What a project runs to reach each update version, in order.
  @versions %{
    1 => [
      "aska.patch.nanoid_extension",
      "aska.patch.nanoid_dsl",
      "aska.patch.nanoid_telemetry",
    ],
  }

  # The update version each release of Aska is at. A release that is not
  # listed is at that of the newest listed release before it.
  @releases %{
    "0.2.0" => 1,
  }

  @latest @versions |> Map.keys() |> Enum.max()

  @typedoc "An update version. 0 is a project without Aska."
  @type version :: non_neg_integer()

  @doc "The newest update version."
  @spec latest() :: version()
  def latest(), do: @latest

  @doc """
  The patchers that take a project from update version `from` to `to`: those
  of every version after `from`, up to and including `to`.

      iex> Aska.Updater.patchers(0, 1)
      ["aska.patch.nanoid_extension", "aska.patch.nanoid_dsl", "aska.patch.nanoid_telemetry"]

      iex> Aska.Updater.patchers(1, 1)
      []
  """
  @spec patchers(version(), version()) :: [String.t()]
  def patchers(from \\ 0, to \\ @latest) do
    validate!(from, to)

    @versions
    |> Enum.filter(fn {version, _patchers} -> version > from and version <= to end)
    |> Enum.sort_by(fn {version, _patchers} -> version end)
    |> Enum.flat_map(fn {_version, patchers} -> patchers end)
    |> Enum.uniq()
  end

  @doc """
  The update version a release of Aska is at.

      iex> Aska.Updater.version_at("0.1.0")
      0

      iex> Aska.Updater.version_at("0.2.3")
      1
  """
  @spec version_at(String.t() | Version.t()) :: version()
  def version_at(release) do
    release = Version.parse!(to_string(release))

    @releases
    |> Enum.filter(fn {listed, _version} -> Version.compare(listed, release) != :gt end)
    |> Enum.map(fn {_listed, version} -> version end)
    |> Enum.max(fn -> 0 end)
  end

  if Code.ensure_loaded?(Igniter) do
    @doc "Runs the patchers of `patchers/2` on `igniter`."
    @spec run(Igniter.t(), version(), version()) :: Igniter.t()
    def run(igniter, from \\ 0, to \\ @latest) do
      from
      |> patchers(to)
      |> Enum.reduce(igniter, &Igniter.compose_task(&2, &1, []))
    end
  end

  # # #
  # ! Private functions
  # # #

  defp validate!(from, to)
       when is_integer(from) and is_integer(to) and from >= 0 and to >= from and to <= @latest,
       do: :ok

  defp validate!(from, to) do
    raise ArgumentError,
          "update versions go from 0 to #{@latest}, and `from` cannot be after `to`. " <>
            "Got from: #{inspect(from)}, to: #{inspect(to)}"
  end
end
