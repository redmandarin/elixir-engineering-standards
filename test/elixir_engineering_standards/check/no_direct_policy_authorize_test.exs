defmodule ElixirEngineeringStandards.Check.NoDirectPolicyAuthorizeTest do
  use Credo.Test.Case

  alias ElixirEngineeringStandards.Check.NoDirectPolicyAuthorize

  test "reports direct calls to a policy callback" do
    "MyApp.PostPolicy.authorize(:update_post, scope, post)"
    |> to_source_file()
    |> run_check(NoDirectPolicyAuthorize)
    |> assert_issue(%{trigger: "MyApp.PostPolicy.authorize", line_no: 1})
  end

  test "accepts Bodyguard's public permit APIs" do
    """
    Bodyguard.permit(MyApp.PostPolicy, :update_post, scope, post)
    Bodyguard.permit?(MyApp.PostPolicy, :update_post, scope, post)
    """
    |> to_source_file()
    |> run_check(NoDirectPolicyAuthorize)
    |> refute_issues()
  end

  test "does not report an authorize callback definition" do
    """
    defmodule MyApp.PostPolicy do
      @behaviour Bodyguard.Policy
      def authorize(:read_post, _scope, _post), do: true
      def authorize(_, _, _), do: false
    end
    """
    |> to_source_file("lib/my_app/post_policy.ex")
    |> run_check(NoDirectPolicyAuthorize)
    |> refute_issues()
  end

  test "supports explicit module exceptions" do
    "Legacy.PostPolicy.authorize(:read_post, scope, post)"
    |> to_source_file()
    |> run_check(NoDirectPolicyAuthorize, allowed_modules: ["Legacy.PostPolicy"])
    |> refute_issues()
  end
end
