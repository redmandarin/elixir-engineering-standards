# Elixir, Phoenix, Ecto, LiveView, and Svelte Engineering Standard

Status: canonical baseline

This document is a reusable project standard. A repository may place it at its root as `AGENTS.md`, include it from a root `AGENTS.md`, or register this path in CodeRabbit's code-guideline configuration. Repository-specific instructions may add concrete commands and domain vocabulary but must not silently weaken the guarantees below.

## Priorities

Apply these priorities in order:

1. Preserve domain and database correctness.
2. Enforce authentication, authorization, and tenant isolation.
3. Keep public APIs compact, predictable, and resource-oriented.
4. Prefer clear, idiomatic code over abstraction, cleverness, or novelty.
5. Preserve operability: idempotency, observability, safe migrations, and recoverable failures.
6. Keep user interfaces accessible, deterministic, and testable.

Do not introduce a new convention when an established project or domain convention expresses the same concept correctly. If an existing convention is unsafe, document the incompatibility and migrate deliberately rather than mixing both styles indefinitely.

## Domain vocabulary and naming

Use one canonical noun for each domain concept across database tables, schemas, contexts, policies, routes, LiveViews, components, events, jobs, telemetry, and tests.

- Elixir modules and aliases use `CamelCase`.
- Files, functions, variables, atoms, database objects, and JSON fields use `snake_case`, except external APIs whose contract requires another form.
- Names describe domain roles, not implementation types: `account`, `subscription`, and `delivery`, not `data`, `record`, or `thing`.
- Avoid abbreviations unless they are established domain or ecosystem terms such as `id`, `url`, `api`, `http`, or `sql`.
- Do not use interchangeable synonyms. Choose one of `remove` or `delete`, `fetch` or `get`, `member` or `user_account`, and use it consistently.
- Boolean names are assertions: `active?`, `enabled?`, `is_active` at an external boundary only when required by its contract.
- Closed lifecycle states use named atoms/enums such as `:pending`, `:running`, and `:completed`, not overlapping booleans.
- Bang functions raise on expected operational failure and normally have a non-bang counterpart. Question-mark functions return booleans.
- Job names describe the resource and operation. Use `*Worker` consistently unless a repository has one documented alternative taxonomy.
- Avoid vague suffixes such as `Manager`, `Helper`, `Utils`, `Processor`, or `Service` when a domain noun or precise responsibility exists.

Before adding a public function, route, event, schema, or module, search for the existing term and related operation. Reuse it or explain why a new concept is required.

## Compact function and module design

### Public APIs

Keep context APIs small. Prefer a few strong functions with stable return types over families of near-duplicate functions.

Use conventional resource CRUD names by default:

- `list_resources/1`
- `get_resource/2`
- `get_resource!/2`
- `create_resource/2`
- `update_resource/3`
- `delete_resource/2`
- `change_resource/2` for form changesets

The first argument is normally an authorization/tenant scope, followed by a complete resource struct for member operations, followed by attributes or options.

```elixir
Accounts.list_users(scope, %{status: :active})
Accounts.get_user!(scope, user_id)
Accounts.create_user(scope, attrs)
Accounts.update_user(scope, user, attrs)
Accounts.delete_user(scope, user)
```

Prefer filters/options over a separate function for every query variation:

```elixir
Billing.list_invoices(scope, %{status: :open, user_account: user_account})
```

When substantially different query shapes need stronger contracts, use a documented atom variant or a typed filter struct rather than inventing synonyms:

```elixir
Billing.list_invoices(scope, :for_user_account, user_account)
Billing.list_invoices(scope, :for_account, account)
```

Do not make one option radically change a function's return type. Give genuinely different operations separate, precise names or model them as resources.

### Pass complete entities

Pass complete structs to domain functions that operate on an already loaded entity. Do not decompose a resource into several scalar arguments or pass an ID only to make the callee reload what the caller already has.

```elixir
Chats.update_message(scope, message, attrs)
Billing.create_invoice(scope, user_account, attrs)
```

IDs are appropriate at system boundaries where reload is required for correctness: HTTP parameters, PubSub messages, Oban arguments, external events, and durable commands. The receiving boundary must reload the resource with authorization/tenant scope.

Group related input into an existing struct, a dedicated command/filter struct, or an attributes map. Avoid long parameter lists and untyped bags containing unrelated concerns.

### Function shape

