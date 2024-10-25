defmodule AskaTest.Domain do
  @moduledoc false

  use Ash.Domain

  resources do
    resource BelongsToResource
    resource Resource
    resource SearchResource
  end
end
