%{
  configs: [
    %{
      name: "default",
      checks: %{
        enabled: [
          {ElixirEngineeringStandards.Check.NoDirectPolicyAuthorize, []},
          {ElixirEngineeringStandards.Check.NoRepoInWeb, []}
        ]
      }
    }
  ]
}
