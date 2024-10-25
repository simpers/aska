defmodule AskaTest.Factory do
  @moduledoc false

  use Smokestack

  factory BelongsToResource do
    attribute :name, &Faker.Pokemon.name/0
  end

  factory Resource do
    attribute :name, &Faker.Pokemon.name/0
  end
end
