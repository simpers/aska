defmodule Aska.Types.NanoId.PsqlExtensionTest do
  @moduledoc false

  use Aska.DataCase, async: true

  alias Aska.NanoId
  alias Aska.Types.NanoId.PsqlExtension

  doctest PsqlExtension

  defp nanoid(sql, params \\ []) do
    %{rows: [[id]]} = Repo.query!(sql, params)
    id
  end

  defp characters(string), do: string |> String.graphemes() |> MapSet.new()

  describe "extension/0" do
    test "names the extension and its version" do
      assert {"aska_nanoid", 1, install, uninstall} = PsqlExtension.extension()
      assert install.(0) =~ "CREATE OR REPLACE FUNCTION nanoid("
      assert install.(0) =~ "CREATE OR REPLACE FUNCTION nanoid_generate()"
      assert uninstall.(1) =~ "DROP FUNCTION IF EXISTS nanoid(int, text)"
    end

    test "gives nanoid() no defaults" do
      {_name, _version, install, _uninstall} = PsqlExtension.extension()

      refute install.(0) =~ "DEFAULT"
    end
  end

  describe "call/2" do
    test "passes the size and alphabet Aska.NanoId uses" do
      assert PsqlExtension.call() == "nanoid(#{NanoId.default_size()}, '#{NanoId.alphabet()}')"
    end

    test "generates what Aska.Types.NanoId accepts" do
      for _ <- 1..50 do
        id = nanoid("SELECT #{PsqlExtension.call()}")

        assert String.length(id) == NanoId.default_size()
        assert MapSet.subset?(characters(id), characters(NanoId.alphabet()))
        assert {:ok, ^id} = Ash.Type.cast_input(Aska.Types.NanoId, id, [])
      end
    end

    test "refuses an alphabet that would end the SQL literal" do
      assert_raise ArgumentError, ~r/cannot be written into a migration/, fn ->
        PsqlExtension.call(4, "a'b")
      end
    end
  end

  describe "nanoid() in Postgres" do
    test "takes a size and an alphabet" do
      id = nanoid("SELECT nanoid($1, $2)", [30, "ab"])

      assert String.length(id) == 30
      assert MapSet.subset?(characters(id), characters("ab"))
    end

    test "has no defaults to fall back on" do
      assert_raise Postgrex.Error, ~r/function nanoid\(\) does not exist/, fn ->
        Repo.query!("SELECT nanoid()")
      end
    end

    test "rejects a size under 1" do
      assert_raise Postgrex.Error, ~r/size must be defined and greater than 0/, fn ->
        Repo.query!("SELECT nanoid(0, 'ab')")
      end
    end
  end
end