- Each function performs one cohesive domain operation.
- Extract a function when it names a real concept, removes meaningful branching, is reused, or creates a testable boundary.
- Do not create tiny forwarding wrappers that add no contract, scoping, transformation, or domain value.
- Prefer pattern matching, guards, pipelines, `with`, and small `case` expressions.
- Normalize tagged errors near the operation that produces them so a `with` expression does not need a complex ambiguous `else`.
- Use `{:ok, result}` and `{:error, reason}` for expected failure. Do not use exceptions for normal control flow.
- Keep return shapes stable and documented for public APIs.
- Comments explain constraints, invariants, or external quirks. Do not narrate self-explanatory code.

Do not enforce arbitrary line limits. Refactor when a function mixes responsibilities, carries unrelated state, has deeply nested control flow, or cannot be named/described simply.

## Phoenix contexts and boundaries

- Contexts are the public domain API. Schemas, queries, changesets, clients, and workers behind a context are implementation details unless explicitly documented otherwise.
- Controllers, LiveViews, components, and channels do not call `Repo` directly.
- A focused Oban worker may call `Repo` when persistence is local to that worker and a context wrapper would add no invariant, authorization, transaction, or reusable domain contract. If an existing context owns any of those concerns, the worker uses that context.
- Context functions own tenant scoping, required preloads, transaction boundaries, and database constraint mapping.
- Fetch the associations required by the function's contract before returning. Do not rely on callers to guess required preloads.
- Keep web concerns out of contexts: no `conn`, `socket`, HTML, redirects, or translated UI messages.
- Keep Ecto and provider details out of UI modules. UI code receives stable domain results.
- Prefer a new focused context when resources do not share a cohesive domain boundary. Database relationships alone do not justify one large context.
- Cross-context calls go through the other context's public API. Avoid reaching into another context's private query/schema modules.
- Multi-step writes that form one invariant use `Ecto.Multi` and one transaction.
- External side effects occur after commit or through a transactionally enqueued durable job. Never send an irreversible external request and then assume the database transaction can roll it back.

## REST and resource-oriented CRUD

Conventional REST CRUD is the default for browser routes, JSON APIs, LiveView events, context APIs, and client SDKs.

### Routes and controllers

- Prefer `resources` routes and standard `index`, `show`, `new`, `create`, `edit`, `update`, and `delete` actions.
- Use plural collection nouns and stable member identifiers.
- Do not put verbs into URLs when the operation can be represented by creating, updating, or deleting a resource.
- Model an important domain transition as a resource when plain update would hide its invariant or side effects.

Examples:

```text
POST   /posts                         create a post
PATCH  /posts/:id                     update a post
DELETE /posts/:id                     delete a post
POST   /posts/:post_id/publication    create a publication
DELETE /posts/:post_id/publication    remove a publication
POST   /runs/:run_id/retries          create a retry attempt
```

Avoid arbitrary endpoints such as `/do_publish`, `/retry_now`, `/process`, or `/handle_action`.

- Controllers are thin: parse boundary input, load through a scoped context, authorize, call one domain operation, and render/redirect.
- Use correct HTTP semantics and status codes. Creation returns `201` where applicable; deletion is idempotent according to the documented contract; validation uses `422`; authentication and authorization use `401` and `403` consistently.
- Version public APIs deliberately. Do not break existing response shapes accidentally.

### LiveView events

LiveView follows the same resource vocabulary even though events are not HTTP routes.

- Prefer events such as `create_message`, `update_chat`, `delete_attachment`, `select_account`, and `load_messages`.
- Use a bare CRUD verb only when the LiveView manages exactly one unambiguous resource.
- Event names, policy actions, context calls, tests, and telemetry should share the same resource and operation words.
- Workflow transitions use canonical domain-state names only when they are genuinely not CRUD. Do not invent UI-specific synonyms.
- Parameters from the client are untrusted identifiers/attributes, never authorization evidence.

## Ecto and PostgreSQL data design

The database must enforce every durable invariant it can express. Ecto validations provide useful feedback; they do not replace constraints.

### Schema defaults

- Use UUID/binary IDs consistently within a project. Foreign-key types must match their referenced primary keys.
- Every required column uses `null: false`. Nullable columns represent a documented domain state, not uncertainty during implementation.
- Give booleans and stable scalar settings explicit database defaults when a universal default exists.
- Do not use a default merely to conceal missing required input.
- Use `:utc_datetime_usec` timestamps unless a project has a documented compatibility requirement.
- Store money as integer minor units or `numeric`/`Decimal` with explicit precision and scale. Never use floating point.
- Use `jsonb` for genuinely variable external metadata, not as an escape from modeling searchable or constrained domain fields.
- Persist normalized fields needed for identity, uniqueness, or lookup; do not rely on application-only normalization.

