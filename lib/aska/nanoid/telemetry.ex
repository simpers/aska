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

  Add it to the application's supervision tree, with the repos to listen to:

  ```elixir
  children = [
    MyApp.Repo,
    {Aska.NanoId.Telemetry, repos: [MyApp.Repo]},
  ]
  ```

  `mix aska.patch.nanoid_telemetry` adds that line. It starts no process: it
  attaches the handlers and is done.

  ## The event

  `[:aska, :nanoid, :retries]`

    * measurements: `%{retries: non_neg_integer}`
    * metadata: `%{repo: module, schema: binary, table: binary, column: binary}`

  ## Logging

  Unless started with `log: false`, a handler logs each event as a warning.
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

  @doc false
  @spec child_spec(keyword()) :: Supervisor.child_spec()
  def child_spec(opts) do
    %{id: __MODULE__, start: {__MODULE__, :start_link, [opts]}, restart: :temporary}
  end

  @doc false
  @spec start_link(keyword()) :: :ignore
  def start_link(opts) do
    opts |> Keyword.get(:repos, []) |> Enum.each(&attach/1)

    if Keyword.get(opts, :log, true), do: attach_logger()

    :ignore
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

  @doc false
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
