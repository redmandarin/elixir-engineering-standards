# Repository Guidelines

This repository owns the canonical engineering standard and its deterministic
Credo checks. Read `standards/elixir-phoenix-ecto-liveview-svelte.md` before
changing a rule.

## Development

Run `mix format --check-formatted`, `mix compile --warnings-as-errors`, and
`mix test` before handoff. Run `mix do app.config + credo --strict` when the
local plugin configuration is enabled.

Every automated check must have positive, negative, boundary, and configuration
tests. Prefer a narrow rule with low false-positive risk. Keep architectural
judgment in the written standard until it can be expressed deterministically.

Do not weaken a durable database, authorization, tenancy, or idempotency
guarantee merely because Credo cannot enforce it. Do not add project-specific
domain vocabulary to this global package.