### Constraints and indexes

For every migration and changeset, review all applicable guarantees:

- `NOT NULL` for required data
- foreign keys with an explicit, intentional `on_delete` policy
- unique constraints/indexes, including compound and partial uniqueness
- check constraints for ranges, cross-column rules, and allowed combinations
- exclusion constraints where time/range overlap must be prevented
- indexes for foreign keys and actual query/filter/order paths
- optimistic locking, row locking, or another explicit concurrency strategy where stale writes matter
- idempotency keys for externally retried commands/events

PostgreSQL does not automatically index referencing foreign-key columns. Add an index when the relationship is joined, filtered, deleted through, or otherwise used operationally.

Unique constraints treat nullable values deliberately. Use `null: false`, a partial unique index, or `NULLS NOT DISTINCT` according to the domain rule; do not assume multiple nulls are rejected.

For tenant-owned relationships, prevent cross-tenant links. At minimum, scope every query in SQL. For high-value invariants, use composite unique keys and composite foreign keys or another database-enforced ownership design.

Name important constraints and indexes explicitly and consistently:

```text
<table>_<columns>_unique_index
<table>_<rule>_check
<table>_<column>_fkey
```

The Ecto changeset must declare the matching `unique_constraint/3`, `foreign_key_constraint/3`, `check_constraint/3`, or exclusion constraint so a database rejection becomes a domain-safe changeset error. Tests must prove the database rejects invalid writes, not only that changeset validation catches them.

### Enums and lifecycle state

- Use a PostgreSQL enum for a small, closed, stable set whose values are part of the domain contract.
- Use a lookup/configuration table when values need runtime creation, metadata, ordering, localization, soft deletion, or tenant-specific customization.
- Prefer one status enum over several booleans that can form impossible combinations.
- New enum values require a forward-compatible migration and application deployment plan. Removing or repurposing enum values requires explicit data migration.
- Ecto uses the same canonical atoms as the database values; do not maintain ad-hoc translation tables across layers.

### Migrations

- Migrations are append-only after deployment. Never edit an applied migration.
- Use expand/migrate/contract for incompatible production changes.
- Add required columns safely: add nullable or with a safe default, backfill in bounded batches, validate, then enforce `NOT NULL`.
- Create large indexes concurrently where production locking risk warrants it; follow Ecto/PostgreSQL transaction requirements.
- Separate long data backfills from schema changes when necessary for deploy safety and observability.
- Make `up/0` and `down/0` honest. If rollback cannot be safe, say so explicitly instead of providing a destructive fiction.
- Do not use application schemas in old migrations; they evolve after the migration is written.
- Review lock duration, table size, backfill cost, and compatibility with both old and new application versions.

## Changesets and transactions

- Separate changesets when operations have different permitted fields or invariants: registration, profile update, status transition, system update, and so on.
- `cast/4` only fields the caller is allowed to set. Never mass-assign ownership, role, price, tenant, or system state from untrusted parameters.
- Use `validate_required`, format/range validations, and domain checks for feedback, paired with database constraints for guarantees.
- Do not use `unsafe_validate_unique` as the guarantee. The unique index is authoritative.
- Use `prepare_changes` sparingly; prefer explicit context transactions when multiple records participate.
- Give `Ecto.Multi` operations domain names such as `:message`, `:turn`, and `:job`, not `:step_1`.
- Explicitly design concurrent create/update behavior. A read-then-write check without a constraint or lock is not safe.

## Authentication, Bodyguard authorization, and tenancy

Authentication identifies the actor. Authorization decides whether that actor may perform this operation on this resource. Tenant scoping limits which resources can be discovered. All three are required.

