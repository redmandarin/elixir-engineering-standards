Mix.Task.run("app.config", [])

%{
  configs: [
    %{
      name: "default",
      files: %{
        included: ["lib/", "test/"],
        excluded: [~r"/deps/", ~r"/_build/"]
      },
      plugins: [
        {ElixirEngineeringStandards.CredoPlugin, []}
      ],
      strict: true
    }
  ]
}
