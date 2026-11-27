defmodule Aska.Types.NanoId.PsqlExtensionTest do
  @moduledoc false

  use Aska.DataCase, async: true

  alias Aska.NanoId
  alias Aska.Types.NanoId.PsqlExtension

  defp nanoid(sql, params \\ []) do
    %{rows: [[id]]} = Repo.query!(sql, params)
    id
  end

  defp characters(string), do: string |> String.graphemes() |> MapSet.new()

  describe "extension/0" do
    test "names the extension and its version" do
      assert {"aska_nanoid", 2, install, uninstall} = PsqlExtension.extension()
      assert install.(0) =~ "CREATE OR REPLACE FUNCTION nanoid("
      assert install.(0) =~ "CREATE OR REPLACE FUNCTION nanoid_generate()"
      assert uninstall.(2) =~ "DROP FUNCTION IF EXISTS nanoid(int, text, float)"
    end

    test "upgrades version 1 with the trigger function only" do
      {_name, _version, install, _uninstall} = PsqlExtension.extension()

      assert install.(1) =~ "CREATE OR REPLACE FUNCTION nanoid_generate()"
      refute install.(1) =~ "CREATE OR REPLACE FUNCTION nanoid("
    end
  end

  describe "nanoid() in Postgres" do
    test "generates with the size and alphabet Aska.NanoId uses" do
      for _ <- 1..50 do
        id = nanoid("SELECT nanoid()")

        assert String.length(id) == NanoId.default_size()
        assert MapSet.subset?(characters(id), characters(NanoId.alphabet()))
        assert {:ok, ^id} = Ash.Type.cast_input(Aska.Types.NanoId, id, [])
      end
    end

    test "takes a size and an alphabet" do
      id = nanoid("SELECT nanoid($1, $2)", [30, "ab"])

      assert String.length(id) == 30
      assert MapSet.subset?(characters(id), characters("ab"))
    end

    test "rejects a size under 1" do
      assert_raise Postgrex.Error, ~r/size must be defined and greater than 0/, fn ->
        Repo.query!("SELECT nanoid(0)")
      end
    end
  end
end
