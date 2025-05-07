defmodule AskaTest.Factory do
  @moduledoc false

  use Smokestack

  factory BelongsToResource do
    attribute :name, &Faker.Person.name/0
  end

  factory Resource do
    attribute :name, &Faker.Person.name/0
  end
end
