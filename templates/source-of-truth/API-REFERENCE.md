# API Reference

> **Verification pending — populate from code.** Replace this marker with a one-line `Verified against <source> on YYYY-MM-DD.` note once the doc has been reconciled against the live codebase.

[1-paragraph summary: which surfaces this doc covers (REST routes, server actions, client hooks, RPC), where they live in code, what authentication they expect, and what the response envelope looks like.]

---

## Route summary

> **Guidance:** High-level table of route mounts. Drill into each in the per-route sections below.

| Mount | Tech | File | Auth | Purpose |
|---|---|---|---|---|
| `[/api/<resource>]` | [Next.js route / Express router / FastAPI] | [`<file>`](../../<file>) | [public / authenticated / privileged] | [one-line] |
| `[/api/<resource>]` | [...] | [`<file>`](../../<file>) | [...] | [...] |

---

## Server Actions

> **Guidance:** Only if your stack uses Server Actions (Next.js App Router, etc.). One subsection per action. Include input shape, output shape, side effects, and the file it lives in.

### `[actionName]`

**File:** [`<file>`](../../<file>)
**Caller:** [which UI / form / hook invokes it]

**Input:**
```ts
{ field1: type; field2: type }
```

**Output:**
```ts
{ ok: boolean; error?: string; data?: ... }
```

**Side effects:**
- [DB writes — which tables, which FKs]
- [Integration calls — which services]
- [Audit log — which event types]

**Gates:**
- [Auth: which role(s) required]
- [Other invariants: e.g., target must be active]

---

### `[actionName]`

[Repeat per action.]

---

## REST Endpoints

> **Guidance:** Table per route file, or per resource — whichever maps better to your structure.

### `[file or mount]`

| Method | Path | Auth | Purpose | Returns |
|---|---|---|---|---|
| GET | `[/api/<path>]` | [gate] | [one-line] | `[shape]` |
| POST | `[/api/<path>]` | [gate] | [one-line] | `[shape]` |

---

## Client Hooks

> **Guidance:** Document client-side data hooks (React, Vue, Svelte). Each hook should list which endpoint it hits, what it caches, and what it returns.

### `[useHookName]`

**File:** [`<file>`](../../<file>)
**Calls:** `[GET /api/<resource>]`
**Returns:** `{ data, isLoading, error }`
**Cache:** [strategy — e.g., 60s TTL, manual refresh, no cache]

---

## Conventions

- **[Envelope shape]** — [e.g., `{ data, pagination }` for list responses, `{ ok, error }` for mutations]
- **[Error format]** — [HTTP status + body shape]
- **[Auth header / cookie expectation]** — [what every authed endpoint expects]
- **[Idempotency]** — [which mutations are safe to retry]

---

## Error Shapes

| Error | HTTP status | Body | When |
|---|---|---|---|
| [name] | [code] | `{ error: "..." }` | [trigger] |
