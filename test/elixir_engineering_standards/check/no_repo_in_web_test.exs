defmodule ElixirEngineeringStandards.Check.NoRepoInWebTest do
  use Credo.Test.Case

  alias ElixirEngineeringStandards.Check.NoRepoInWeb

  test "reports direct Repo calls in LiveViews" do
    """
    defmodule ExampleWeb.PostLive do
      def mount(_params, _session, socket) do
        posts = Example.Repo.all(Example.Post)
        {:ok, assign(socket, :posts, posts)}
      end
    end
    """
    |> to_source_file("lib/example_web/live/post_live.ex")
    |> run_check(NoRepoInWeb)
    |> assert_issue(%{trigger: "Example.Repo.all", line_no: 3})
  end

  test "reports an aliased Repo call in a controller" do
    """
    defmodule ExampleWeb.PostController do
      alias Example.Repo

      def index(conn, _params), do: Repo.all(Example.Post)
    end
    """
    |> to_source_file("lib/example_web/controllers/post_controller.ex")
    |> run_check(NoRepoInWeb)
    |> assert_issue(%{trigger: "Repo.all", line_no: 4})
  end

  test "does not report context or worker Repo calls" do
    context =
      "Example.Repo.all(Example.Post)"
      |> to_source_file("lib/example/posts.ex")
      |> run_check(NoRepoInWeb)

    worker =
      "Example.Repo.get!(Example.Post, id)"
      |> to_source_file("lib/example/workers/post_worker.ex")
      |> run_check(NoRepoInWeb)

    refute_issues(context)
    refute_issues(worker)
  end

  test "supports explicit path exceptions" do
    "Example.Repo.all(Example.Post)"
    |> to_source_file("lib/example_web/live/admin/query_live.ex")
    |> run_check(NoRepoInWeb, allowed_paths: ["admin/query_live.ex"])
    |> refute_issues()
  end
end
