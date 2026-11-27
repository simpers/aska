defmodule Aska.NanoId.Telemetry do
  @moduledoc """
  Reports, through `:telemetry`, when Postgres had to retry to find a free
  NanoID.

  The trigger of `nanoid retries: n` raises a Postgres warning when a free ID
  took more than `n` retries. Nothing in an application sees that warning by
  itself: Postgrex hands it over in the result of the query, and it goes no
  further. This module listens to a repo's queries, picks the warning out of
  the result and emits it as an event.

  ## Setting up

  There is nothing to set up. When Aska starts it listens to every repo that
  the loaded applications list under `:ecto_repos` and that has
  `Aska.Types.NanoId.PsqlExtension` among its `installed_extensions/0`.
  Handlers belong to the node and not to a supervision tree, so it does not
  matter how, or how many times, an application starts its repos.

  The config of `:aska` changes that:

  ```elixir
  # Name the repos instead of having them found, and do not log.
  config :aska, :nanoid_telemetry, repos: [MyApp.Repo], log: false

  # Or attach nothing at all.
  config :aska, :nanoid_telemetry, false
  ```

  A repo started with a `:telemetry_prefix` of its own is not found this way,
  since the prefix is then not in the repo's config; attach a handler to its
  events yourself, with `handle_query/4`.

  ## The event

  `[:aska, :nanoid, :retries]`

    * measurements: `%{retries: non_neg_integer}`
    * metadata: `%{repo: module, schema: binary, table: binary, column: binary}`

  ## Logging

  Unless configured with `log: false`, a handler logs each event as a warning.
  `detach_logger/0` turns that off while the application runs, and
  `attach_logger/0` turns it back on. The event is emitted either way, for
  handlers of your own.
  """

  require Logger

  @event [:aska, :nanoid, :retries]
  @logger_id {__MODULE__, :logger}

  # The SQLSTATE the trigger gives its warning: a code of its own in the
  # warning class, to pick it out of a query's result by.
  @retries_code "01NID"

  @doc false
  @spec retries_code() :: String.t()
  def retries_code(), do: @retries_code

  @doc "The name of the event."
  @spec event() :: [atom()]
  def event(), do: @event

  @doc """
  Attaches the handlers. Aska calls it when it starts, with the
  `:nanoid_telemetry` config of `:aska`.

    * `:repos` - the repos to listen to. Defaults to `repos/0`.
    * `:log` - whether to log the events. Defaults to `true`.

  `false` instead of options attaches nothing.
  """
  @spec setup(keyword() | false) :: :ok
  def setup(opts \\ Application.get_env(:aska, :nanoid_telemetry, []))

  def setup(false), do: :ok

  def setup(opts) when is_list(opts) do
    opts |> Keyword.get_lazy(:repos, &repos/0) |> Enum.each(&attach/1)

    if Keyword.get(opts, :log, true), do: attach_logger()

    :ok
  end

  @doc """
  The repos that have the NanoID functions: those the loaded applications list
  under `:ecto_repos`, with `Aska.Types.NanoId.PsqlExtension` among their
  `installed_extensions/0`.
  """
  @spec repos() :: [module()]
  def repos() do
    for {app, _description, _version} <- Application.loaded_applications(),
        repo <- Application.get_env(app, :ecto_repos, []),
        nanoid_installed?(repo),
        uniq: true,
        do: repo
  end

  @doc "Listens to the queries of `repo`. Attaching twice is the same as once."
  @spec attach(module()) :: :ok
  def attach(repo) do
    prefix = Keyword.fetch!(repo.config(), :telemetry_prefix)

    ignore_existing(
      :telemetry.attach({__MODULE__, repo}, prefix ++ [:query], &__MODULE__.handle_query/4, repo)
    )
  end

  @doc "Stops listening to the queries of `repo`."
  @spec detach(module()) :: :ok
  def detach(repo) do
    _ = :telemetry.detach({__MODULE__, repo})

    :ok
  end

  @doc "Logs every event as a warning."
  @spec attach_logger() :: :ok
  def attach_logger() do
    ignore_existing(:telemetry.attach(@logger_id, @event, &__MODULE__.log/4, nil))
  end

  @doc "Stops logging the events."
  @spec detach_logger() :: :ok
  def detach_logger() do
    _ = :telemetry.detach(@logger_id)

    :ok
  end

  @doc """
  The handler of a repo's `[..., :query]` event. Its config is the repo that
  ends up in the metadata of the event it emits.
  """
  def handle_query(_event, _measurements, %{result: {:ok, %{messages: [_ | _] = messages}}}, repo) do
    for %{code: @retries_code} = message <- messages do
      :telemetry.execute(@event, %{retries: retries(message)}, %{
        repo: repo,
        schema: message[:schema],
        table: message[:table],
        column: message[:column],
      })
    end

    :ok
  end

  def handle_query(_event, _measurements, _metadata, _repo), do: :ok

  @doc false
  def log(_event, %{retries: retries}, metadata, _config) do
    Logger.warning(
      "Aska.NanoId: a free ID for #{metadata.schema}.#{metadata.table}.#{metadata.column} " <>
        "took #{retries} retries (#{inspect(metadata.repo)}). " <>
        "The IDs are running out: raise their size."
    )
  end

  # # #
  # ! Private functions
  # # #

  defp nanoid_installed?(repo) do
    Code.ensure_loaded?(repo) and function_exported?(repo, :installed_extensions, 0) and
      Aska.Types.NanoId.PsqlExtension in repo.installed_extensions()
  end

  defp ignore_existing(:ok), do: :ok
  defp ignore_existing({:error, :already_exists}), do: :ok

  defp retries(%{detail: detail}) when is_binary(detail) do
    case Integer.parse(detail) do
      {retries, ""} -> retries
      _other -> 0
    end
  end

  defp retries(_message), do: 0
end
