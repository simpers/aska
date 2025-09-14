defmodule AskaTest.Generator do
  @moduledoc """
  A module providing some `Ash.Generator` stuff for testing
  """

  use Ash.Generator

  def belongs_to_resource(opts \\ []) do
    common_generator_setup(BelongsToResource, opts)
  end

  def resource(opts \\ []) do
    common_generator_setup(Resource, opts)
  end

  # # #
  # ! Private functions
  # # #

  defp common_generator_setup(resource, opts) do
    {actor, action, defaults, overrides, _opts} =
      extract_basics(opts, :create)

    generator_opts = [
      defaults: defaults,
      overrides: overrides,
      actor: actor,
    ]

    changeset_generator(resource, action, generator_opts)
  end

  defp extract_basics(opts, default_action) do
    {actor, opts} = Keyword.pop(opts, :actor, nil)
    {action, opts} = Keyword.pop(opts, :action, default_action)
    {defaults, opts} = Keyword.pop(opts, :defaults, [])
    {overrides, opts} = Keyword.pop(opts, :overrides, %{})

    {actor, action, defaults, overrides, opts}
  end

  # defp deep_merge(outer, path, value, value_as_default?) do
  #   update_in(outer, path, &merge(&1, value, value_as_default?))
  # end
  #
  # defp merge(current, value, value_as_default?)
  # defp merge(nil, value, _value_as_default?), do: value
  # defp merge(current, value, true), do: Keyword.merge(value, current)
  # defp merge(current, value, false), do: Keyword.merge(current, value)
end
