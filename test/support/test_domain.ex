defmodule AskaTest.Domain do
  @moduledoc false

  defmodule Resource do
    use Ash.Resource,
      data_layer: :embedded,
      extensions: []

    use Aska.NanoId

    attributes do
      nanoid()
    end
  end
end
