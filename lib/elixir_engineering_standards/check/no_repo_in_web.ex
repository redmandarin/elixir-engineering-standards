defmodule ElixirEngineeringStandards.Check.NoRepoInWeb do
  use Credo.Check,
    id: "EES1001",
    base_priority: :high,
    category: :warning,
    param_defaults: [allowed_paths: []],
    explanations: [
      check: """
      Phoenix web modules should call a context or another explicit boundary,
      not an Ecto repository directly. This keeps authorization, tenant scope,
      constraints, transactions, and preload contracts in the domain layer.

      The check intentionally applies only to controllers, LiveViews,
      components, and channels below an `_web` directory. Direct Repo access in
      a focused Oban worker is not prohibited by this check.
      """,
      params: [
        allowed_paths: "Path fragments that are explicitly exempt from this check."
      ]
    ]

  @web_directories ~w(controllers controller live components component channels channel)
  @web_suffixes ~w(_controller.ex _live.ex _component.ex _channel.ex)

  @impl Credo.Check
  def run(%SourceFile{} = source_file, params) do
    if checked_file?(source_file.filename, params) do
      ctx = Context.build(source_file, params, __MODULE__)
      result = Credo.Code.prewalk(source_file, &walk/2, ctx)
      result.issues
    else
      []
    end
  end

  defp walk(
         {{:., _, [{:__aliases__, meta, modules}, function]}, _, arguments} = ast,
         ctx
       )
       when is_atom(function) and is_list(arguments) do
    if List.last(modules) == :Repo do
      trigger = Enum.join(modules, ".") <> "." <> Atom.to_string(function)
      {ast, put_issue(ctx, issue_for(ctx, meta, trigger))}
    else
      {ast, ctx}
    end
  end

  defp walk(ast, ctx), do: {ast, ctx}

  defp checked_file?(filename, params) do
    normalized = String.replace(filename, "\\", "/")
    allowed_paths = Params.get(params, :allowed_paths, __MODULE__)

    String.contains?(normalized, "_web/") and
      web_boundary_path?(normalized) and
      not Enum.any?(allowed_paths, &String.contains?(normalized, &1))
  end

  defp web_boundary_path?(path) do
    segments = Path.split(path)

    Enum.any?(@web_directories, &(&1 in segments)) or
      Enum.any?(@web_suffixes, &String.ends_with?(path, &1))
  end

  defp issue_for(ctx, meta, trigger) do
    format_issue(
      ctx,
      message: "Web modules must access persistence through an explicit domain boundary.",
      trigger: trigger,
      line_no: meta[:line],
      column: meta[:column]
    )
  end
end
