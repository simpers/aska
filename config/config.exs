import Config

env_config_filename = "#{config_env()}.exs"

if File.exists?("./Config/#{env_config_filename}") do
  import_config env_config_filename
end
