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

      assert {:error, [message: _]} = NanoId.cast_from_untrusted_embedded("abc!", [])
      assert {:error, [message: _]} = NanoId.cast_from_untrusted_embedded(<<255>>, [])
    end

    test "refuses what is not a binary, and does not raise" do
      for value <- [1, 1.5, true, false, ["abc"], [], %{"id" => "abc"}, %{}] do
        assert :error = NanoId.cast_from_untrusted_embedded(value, [])
        assert :error = Ash.Type.cast_from_untrusted_embedded(NanoId, value, [])
      end
    end
  end

  describe "a text with a character outside the alphabet" do
    setup do
      refute String.contains?(Aska.NanoId.alphabet(), "!")

      %{id: Aska.NanoId.generate(), bad: "abc!"}
    end

    # A keyword list is the one shape that every caller in Ash takes: see
    # `common_caster/2`.
    test "is refused by every cast with a keyword list that has a message", %{bad: bad} do
      for cast <- [
            &NanoId.cast_input/2,
            &NanoId.cast_stored/2,
            &NanoId.dump_to_native/2,
            &NanoId.cast_from_untrusted_embedded/2,
          ] do
        assert {:error, [message: message]} = cast.(bad, [])
        assert is_binary(message)
      end
    end

    test "in a list is refused by every cast, which says where it is and does not raise",
         %{id: id, bad: bad} do
      for cast <- [&Ash.Type.cast_input/3, &Ash.Type.cast_stored/3, &Ash.Type.dump_to_native/3] do
        assert {:error, [error]} = cast.({:array, NanoId}, [id, bad], items: [])
        assert error[:index] == 1
        assert is_binary(error[:message])
      end
    end

    test "is refused as the argument of a create", %{bad: bad} do
      assert {:error, %Ash.Error.Invalid{errors: [error]}} =
               Domain.create_nanoid_cast_resource(%{one: bad})

      assert %Ash.Error.Changes.InvalidArgument{field: :one, value: ^bad, path: []} = error
    end

    test "in a list is refused as the argument of a create", %{id: id, bad: bad} do
      assert {:error, %Ash.Error.Invalid{errors: [error]}} =
               Domain.create_nanoid_cast_resource(%{many: [id, bad]})

      assert %Ash.Error.Changes.InvalidArgument{field: :many, path: [1]} = error
    end

    test "is refused as an attribute", %{bad: bad} do
      assert {:error, %Ash.Error.Invalid{errors: [error]}} =
               Domain.create_nanoid_cast_resource(%{ref: bad})

      assert %Ash.Error.Changes.InvalidAttribute{field: :ref, value: ^bad, path: []} = error
    end

    test "in a list is refused as an attribute", %{id: id, bad: bad} do
      assert {:error, %Ash.Error.Invalid{errors: [error]}} =
               Domain.create_nanoid_cast_resource(%{refs: [id, bad]})

      assert %Ash.Error.Changes.InvalidAttribute{field: :refs, path: [1]} = error
    end

    test "is refused as the argument of a read", %{bad: bad} do
      assert {:error, %Ash.Error.Invalid{errors: [error]}} =
               Domain.list_nanoid_cast_resources(%{one: bad})

      assert %Ash.Error.Query.InvalidArgument{field: :one, value: ^bad} = error
    end

    # A query does not set the path of an argument's error as a changeset
    # does. The index is among the error's `vars`.
    test "in a list is refused as the argument of a read", %{id: id, bad: bad} do
      assert {:error, %Ash.Error.Invalid{errors: [error]}} =
               Domain.list_nanoid_cast_resources(%{many: [id, bad]})

      assert %Ash.Error.Query.InvalidArgument{field: :many, vars: vars} = error
      assert vars[:index] == 1
    end

    test "is refused by get_by_id", %{bad: bad} do
      assert {:error, %Ash.Error.Invalid{errors: errors}} = Domain.get_resource_by_id(bad)

      assert Enum.any?(errors, &match?(%Ash.Error.Query.InvalidArgument{field: :id}, &1))
    end
  end

  describe "nanoids, where a text outside the alphabet is refused" do
    test "pass as arguments and attributes, alone and in a list" do
      [one, two, three] = for _ <- 1..3, do: Aska.NanoId.generate()

      assert {:ok, %NanoIdCastResource{ref: ^one, refs: [^two, ^three]}} =
               Domain.create_nanoid_cast_resource(%{
                 ref: one,
                 refs: [two, three],
                 one: one,
                 many: [two, three],
               })

      assert {:ok, [%NanoIdCastResource{ref: ^one}]} =
               Domain.list_nanoid_cast_resources(%{one: one, many: [two, three]})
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
