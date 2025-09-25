defmodule Mix.Tasks.Aska.Gen.Resource.Docs do
  @moduledoc false

  @spec short_doc() :: String.t()
  def short_doc do
    "A short description of your task"
  end

  @spec example() :: String.t()
  def example do
    "mix aska.gen.resource --example arg"
  end

  @spec long_doc() :: String.t()
  def long_doc do
    """
    #{short_doc()}

    Longer explanation of your task

    ## Example

    ```sh
    #{example()}
    ```

    ## Options

    * `--example-option` or `-e` - Docs for your option
    """
  end
end

if Code.ensure_loaded?(Igniter) do
  defmodule Mix.Tasks.Aska.Gen.Resource do
    @shortdoc "#{__MODULE__.Docs.short_doc()}"

    @moduledoc __MODULE__.Docs.long_doc()

    use Igniter.Mix.Task

    @templates_dir Aska.Tasks.templates_dir!()

    @resource_template_file_path Path.join([@templates_dir, "resource.ex"])
    @resource_test_template_file_path Path.join([@templates_dir, "resource_test.ex"])

    @external_resource @resource_template_file_path
    @external_resource @resource_test_template_file_path

    @impl Igniter.Mix.Task
    def info(_argv, _composing_task) do
      %Igniter.Mix.Task.Info{
        # Groups allow for overlapping arguments for tasks by the same author
        # See the generators guide for more.
        group: :flex,
        # An example invocation
        example: __MODULE__.Docs.example(),
        # a list of positional arguments, i.e `[:file]`
        positional: [:resource_name],
        # Other tasks your task composes using `Igniter.compose_task`, passing in the CLI argv
        # This ensures your option schema includes options from nested tasks
        composes: [],
        # `OptionParser` schema
        schema: [],
        # Default values for the options in the `schema`
        defaults: [],
        # CLI aliases
        aliases: [],
        # A list of options in the schema that are required
        required: [],
      }
    end

    @resource_template_content File.read!(@resource_template_file_path)
    @resource_test_template_content File.read!(@resource_test_template_file_path)

    def domain_from_resource(resource_full) do
      resource_full
      |> Module.split()
      |> Enum.take(2)
      |> Module.concat()
    end

    @impl Igniter.Mix.Task
    def igniter(igniter) do
      [resource_name | _] = igniter.args.argv

      resource_full = Igniter.Project.Module.parse(resource_name)

      resource_split =
        resource_full
        |> Module.split()

      app_root_module =
        resource_split
        |> List.first()
        |> List.wrap()
        |> Module.concat()

      resource_short =
        resource_split
        |> List.last()
        |> List.wrap()
        |> Module.concat()

      domain = domain_from_resource(resource_full)

      domain_short =
        domain
        |> Module.split()
        |> List.last()
        |> List.wrap()
        |> Module.concat()

      resource_atom_short =
        Aska.Case.module_to_atoms(resource_short)
        |> List.last()

      plural_name = String.to_atom("#{resource_atom_short}s")

      create_params = [
        app_root_module: app_root_module,
        module_name: resource_full,
        domain: domain,
        plural_name: plural_name,
        short_name: resource_atom_short,
        table_name: plural_name |> to_string() |> inspect(),
        authorizers: [Ash.Policy.Authorizer],
        extensions: [],
      ]

      test_params = [
        app_root_module: app_root_module,
        module_name: "#{resource_full}Test" |> String.to_atom(),
        domain: domain,
        domain_alias: domain_short,
        resource: resource_full,
        resource_alias: resource_short,
        resource_string: resource_atom_short |> to_string(),
      ]

      igniter
      |> create_resource_module(create_params)
      |> create_resource_test_module(test_params)
    end

    defp create_resource_module(igniter, params) do
      module_name = params[:module_name]

      resource_content =
        @resource_template_content
        |> String.replace("<APP_ROOT_MODULE>", p!(params, :app_root_module))
        |> String.replace("<MODULE_NAME>", p!(params, :module_name))
        |> String.replace("<DOMAIN>", p!(params, :domain))
        |> String.replace("<AUTHORIZERS>", p!(params, :authorizers))
        |> String.replace("<EXTENSIONS>", p!(params, :extensions))
        |> String.replace("<PLURAL_NAME>", p!(params, :plural_name))
        |> String.replace("<SHORT_NAME>", p!(params, :short_name))
        |> String.replace("<TABLE_NAME>", p!(params, :table_name))

      Igniter.Project.Module.create_module(
        igniter,
        module_name,
        resource_content
      )
    end

    defp create_resource_test_module(igniter, params) do
      test_module_name = params[:module_name]

      test_content =
        @resource_test_template_content
        |> String.replace("<APP_ROOT_MODULE>", p!(params, :app_root_module))
        |> String.replace("<DOMAIN>", p!(params, :domain))
        |> String.replace("<DOMAIN_ALIAS>", p!(params, :domain_alias))
        |> String.replace("<RESOURCE_ALIAS>", p!(params, :resource_alias))
        |> String.replace("<RESOURCE_FULL>", p!(params, :resource))
        |> String.replace("<RESOURCE_STRING>", p!(params, :resource_string))

      Igniter.Project.Module.create_module(
        igniter,
        test_module_name,
        test_content,
        location: :test
      )
    end

    defp p!(params, key) do
      value = params[key]

      cond do
        is_binary(value) -> value
        true -> inspect(value)
      end
    end
  end
else
  defmodule Mix.Tasks.Aska.Gen.Resource do
    @shortdoc "#{__MODULE__.Docs.short_doc()} | Install `igniter` to use"

    @moduledoc __MODULE__.Docs.long_doc()

    use Mix.Task

    @impl Mix.Task
    def run(_argv) do
      Mix.shell().error("""
      The task 'aska.gen.resource' requires igniter. Please install igniter and try again.

      For more information, see: https://hexdocs.pm/igniter/readme.html#installation
      """)

      exit({:shutdown, 1})
    end
  end
end
