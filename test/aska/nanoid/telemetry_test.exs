defmodule Aska.NanoId.TelemetryTest do
  @moduledoc false

  # Not async: it attaches and detaches the handlers every test shares, and
  # captures the log.
  use Aska.DataCase, async: false

  import ExUnit.CaptureLog

  alias Aska.NanoId.Telemetry

  # Four possible IDs with three of them taken, and a warning from the first
  # retry on. One insert in four finds the free ID at once, so forty of them
  # are sure to retry.
  defp collide(table) do
    Repo.query!("CREATE TEMP TABLE #{table} (id text PRIMARY KEY, n int) ON COMMIT DROP")

    Repo.query!("""
    CREATE TRIGGER #{table}_id_nanoid BEFORE INSERT ON #{table}
    FOR EACH ROW EXECUTE FUNCTION nanoid_generate('id', '0', '2', 'ab')
    """)

    Repo.query!("INSERT INTO #{table} (id) VALUES ('aa'), ('ab'), ('ba')")

    for _ <- 1..40 do
      Repo.query!("INSERT INTO #{table} (n) VALUES (1)")
      Repo.query!("DELETE FROM #{table} WHERE id = 'bb'")
    end
  end

  defp forward_events(_context) do
    test = self()
    id = {__MODULE__, test}

    :telemetry.attach(
      id,
      Telemetry.event(),
      fn _event, measurements, metadata, _config ->
        send(test, {:retries, measurements, metadata})
      end,
      nil
    )

    on_exit(fn ->
      :telemetry.detach(id)
      Telemetry.detach(Repo)
      Telemetry.detach_logger()
    end)
  end

  setup :forward_events

  describe "attach/1" do
    test "emits an event for a trigger's warning" do
      :ok = Telemetry.attach(Repo)

      collide("telemetry_attached")

      assert_receive {:retries, %{retries: retries},
                      %{repo: Repo, table: "telemetry_attached", column: "id", schema: schema}}

      assert retries > 0
      assert schema =~ "pg_temp"
    end

    test "can be called twice" do
      assert :ok = Telemetry.attach(Repo)
      assert :ok = Telemetry.attach(Repo)
    end

    test "emits nothing once detached" do
      :ok = Telemetry.attach(Repo)
      :ok = Telemetry.detach(Repo)

      collide("telemetry_detached")

      refute_receive {:retries, _measurements, %{table: "telemetry_detached"}}
    end
  end

  describe "as a child of a supervisor" do
    test "attaches to its repos and logs, without starting a process" do
      assert :ignore = Telemetry.start_link(repos: [Repo])

      log = capture_log(fn -> collide("telemetry_logged") end)

      assert log =~ ~r/a free ID for pg_temp\w*\.telemetry_logged\.id took \d+ retries/
      assert log =~ "AskaTest.Repo"
    end

    test "does not log with log: false, and still emits" do
      assert :ignore = Telemetry.start_link(repos: [Repo], log: false)

      assert capture_log(fn -> collide("telemetry_quiet") end) == ""
      assert_receive {:retries, _measurements, %{table: "telemetry_quiet"}}
    end
  end

  describe "detach_logger/0" do
    test "stops the logging" do
      assert :ignore = Telemetry.start_link(repos: [Repo])
      :ok = Telemetry.detach_logger()

      assert capture_log(fn -> collide("telemetry_silenced") end) == ""
      assert_receive {:retries, _measurements, %{table: "telemetry_silenced"}}
    end
  end
end
