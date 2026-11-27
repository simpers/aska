defmodule EtsNanoIdResource do
  @moduledoc false

  use Ash.Resource,
    domain: AskaTest.Domain,
    data_layer: Ash.DataLayer.Ets,
    extensions: [Aska.NanoId.Extension]

  actions do
    defaults [:read, create: :*]
  end

  attributes do
    nanoid()

    attribute :name, :string, public?: true, allow_nil?: false
  end

  ets do
    private? true
  end
end
