# Used by "mix format"
[
  import_deps: [
    :ash,
    :ash_authentication,
    :ash_postgres,
    :spark,
    :tesla,
  ],
  plugins: [
    FreedomFormatter,
    Spark.Formatter,
  ],
  inputs: [
    "{mix,.formatter}.exs",
    "{config,lib,test}/**/*.{ex,exs}"
  ],
  # Freedom Formatter options
  trailing_comma: true,
  local_pipe_with_parens: true,
]
