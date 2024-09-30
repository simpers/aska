defmodule AskaTest.Domain do
  @moduledoc false

  use Ash.Domain

  resources do
    resource Resource
  end
end
