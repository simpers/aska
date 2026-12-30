defmodule AskaTest.Domain do
  @moduledoc false

  use Ash.Domain

  resources do
    resource CustomPrimaryKeyNameResource do
      define :get_custom_resource_by_name, action: :get_by_name, args: [:name]
    end

    resource BelongsToResource do
      define :get_belongs_to_resource_by_name, action: :get_by_name, args: [:name]
    end

    resource NanoIdOptResource do
      define :get_nano_id_opt_resource_by_name, action: :get_by_name, args: [:name]
    end

    resource Resource do
      define :get_resource_by_id,
        action: :get_by_id,
        args: [:id]

      define :get_resource_by_name,
        action: :get_by_name,
        args: [:name]

      define :list_resources, action: :list
      define :list_keyset_paginated_resources, action: :list_keyset_paginated

      define :list_resources_by_ids,
        action: :list_by_ids,
        args: [:ids]

      define :list_paginated_resources_by_ids,
        action: :list_paginated_by_ids,
        args: [:ids]
    end

    resource DatabaseNanoIdResource do
      define :create_database_nanoid_resource, action: :create
    end

    resource DatabaseNanoIdRetryResource do
      define :create_database_nanoid_retry_resource, action: :create
    end

    resource SizedNanoIdResource do
      define :create_sized_nanoid_resource, action: :create
    end

    resource EtsNanoIdResource do
      define :create_ets_nanoid_resource, action: :create
    end

    resource NanoIdCastResource do
      define :create_nanoid_cast_resource, action: :create
      define :list_nanoid_cast_resources, action: :list
    end

    resource SearchResource do
      define :create_search_resource, action: :create
      define :get_random_search_resource, action: :get_random
      define :search_search_resources, action: :search, args: [:query]
    end
  end
end
