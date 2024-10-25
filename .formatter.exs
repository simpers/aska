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
  search_action: 1,
  search_action: 2,
  search_calculation: 2,
  soft_delete: 1,
  soft_delete: 2,
  timestamp: 1,
  timestamp: 2,
]

[
  import_deps: [
    :ash,
    :spark,
  ],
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
]
