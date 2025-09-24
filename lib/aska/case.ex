defmodule Aska.Case do
  @moduledoc false

  @casings [:camel, :kebab, :pascal, :snake]

  @alphabet ?A..?Z |> Enum.map(&<<&1::utf8>>)

  @doc """
  Converts a module name to its snake_case counter-part

  ### Examples

    iex> Aska.Case.module_to_atoms(Aska.Case)
    [:aska, :case]

    iex> Aska.Case.module_to_atoms(Aska.Case.SnakeCase)
    [:aska, :case, :snake_case]
  """
  def module_to_atoms(module) do
    inspect(module)
    |> String.split(".")
    |> Enum.reduce([], fn module_segment, acc ->
      [
        camel_to_case(module_segment, :snake)
        |> String.to_atom()
        | acc,
      ]
    end)
    |> Enum.reverse()
  end

  @doc """
  Converts `camel_string` to the case `casing`
  """
  def camel_to_case(camel_string, casing)

  def camel_to_case(camel_string, :snake) do
    camel_string
    |> String.codepoints()
    |> Enum.reduce(
      %{current: "", strings: []},
      fn l, acc = %{current: current, strings: strings} ->
        cond do
          current == "" -> %{acc | current: l}
          l in @alphabet -> %{acc | current: l, strings: [current | strings]}
          true -> %{acc | current: "#{current}#{l}"}
        end
      end
    )
    |> then(fn %{current: current, strings: strings} -> [current | strings] end)
    |> Enum.reverse()
    |> Enum.map_join("_", &String.downcase/1)
  end

  @doc """
  Converts `snake_string` to the case `casing`
  """
  def snake_to_case(snake_string, casing)

  def snake_to_case(snake_string, {casing, opts}) do
    upcase? = Keyword.get(opts, :upcase?, false)
    snake_to_case(snake_string, casing, upcase?)
  end

  def snake_to_case(snake_string, casing) do
    snake_to_case(snake_string, casing, false)
  end

  @doc """
  Like `snake_to_case/2`, but can also upcase..?
  """
  def snake_to_case(snake_string, casing, upcase?)
      when is_binary(snake_string) and casing in @casings do
    fun =
      case casing do
        :camel -> &to_camel/1
        :kebab -> &to_kebab/1
        :pascal -> &to_pascal/1
        :snake -> &to_string/1
      end

    snake_string
    |> fun.()
    |> upcase_or_not(upcase?)
  end

  def to_camel(snake_string) do
    [hd | rest] = String.split(snake_string, "_")

    [hd | [list_to_pascal(rest)]]
    |> Enum.join()
  end

  def to_kebab(snake_string) do
    String.replace(snake_string, "_", "-")
  end

  def to_pascal(snake_string) do
    snake_string
    |> String.split("_")
    |> list_to_pascal()
  end

  defp list_to_pascal(list) do
    Enum.map_join(list, &String.capitalize/1)
  end

  # # #
  # ! private functions
  # # #

  defp upcase_or_not(value, false), do: value
  defp upcase_or_not(value, true), do: String.upcase(value)
end
