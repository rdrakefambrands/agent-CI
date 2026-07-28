# Source of Truth Documentation

This directory is the **canonical reference location** for the major subsystems of [PROJECT_NAME]. Claude (and humans) MUST read the relevant doc before modifying a subsystem, and MUST update it after.

## Canonical docs

[GENERATED_DOC_TABLE]

<!--
Init generates a table like this from the domain list:

| Document | Covers |
|----------|--------|
| [`ARCHITECTURE.md`](ARCHITECTURE.md) | Top-level system layers, module boundaries — start here |
| [`DATA-MODEL.md`](DATA-MODEL.md) | Database schema, tables, enums, migrations |
| [`API-REFERENCE.md`](API-REFERENCE.md) | Endpoints, server actions, client contracts |
| [`AUTH-AND-ROLES.md`](AUTH-AND-ROLES.md) | Authentication, sessions, roles, middleware |
| [`<DOMAIN>.md`](<DOMAIN>.md) | [Domain-specific concerns] |
-->

For project-specific runbooks (deploy, incident response), see [`../runbooks/`](../runbooks/) if present.

## Verification status

These docs are generated as **structured stubs** by `init`. Each doc opens with a `Verification pending` marker until it's been populated from the live codebase.

When populating a doc:
- Read the actual source code (don't invent claims)
- Use `file_path:line_number` references back to code wherever specific
- Mark anything that can't be verified from the repo alone (production state, third-party tenant config, etc.) as `Verification pending` with a path to confirmation

When a doc has been fully reconciled against code, remove the marker and add a one-line note: `Verified against <source> on YYYY-MM-DD.`

## Rules

1. **Read before modifying.** Open the relevant doc before touching the subsystem it covers.
2. **Update after modifying.** When code, schema, or contracts change, update the doc in the same PR.
3. **Don't duplicate.** Each fact lives in exactly one doc. Cross-link instead of restating.
4. **Source-grounded.** Use `file_path:line_number` refs back to code wherever specific.
5. **Mark unverifiable claims.** If a fact depends on runtime state not in the repo, flag it as `Verification pending` with a path to confirmation.
6. **No emojis. Terse.** Tables and short sentences over paragraphs.

## Adding a new doc

If a new subsystem doesn't fit any existing doc, prefer extending the closest one over creating a new file. If a new top-level doc is genuinely warranted: add it here in `UPPER-KEBAB.md`, list it in the table above, and link it from [`../../CLAUDE.md`](../../CLAUDE.md).

## Template reference

The structural templates these docs were generated from live in [`docs/CLAUDE-TEMPLATE.md`](../CLAUDE-TEMPLATE.md) (for the root CLAUDE.md) and in the agent-ci kit at [`templates/source-of-truth/`](https://github.com/rdrakefambrands/agent-CI/tree/main/templates/source-of-truth) (for these docs).
