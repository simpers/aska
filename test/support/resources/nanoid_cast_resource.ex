defmodule NanoIdCastResource do
  @moduledoc false

  # Takes a nanoid and a list of them every way an action can: as an
  # attribute, as the argument of a create and as the argument of a read.

  use Ash.Resource,
    domain: AskaTest.Domain,
    data_layer: Ash.DataLayer.Ets,
    extensions: [Aska.NanoId.Extension]

  actions do
    defaults [:read]

    create :create do
      accept [:ref, :refs]

      argument :one, :nanoid
      argument :many, {:array, :nanoid}
    end

    read :list do
      argument :one, :nanoid
      argument :many, {:array, :nanoid}
    end
  end

  attributes do
    nanoid()

    attribute :ref, :nanoid, public?: true
    attribute :refs, {:array, :nanoid}, public?: true
  end

  ets do
    private? true
  end
end
