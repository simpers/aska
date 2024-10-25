import Config

env_config_filename = "#{config_env()}.exs"

config :ash,
  default_belongs_to_type: :string

if File.exists?("./Config/#{env_config_filename}") do
  import_config env_config_filename
end
