defmodule Aska.Tasks do
  @moduledoc """
  A helper for the generator tasks
  """

  @compile {:inline, [templates_dir!: 0]}

  @templates_dir Application.app_dir(:aska, "priv/tasks/templates")

  def templates_dir!() do
    @templates_dir
  end
end
