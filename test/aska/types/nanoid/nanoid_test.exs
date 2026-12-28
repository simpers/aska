defmodule Aska.Types.NanoIdTest do
  @moduledoc false

  use Aska.DataCase, async: true

  import AskaTest.Generator

  alias Aska.Types.NanoId
  alias AskaTest.Domain

  describe "acts_as/1" do
    test "stands in for a string" do
      assert Ash.Type.acts_as(NanoId, []) == :string
    end
  end

  describe "cast_input/2, cast_stored/2 and dump_to_native/2" do
    test "take a nanoid and nil" do
      id = Aska.NanoId.generate()

      for cast <- [&NanoId.cast_input/2, &NanoId.cast_stored/2, &NanoId.dump_to_native/2] do
        assert {:ok, ^id} = cast.(id, [])
        assert {:ok, nil} = cast.(nil, [])
      end
    end

    test "refuse what is not a binary, and do not raise" do
      for cast <- [&NanoId.cast_input/2, &NanoId.cast_stored/2, &NanoId.dump_to_native/2],
          value <- [1, 1.5, true, :atom, ["abc"], %{"id" => "abc"}] do
        assert :error = cast.(value, [])
      end
    end
  end

  describe "cast_from_untrusted_embedded/2" do
    test "takes a nanoid" do
      id = Aska.NanoId.generate()

      assert {:ok, ^id} = NanoId.cast_from_untrusted_embedded(id, [])
      assert {:ok, ^id} = Ash.Type.cast_from_untrusted_embedded(NanoId, id, [])
    end

    test "takes what dump_to_embedded/2 gives" do
      id = Aska.NanoId.generate()

      assert {:ok, embedded} = Ash.Type.dump_to_embedded(NanoId, id, [])
      assert {:ok, ^id} = NanoId.cast_from_untrusted_embedded(embedded, [])
    end

    test "takes nil" do
      assert {:ok, nil} = NanoId.cast_from_untrusted_embedded(nil, [])
      assert {:ok, nil} = Ash.Type.cast_from_untrusted_embedded(NanoId, nil, [])
    end

    test "refuses a character outside the alphabet" do
      refute String.contains?(Aska.NanoId.alphabet(), "!")

      assert {:error, :bad_alphabet} = NanoId.cast_from_untrusted_embedded("abc!", [])
      assert {:error, :bad_alphabet} = NanoId.cast_from_untrusted_embedded(<<255>>, [])
    end

    test "refuses what is not a binary, and does not raise" do
      for value <- [1, 1.5, true, false, ["abc"], [], %{"id" => "abc"}, %{}] do
        assert :error = NanoId.cast_from_untrusted_embedded(value, [])
        assert :error = Ash.Type.cast_from_untrusted_embedded(NanoId, value, [])
      end
    end
  end

  describe "keyset pagination, with no keyset_signing_secret" do
    setup do
      assert Application.get_env(:ash, :keyset_signing_secret) == nil

      %{ids: resource() |> generate_many(5) |> Enum.map(& &1.id)}
    end

    test "pages through a resource whose primary key is a nanoid", %{ids: ids} do
      assert %Ash.Page.Keyset{results: first, more?: true} =
               Domain.list_keyset_paginated_resources!(page: [limit: 2])

      assert %Ash.Page.Keyset{results: second, more?: true} =
               Domain.list_keyset_paginated_resources!(
                 page: [limit: 2, after: List.last(first).__metadata__.keyset]
               )

      assert %Ash.Page.Keyset{results: third, more?: false} =
               Domain.list_keyset_paginated_resources!(
                 page: [limit: 2, after: List.last(second).__metadata__.keyset]
               )

      assert Enum.map([first, second, third], &length/1) == [2, 2, 1]
      assert Enum.sort(Enum.map(first ++ second ++ third, & &1.id)) == Enum.sort(ids)
    end
  end
end
