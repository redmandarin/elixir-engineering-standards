defmodule ElixirEngineeringStandards.CredoPlugin do
  @moduledoc "Credo plugin that registers the standards package's default checks."

  import Credo.Plugin

  @external_resource Path.expand("../../config/credo_default.exs", __DIR__)
  @default_config File.read!(@external_resource)

  @spec init(Credo.Execution.t()) :: Credo.Execution.t()
  def init(exec), do: register_default_config(exec, @default_config)
end
