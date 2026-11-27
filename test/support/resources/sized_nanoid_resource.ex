defmodule SizedNanoIdResource do
  @moduledoc false

  use Ash.Resource,
    domain: AskaTest.Domain,
    data_layer: AshPostgres.DataLayer,
    extensions: [Aska.NanoId.Extension]

  actions do
    defaults [:read, create: :*]
  end

  attributes do
    nanoid size: 16

    nanoid :code, generated_by: :elixir, size: 8, primary_key?: false

    attribute :name, :string, public?: true, allow_nil?: false
    attribute :other_id, :nanoid, public?: true
  end

  postgres do
    repo AskaTest.Repo

    table "sized_nanoid_resources"
  end
end
