@moduledoc """
A generated moduledoc block for `<MODULE_NAME>`
"""

use <APP_ROOT_MODULE>.Resource,
  domain: <DOMAIN>,
  authorizers: <AUTHORIZERS>,
  extensions: <EXTENSIONS>

resource do
  plural_name <PLURAL_NAME>
  short_name <SHORT_NAME>
end

actions do
  defaults [:read, :destroy, create: :*, update: :*]
end

attributes do
  nanoid()
  timestamps()
end

postgres do
  repo &resolve_repo/2
  table <TABLE_NAME>
end
