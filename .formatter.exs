# Used by "mix format"
locals_without_parens = [
  deleted_at: 0,
  deleted_at: 1,
  deleted_at: 2,
  get_by: 1,
  get_by: 2,
  get_by_id: 0,
  get_by_id: 1,
  list_actions: 0,
  list_actions: 1,
  list_by_ids: 0,
  list_by_ids: 1,
  list_by: 2,
  list_by: 3,
  nanoid: 1,
  nanoid: 2,
  search_action: 1,
  search_action: 2,
  search_calculation: 2,
  soft_delete: 1,
  soft_delete: 2,
  timestamp: 1,
  timestamp: 2,
  timestamps: 0,
  timestamps: 1,
]

maybe_add_test_deps =
  fn
    deps, :test ->
      [:ash_postgres | deps]

    deps, _ ->
      deps
  end

import_deps =
  [
    :ash,
    :spark,
  ]
  |> maybe_add_test_deps.(Mix.env())

[
  import_deps: import_deps,
  plugins: [
    Spark.Formatter,
    FreedomFormatter,
  ],
  inputs: [
    "{mix,.formatter}.exs",
    "{config,lib,test}/**/*.{ex,exs}",
  ],
  # Freedom Formatter options
  trailing_comma: true,
  local_pipe_with_parens: true,
  locals_without_parens: locals_without_parens,
  export: [
    locals_without_parens: locals_without_parens,
  ],
]
