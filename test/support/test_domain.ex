defmodule AskaTest.Domain do
  @moduledoc false

  use Ash.Domain

  resources do
    resource CustomPrimaryKeyNameResource do
      define :custom_resource_by_name, action: :get_by_name, args: [:name]
    end

    resource BelongsToResource do
      define :belongs_to_resource_by_name, action: :get_by_name, args: [:name]
    end

    resource NanoIdOptResource do
      define :nano_id_opt_resource_by_name, action: :get_by_name, args: [:name]
    end

    resource Resource do
      define :resource_by_name, action: :get_by_name, args: [:name]
    end

    resource SearchResource do
      define :search_search_resources, action: :search, args: [:query]
    end
  end
end
