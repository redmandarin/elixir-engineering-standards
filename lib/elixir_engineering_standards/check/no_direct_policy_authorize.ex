defmodule ElixirEngineeringStandards.Check.NoDirectPolicyAuthorize do
  use Credo.Check,
    id: "EES1002",
    base_priority: :high,
    category: :warning,
    param_defaults: [allowed_modules: []],
    explanations: [
      check: """
      Bodyguard policy `authorize/3` functions are callbacks. Application code
      should call `Bodyguard.permit/4`, `permit?/4`, or `permit!/5`, which apply
      Bodyguard's public authorization contract and normalize policy results.

      This check recognizes remote calls to modules whose final name segment
      ends in `Policy`; it does not flag callback definitions.
      """,
      params: [
        allowed_modules: "Policy module names that may be called directly."
      ]
    ]

  @impl Credo.Check
  def run(%SourceFile{} = source_file, params) do
    ctx = Context.build(source_file, params, __MODULE__)
    result = Credo.Code.prewalk(source_file, &walk/2, ctx)
    result.issues
  end

  defp walk(
         {{:., _, [{:__aliases__, meta, modules}, :authorize]}, _, arguments} = ast,
         ctx
       )
       when length(arguments) == 3 do
    module = Enum.join(modules, ".")
    allowed_modules = Params.get(ctx.params, :allowed_modules, __MODULE__)

    if policy_module?(modules) and module not in allowed_modules do
      {ast, put_issue(ctx, issue_for(ctx, meta, module))}
    else
      {ast, ctx}
    end
  end

  defp walk(ast, ctx), do: {ast, ctx}

  defp policy_module?(modules) do
    modules
    |> List.last()
    |> Atom.to_string()
    |> String.ends_with?("Policy")
  end

  defp issue_for(ctx, meta, module) do
    format_issue(
      ctx,
      message: "Call Bodyguard's public permit API instead of a policy callback.",
      trigger: module <> ".authorize",
      line_no: meta[:line],
      column: meta[:column]
    )
  end
end
