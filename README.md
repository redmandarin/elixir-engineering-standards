# Elixir Engineering Standards

A shared, versioned engineering standard and Credo plugin for Elixir, Phoenix,
Ecto, LiveView, Oban, and Svelte applications.

The package separates two kinds of guidance:

- deterministic rules are implemented as tested Credo checks;
- architectural and database-design judgment remains in the written standard
  and review templates until it can be automated without noisy false positives.

## Current automated checks

| Check | Guarantee |
| --- | --- |
| `NoRepoInWeb` | Controllers, LiveViews, components, and channels do not call an Ecto `Repo` directly. Focused workers and contexts are intentionally outside its scope. |
| `NoDirectPolicyAuthorize` | Application code uses Bodyguard's public permit API instead of calling a `*Policy.authorize/3` callback directly. |

Both checks support narrow, explicit exceptions. See each check's Credo
explanation and parameters before adding one.

## Install in another project

Until the package is published to Hex, add the Git dependency:

```elixir
defp deps do
  [
    {:elixir_engineering_standards,
     github: "redmandarin/elixir-engineering-standards",
     only: [:dev, :test],
     runtime: false}
  ]
end
```

Then enable the plugin in `.credo.exs`:

```elixir
%{
  configs: [
    %{
      name: "default",
      plugins: [
        {ElixirEngineeringStandards.CredoPlugin, []}
      ]
    }
  ]
}
```

Credo merges the plugin's checks into the consumer's named `default` config.
Run:

```sh
mix deps.get
mix credo --strict
```

For a new Credo configuration, Credo itself provides `mix credo.gen.config`.
It also provides `mix credo.gen.check` for generating an individual custom
check, but it does not provide a plugin-project generator.

## Adopt the complete standard

1. Copy `standards/elixir-phoenix-ecto-liveview-svelte.md` into the consumer at
   `docs/standards/elixir-phoenix-ecto-liveview-svelte.md`.
2. Merge `templates/AGENTS.md` into the consumer's root `AGENTS.md` and keep its
   repository-specific commands and domain vocabulary.
3. Merge `templates/.coderabbit.yaml` into the consumer's CodeRabbit config.
4. Add the dependency and plugin configuration shown above.
5. Introduce checks with `mix credo --first-run` or a baseline/diff workflow
   when adopting them in an established repository.

The repository named `coderabbit` has special organization-wide inheritance
semantics in CodeRabbit. This repository is the canonical source, but its
template must be copied or synchronized into that special repository for
central inheritance.

## Why the written standard is broader than Credo

Credo is well suited to local, deterministic AST rules. It cannot reliably
prove that a migration has every required database constraint, that a query is
tenant-safe, or that a context API uses the correct domain noun without deeper
project knowledge. Those remain mandatory review concerns in
[`standards/elixir-phoenix-ecto-liveview-svelte.md`](standards/elixir-phoenix-ecto-liveview-svelte.md).

Candidate checks should first run in report-only mode across representative
Phoenix repositories. Only promote a rule to the default plugin after its
precision, configuration surface, tests, and migration path are acceptable.

## Development

```sh
mix deps.get
mix format --check-formatted
mix compile --warnings-as-errors
mix test
mix do app.config + credo --strict
```

Credo's official local-plugin guidance requires `mix app.config` before Credo
when the plugin lives in the project currently being analyzed.

## Versioning

Use semantic versioning. A newly enabled check or materially stricter standard
can require consumer changes and should not be slipped into a patch release.
Document exceptions as debt with an owner and removal condition.
