defmodule ElixirEngineeringStandards.MixProject do
  use Mix.Project

  @source_url "https://github.com/redmandarin/elixir-engineering-standards"
  @version "0.1.0"

  def project do
    [
      app: :elixir_engineering_standards,
      version: @version,
      elixir: "~> 1.14",
      deps: deps(),
      description: "Shared engineering standards and Credo checks for Elixir applications",
      package: package(),
      source_url: @source_url,
      homepage_url: @source_url,
      docs: docs()
    ]
  end

  def application do
    [extra_applications: [:logger]]
  end

  defp deps do
    [
      {:credo, "~> 1.7", runtime: false},
      {:ex_doc, "~> 0.34", only: :dev, runtime: false}
    ]
  end

  defp package do
    [
      licenses: ["MIT"],
      links: %{"GitHub" => @source_url},
      files: ["lib", "config", "standards", "templates", "mix.exs", "README.md", "LICENSE"]
    ]
  end

  defp docs do
    [
      main: "readme",
      extras: ["README.md", "standards/elixir-phoenix-ecto-liveview-svelte.md"]
    ]
  end
end
