if Code.ensure_loaded?(Nanoid) do
  defmodule Aska.Types.NanoId do
    @constraints [
      max_length: [
        type: :non_neg_integer,
        doc: "Enforces a maximum length on the value",
      ],
      min_length: [
        type: :non_neg_integer,
        doc: "Enforces a minimum length on the value",
      ],
      generated_by: [
        type: {:in, [:auto, :elixir, :data_layer]},
        doc: """
        Where the value is generated. Set by `nanoid` of
        `Aska.NanoId.Extension`, which also acts on it.
        """,
      ],
      retries: [
        type: :non_neg_integer,
        doc: """
        When the data layer generates: generate again when the value is
        already taken, and report when that took more than this many retries.
        """,
      ],
      size: [
        type: :pos_integer,
        doc: "The number of characters of a generated value.",
      ],
    ]

    @moduledoc """
    An `Ash.Type` representation of a `NanoID`.

    ### Constraints

    #{Spark.Options.docs(@constraints)}

    ### A text that is no nanoid

    A text with a character outside `Aska.NanoId.alphabet/0` is refused, alone
    or as an item of a list. An action answers with an `Ash.Error.Invalid`
    that holds Ash's own error for the argument or the attribute, such as
    `Ash.Error.Changes.InvalidArgument`, with the field, the value and the
    message "has a character that no id is written with". For an item of a
    list, the `:index` among the error's `vars` says which one it is.
    """

    # # #
    # ! Type Implementation
    # # #

    use Ash.Type

    require Ash.Expr

    @bad_alphabet_message "has a character that no id is written with"

    # Aska compiles with whatever Ash its project has. A callback that a later
    # Ash added to `Ash.Type` is marked with `@impl` only when this Ash declares
    # it: `@impl` on a function that is no callback is a warning, and so is a
    # callback without `@impl`.
    @ash_type_callbacks Ash.Type.behaviour_info(:callbacks)

    # Ash checks the types of the arguments of expression functions. This lets
    # a nanoid be given where a function declares a string.
    if {:acts_as, 1} in @ash_type_callbacks do
      @impl Ash.Type
    end

    def acts_as(_constraints), do: :string

    @impl Ash.Type
    def cast_atomic(value, _constraints) do
      Ash.Expr.expr(^value)
    end

    @impl Ash.Type
    def constraints() do
      @constraints
    end

    @impl Ash.Type
    def describe(_constraints) do
      nil
    end

    @impl Ash.Type
    def storage_type(_), do: :string

    @impl Ash.Type
    def cast_input(nil, _), do: {:ok, nil}

    def cast_input(value, _) when is_binary(value) do
      common_caster(value)
    end

    def cast_input(_, _), do: :error

    @impl Ash.Type
    def cast_stored(nil, _), do: {:ok, nil}

    def cast_stored(value, _) when is_binary(value) do
      common_caster(value)
    end

    def cast_stored(_, _), do: :error

    # Ash reads a keyset written as JSON through this, so the value can be
    # anything JSON decodes to, and from anyone.
    if {:cast_from_untrusted_embedded, 2} in @ash_type_callbacks do
      @impl Ash.Type
    end

    def cast_from_untrusted_embedded(nil, _), do: {:ok, nil}

    def cast_from_untrusted_embedded(value, _) when is_binary(value) do
      common_caster(value)
    end

    def cast_from_untrusted_embedded(_, _), do: :error

    @impl Ash.Type
    def dump_to_native(nil, _), do: {:ok, nil}

    def dump_to_native(value, _) when is_binary(value) do
      common_caster(value)
    end

    def dump_to_native(_, _), do: :error

    @impl Ash.Type
    def generator(_constraints) do
      StreamData.repeatedly(&Aska.NanoId.generate/0)
    end

    # # #
    # ! private functions
    # # #

    # The error is a keyword list because that is the one shape every caller
    # in Ash takes. The casts of a list put the item's index into it, so
    # anything that is no list raises there, an atom included. An exception
    # is taken by a changeset, but a query's argument and the casts of a
    # stored and a dumped list raise on one (Ash 3.43.1).
    #
    # Ash makes its own error of the list, with the field and the value:
    # `Ash.Error.Changes.InvalidArgument` or `InvalidAttribute` in a changeset,
    # `Ash.Error.Query.InvalidArgument` in a query.
    defp common_caster(value, alphabet \\ Aska.NanoId.alphabet()) do
      if valid_alphabet?(value, alphabet),
        do: {:ok, value},
        else: {:error, message: @bad_alphabet_message}
    end

    defp valid_alphabet?(value, alphabet) do
      value
      |> string_to_set()
      |> MapSet.subset?(alphabet |> string_to_set())
    end

    defp string_to_set(string) when is_binary(string) do
      string
      |> String.graphemes()
      |> MapSet.new()
    end
  end
end
