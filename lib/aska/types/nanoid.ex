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
        type: {:in, [:elixir, :database]},
        default: :elixir,
        doc: """
        Where the value is generated. `:database` leaves it to Postgres, which
        `Aska.NanoId.Extension` sets up; see `Aska.NanoId.nanoid/2`.
        """,
      ],
      retries: [
        type: :non_neg_integer,
        doc: """
        With `generated_by: :database`: generate again when the value is
        already taken, and warn when that took more than this many retries.
        """,
      ],
    ]

    @moduledoc """
    An `Ash.Type` representation of a `NanoID`.

    ### Constraints

    #{Spark.Options.docs(@constraints)}
    """

    # # #
    # ! Type Implementation
    # # #

    use Ash.Type

    require Ash.Expr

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

    @impl Ash.Type
    def cast_stored(nil, _), do: {:ok, nil}

    def cast_stored(value, _) when is_binary(value) do
      common_caster(value)
    end

    @impl Ash.Type
    def dump_to_native(nil, _), do: {:ok, nil}

    def dump_to_native(value, _) when is_binary(value) do
      common_caster(value)
    end

    @impl Ash.Type
    def generator(_constraints) do
      StreamData.repeatedly(&Aska.NanoId.generate/0)
    end

    # # #
    # ! private functions
    # # #

    defp common_caster(value, alphabet \\ Aska.NanoId.alphabet()) do
      if valid_alphabet?(value, alphabet),
        do: {:ok, value},
        else: {:error, :bad_alphabet}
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