- Use one scope/actor struct containing the authenticated user, current account/tenant membership, and other trusted authorization context.
- Policies receive the actor/scope and the complete loaded resource whenever possible.
- Policy action atoms use the same resource-oriented name as the context operation, such as `:create_post`, `:update_post`, or `:delete_post`.
- Call `Bodyguard.permit/4`, `permit?/4`, or `permit!/5`; do not call policy `authorize/3` callbacks directly.
- Every policy has an explicit deny-by-default catch-all. Never use a permissive catch-all.
- Keep policies pure and deterministic. Load required data before authorization; do not hide database or external calls inside policy clauses.
- Collection reads are scoped in the database. Do not fetch all rows and filter unauthorized resources in memory.
- Member reads first query within the authorized scope. Avoid revealing whether another tenant's identifier exists.
- Every mutation is authorized against the target resource and trusted actor, even when the UI hides the action.
- LiveView authorization runs on mount/parameter navigation and again for every privileged event because client events and socket state are untrusted.
- Oban workers and PubSub consumers reload by stable ID and re-establish scope/authorization when operating on user-owned data.
- Test owners/admins/members, unauthenticated actors, forbidden roles, cross-tenant IDs, missing membership, and deny-by-default behavior.

Authorization errors use a stable internal reason such as `:unauthorized`; user-facing translations belong at the web boundary. Do not expose sensitive policy details.

## LiveView

- LiveView is a UI process and projection, not the durable owner of important business work.
- Persist important state before broadcasting it. PubSub messages notify with IDs/versions; PostgreSQL remains authoritative.
- Use Oban or another durable execution mechanism for work that must survive disconnect, process crash, deploy, or retry.
- Keep socket assigns minimal. Do not store entire growing histories, large blobs, provider clients, or reconstructable chain state.
- Use streams for growing collections and stable DOM IDs for incremental updates.
- Use `temporary_assigns` only when its reset semantics are understood and tested.
- Use `assign_async`/`start_async` only for work safe to cancel with the LiveView; never for required durable writes or external side effects.
- Prefer `Phoenix.LiveView.JS` for local UI state that does not need a server round trip.
- One component owns each temporary UI state. Unrelated server patches must not close dropdowns, modals, selections, or scroll position.
- Hooks have explicit mount/update/destroy lifecycles and clean up observers/listeners.
- Do not use global mutation observers or timeout chains to guess when LiveView rendering is complete.
- Forms use `to_form/2`, component inputs, changesets, and `phx-change`/`phx-submit` consistently.
- Never render untrusted text with `raw/1`. Sanitize separately produced rich content through one documented boundary.

## Svelte and browser code

### Components and state

- Use TypeScript for new components and modules.
- New Svelte 5 code uses runes (`$state`, `$derived`, `$effect`, `$props`) rather than legacy reactive syntax. Match an older repository's established Svelte version until an explicit migration.
- Keep state at the narrowest owning component. Pass data down and explicit events/callbacks up.
- Derive values with `$derived`; do not use `$effect` to synchronize state that can be computed.
- Effects are for external synchronization and must return cleanup when registering timers, subscriptions, observers, or listeners.
- Do not mutate props or share accidental module-global mutable state.
- Use stores only for state genuinely shared beyond a clear component subtree.
- Key lists by stable domain IDs. Never use array position as identity for mutable/reordered resources.

### Naming and files

- Component types and component files use `PascalCase.svelte` in new projects.
- TypeScript functions/variables use `camelCase`; types/interfaces use `PascalCase`; constants use the repository's single documented convention.
- Event and API names use the same resource CRUD vocabulary as Phoenix.
- Components are named for the domain UI they render, not generic implementation such as `ThingBox` or `DataManager`.
- Extract a component when it is reused, owns cohesive state/behavior, or meaningfully simplifies its parent. Do not fragment markup into wrappers without value.

### HTTP and forms

- Use resource-oriented REST endpoints and typed request/response DTOs.
- Centralize HTTP transport, authentication headers, error normalization, and cancellation.
- Distinguish server validation errors, authorization failures, not-found responses, conflicts, and network failures.
- Disable or make mutations idempotent while a submission is in flight; do not create duplicate records on double click or retry.
- Use progressive enhancement when applicable and preserve native form semantics.

### Accessibility and styling

- Prefer semantic HTML elements before ARIA or clickable generic containers.
- Every form input has an associated label; icon-only controls have accessible names.
- Keyboard, focus, reduced motion, error announcement, color contrast, and screen-reader behavior are part of acceptance criteria.
- Do not suppress Svelte accessibility warnings without a documented reason.
- Follow the project's design tokens/component system. Do not introduce near-duplicate colors, spacing, or controls.
- Scope component styles and avoid global selectors unless defining intentional application primitives.

## Concurrency, jobs, and integrations

