# Architecture

> **Verification pending — populate from code.** Replace this marker with a one-line `Verified against <source> on YYYY-MM-DD.` note once the doc has been reconciled against the live codebase.

[1-paragraph project summary: what the system is, what stack it uses, who it serves. Mention the major external dependencies (DBs, integrations, hosting). This paragraph IS the project's elevator pitch — pulled into onboarding.]

---

## System Layers

> **Guidance:** ASCII diagram showing the request/data flow between layers. Keep to one screen. Update when a new layer is added (e.g., a queue, a worker, an edge function).

```
                 ┌──────────────────────────────────────────┐
                 │              [Client layer]              │
                 └──────────────┬──────────────┬────────────┘
                                │              │
                  [protocol]    │              │  [protocol]
                                ▼              ▼
              ┌─────────────────────────────────────────────┐
              │           [Application layer]               │
              │   - [Read path]                             │
              │   - [Write path]                            │
              └──────┬───────────────────┬──────────────────┘
                     │                   │
        [protocol]   │                   │  [protocol]
                     ▼                   ▼
        ┌────────────────────┐   ┌────────────────────────────┐
        │  [Database]        │   │  [External integrations]   │
        │                    │   │                            │
        └────────────────────┘   └────────────────────────────┘
```

- **[Layer name]** — [one-line description]
- **[Layer name]** — [one-line description]

---

## [Route / Page / Endpoint] Tree

> **Guidance:** Table of the routes / pages / public surface area. Useful for any web app, less so for libraries. Replace with whatever surface-area enumeration fits your project.

| Path | File | Purpose | Auth gate |
|------|------|---------|-----------|
| `[/path]` | [`<file>`](../../<file>) | [purpose] | [gate] |
| `[/path]` | [`<file>`](../../<file>) | [purpose] | [gate] |

---

## Module Boundaries

> **Guidance:** This table is populated by `init` from `.coordination/modules.yaml` and the chosen domain list. Each module maps to one source-of-truth doc.

[GENERATED_MODULE_TABLE]

<!--
Generated rows look like:

| Module | Entry | Source-of-truth doc |
|--------|-------|---------------------|
| auth | `src/lib/auth.ts`, `src/middleware.ts`, `src/lib/roles.ts` | [`AUTH-AND-ROLES.md`](AUTH-AND-ROLES.md) |
| data-model | `src/lib/db/schema.ts`, `drizzle/**` | [`DATA-MODEL.md`](DATA-MODEL.md) |
-->

---

## Cross-Cutting Conventions

> **Guidance:** Rules that span multiple modules. These are the things that bite if violated. Each entry should cite the file/line where the convention lives.

| Convention | Where | Why |
|-----------|-------|-----|
| [e.g., DB client must use `prepare: false`] | [`<file>:<line>`](../../<file>) | [reason] |
| [e.g., All write paths go through Server Actions, never client → REST] | [`src/actions/`] | [reason] |
| [e.g., Role checks via helpers in `src/lib/roles.ts`, never inline] | [`src/lib/roles.ts:<line>`] | [reason] |

---

## Where To Look

> **Guidance:** Direct readers to the right SOT doc for their question. Update as docs are added.

| If you need… | Read |
|--------------|------|
| [Auth, sessions, roles, middleware gating] | [`AUTH-AND-ROLES.md`](AUTH-AND-ROLES.md) |
| [Tables, enums, FKs, migrations] | [`DATA-MODEL.md`](DATA-MODEL.md) |
| [Endpoints, server actions, request/response shapes] | [`API-REFERENCE.md`](API-REFERENCE.md) |
| [External integrations] | [`INTEGRATIONS.md`](INTEGRATIONS.md) |
| [Testing, deploy, ops] | [`TESTING-AND-OPS.md`](TESTING-AND-OPS.md) |