- Every externally retryable operation has an idempotency strategy and durable identity.
- Oban arguments contain stable scalar identifiers, not serialized Ecto structs.
- Workers reload current state, no-op on a terminal/idempotent result, and make retry/attempt semantics explicit.
- Coordinate library retries, HTTP retries, and Oban attempts so they do not multiply side effects or cost unexpectedly.
- State-changing external calls use provider idempotency keys where supported.
- Timeouts, backoff, circuit behavior, and error classes are explicit at integration boundaries.
- Wrap third-party clients behind a narrow domain adapter. Do not leak provider response shapes throughout the application.
- Persist enough correlation metadata to reconcile uncertain outcomes.

## Observability and privacy

- Use structured telemetry/logging with stable event names and correlation IDs.
- Log identifiers and state transitions, not secrets, credentials, full private payloads, or unnecessary personal data.
- Metrics cover latency, outcome, retries, queue delay, and relevant cost/usage.
- Errors retain actionable internal context while public responses remain safe.
- Audit security-sensitive and financially meaningful state changes where required.
- Never commit API keys, service-account files, credentials, tokens, production dumps, or user data. Use runtime environment/secrets management and ignored local files.

## Testing and review gates

- Reproduce a bug with a failing regression test before fixing it whenever practical.
- Test public behavior and durable invariants, not private implementation details.
- Context tests cover success, validation, database constraint failure, authorization, tenant isolation, and concurrency/idempotency where relevant.
- Migration tests or direct repository assertions prove important constraints independently of changesets.
- Controller/API tests cover REST contract, status codes, error shape, authentication, authorization, and cross-tenant access.
- LiveView tests cover mount authorization, event authorization, durable state projection, duplicate/out-of-order notifications, and temporary UI behavior.
- Browser tests cover critical workflows, accessibility, focus, scroll, copy/paste, reconnect, and double submission.
- Workers test duplicate execution, terminal no-op, failure visibility, and side-effect idempotency.
- Svelte tests cover component contract and user-visible behavior; avoid snapshots as the only assertion for important interactions.
- Property-based tests are preferred for parsers, state machines, monetary calculations, and invariant-heavy transformations when useful.

Before handoff, run the smallest relevant commands and then the project gates:

```text
mix format --check-formatted
mix compile --warnings-as-errors
mix test
project asset/type/lint/test commands
```

Report commands not run and why. Do not claim verification that did not happen.

## Review checklist

Reject or request revision when a change introduces any of the following without a documented justification:

- random or inconsistent domain terminology
- a new public wrapper/API that adds no domain value
- a long scalar parameter list instead of complete entities/structured input
- arbitrary verb routes or LiveView events where resource CRUD fits
- direct `Repo` access from the web/UI layer, or worker persistence that bypasses an owned domain invariant
- unscoped tenant queries or permissive authorization fallback
- a required field without `NOT NULL`
- application-only uniqueness, range, lifecycle, or relationship guarantees
- a foreign key, high-use filter, or ordering path missing its index analysis
- multiple state booleans that allow impossible combinations
- a migration unsafe for the table size/deployment sequence
- non-idempotent retried side effects
- full growing collections or durable work owned by a LiveView
- untrusted `raw/1` content
- Svelte effects used for derivation or listeners without cleanup
- unexplained accessibility warnings
- secrets or personal data in code, logs, fixtures, or repository history

## Sources

This standard incorporates patterns reviewed in the YV, DF, Signal, and PIN Waste repositories and is informed by:

- [Elixir naming conventions](https://hexdocs.pm/elixir/naming-conventions.html)
- [Elixir code anti-patterns](https://hexdocs.pm/elixir/code-anti-patterns.html)
- [Elixir design anti-patterns](https://hexdocs.pm/elixir/design-anti-patterns.html)
- [Phoenix contexts](https://hexdocs.pm/phoenix/contexts.html)
- [Phoenix scopes and tenant-safe CRUD](https://hexdocs.pm/phoenix/scopes.html)
- [Phoenix LiveView security model](https://phoenix-live-view.hexdocs.pm/security-model.html)
- [Ecto changesets and database constraints](https://hexdocs.pm/ecto/Ecto.Changeset.html)
- [Ecto.Multi](https://hexdocs.pm/ecto/Ecto.Multi.html)
- [Bodyguard policy API](https://hexdocs.pm/bodyguard/Bodyguard.Policy.html)
- [PostgreSQL constraints](https://www.postgresql.org/docs/current/ddl-constraints.html)
- [PostgreSQL unique indexes](https://www.postgresql.org/docs/current/indexes-unique.html)
- [Svelte documentation](https://svelte.dev/docs/svelte/overview)
