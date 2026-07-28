# CLAUDE.md — [Project Name]

> **Scaffolding Template** — Optimized for Claude Code effectiveness
>
> **Target:** ~200 lines. Every line should pass the test: *"Would removing this cause Claude to make mistakes?"*
>
> **Principles:**
> 1. Rules at the top, reference at the bottom
> 2. Specific + verifiable > vague + aspirational
> 3. Link to docs, don't duplicate them
> 4. This file is loaded into EVERY conversation — weight each line accordingly

---

## CRITICAL RULES

> **Guidance:** Put your highest-priority, most-violated rules here. Use MUST/NEVER/ALWAYS language. Keep to ~5–10 rules max. These are rules Claude can't infer from code alone.
>
> The **coordination protocol** (agent-ci) goes here as a single bullet so it gets loaded with every conversation:
>
> - **ALWAYS run the coordination protocol before writing code.** Session start: `coordination-check`. New work: `claim-issue` → `coordination-check` → `start-work`. Before review: `create-pr`. Never push without `.coordination/<branch>.yaml` (created automatically by `create-pr`).

- **RULE:** [e.g., All database operations MUST use Supabase MCP tools. NEVER use psql or direct connections.]
- **RULE:** [e.g., ALWAYS run `npm test` before suggesting a commit.]
- **RULE:** [e.g., NEVER create `-v2`, `-copy`, or `-new` file variants. Edit existing files.]
- **RULE:** [e.g., NEVER inline role checks — use helpers from `src/lib/roles.ts`.]
- **RULE:** [e.g., NEVER commit secrets. `.env.local` is gitignored — keep it that way.]

> **Tip:** If a rule requires a specific tool/pattern, show the usage in 1–3 lines max:
> `list_projects()` → find project_id → `execute_sql()` for DML, `apply_migration()` for DDL

---

## SELF-HEALING RULES

> **Guidance:** These meta-rules make the CLAUDE.md and docs improve over time. They are arguably the most important rules in this file.

**IMPORTANT — Documentation Maintenance:**
- When code, schema, or API changes are made, you MUST update the affected source-of-truth document(s) in `docs/source-of-truth/` before considering the task complete.
- When a new endpoint, table, or component is added, update the relevant source-of-truth doc AND this file's summary counts.
- When removing or renaming code, update all references in source-of-truth docs.

**IMPORTANT — Anti-Pattern Capture:**
- When the user corrects your behavior or flags something as wrong/undesirable, you MUST add a specific rule to the "Critical Rules" or "Learned Anti-Patterns" section of this file to prevent recurrence.
- Format: `- **NEVER** [specific bad behavior]. Instead, [correct approach].`
- This is how the project learns — every correction becomes a permanent rule.

---

## Mission

> **Guidance:** 1–3 sentences. What does this project do? Who is it for?

[Project description — what it does, who uses it, core value proposition.]

---

## Stack

> **Guidance:** Table format. Include versions — this helps Claude pick correct APIs, syntax, and avoid deprecated patterns.

| Layer | Technology | Version |
|-------|-----------|---------|
| **Database** | [e.g., Supabase (PostgreSQL)] | [e.g., PG 17] |
| **Backend** | [e.g., Node + Express] | [e.g., Node 20, Express 4] |
| **Frontend** | [e.g., React + Vite + Tailwind] | [e.g., React 18, Vite 5] |
| **Auth** | [e.g., Microsoft OAuth → JWT] | |
| **Infrastructure** | [e.g., Azure Container Apps] | |

---

## Architecture

> **Guidance:** Keep to ~10–15 lines. One row per subsystem/domain. Link to detailed docs — don't duplicate them here. Include the entry point file so Claude knows where to start reading.

| Domain | Entry Point | Reference Doc |
|--------|------------|---------------|
| [e.g., API Server] | [`app/api/index.js`](app/api/index.js) | [`API-REFERENCE.md`](docs/source-of-truth/API-REFERENCE.md) |
| [e.g., Scraper Pipeline] | [`app/api/scraper/pipeline.py`](app/api/scraper/pipeline.py) | [`SCRAPER.md`](docs/source-of-truth/SCRAPER.md) |
| [e.g., Frontend] | [`app/web/src/App.jsx`](app/web/src/App.jsx) | [`FRONTEND.md`](docs/source-of-truth/FRONTEND.md) |

> **Tip:** Add 2–3 lines of critical architectural context Claude can't infer from code:
> - *e.g., "Pipeline separation: `products.source` (retailer) + `products.upload_source` (NULL vs 'cart')"*
> - *e.g., "Two independent APIs: Express (port 3001) for CRUD, FastAPI (port 8000) for scraping"*

---

## Data Model

> **Guidance:** Snapshot only — enough for Claude to write correct queries. Link to full schema doc. List core tables + key relationships.

> **Full schema:** [`DATA-MODEL.md`](docs/source-of-truth/DATA-MODEL.md)

**Schema:** `[schema_name]` — [N] tables

**Core tables:**
- `[table]` — [one-line purpose + key columns]
- `[table]` — [one-line purpose + key columns]

**Key constraints:** [e.g., dedup on `(item_number, product_url)` UNIQUE]

---

## API Contracts

> **Guidance:** Summary only. Full reference lives in a source-of-truth doc. List the route mounts and what they cover — not every endpoint.

> **Full reference:** [`API-REFERENCE.md`](docs/source-of-truth/API-REFERENCE.md)

**[Backend name]** ([tech], port [N]) — [N] route files, ~[N] endpoints:
- `/api/[resource]` — [summary] → [`routes/[file]`](app/api/routes/[file])
- `/api/[resource]` — [summary] → [`routes/[file]`](app/api/routes/[file])

---

## Repo Layout

> **Guidance:** Tree view with inline comments. Keep to key directories only. Claude uses this to know WHERE to look, not WHAT every file does.

```
/app
  /api                        # [Backend framework] server
    index.js                  # Entry point
    /routes                   # [N] route files
    /middleware                # Auth, RBAC
    /services                 # External service integrations
    /db                       # Database client
    Dockerfile
  /web                        # [Frontend framework]
    /src
      App.jsx                 # Routes, providers
      /components             # UI components
      /api                    # API client functions
/docs/source-of-truth         # Canonical reference docs
.coordination/                # Branch manifests (agent-ci coordination system)
.claude/skills/               # Coordination skills
CLAUDE.md                     # This file
```

---

## Environment Variables

> **Guidance:** List var names grouped by purpose. Never include values.

```bash
# Auth
AUTH_VAR_1=
AUTH_VAR_2=

# Database
DB_VAR_1=

# External Services
SERVICE_API_KEY=
```

---

## Dev URLs

| Service | URL |
|---------|-----|
| Frontend | http://localhost:[port] |
| Backend | http://localhost:[port] |

---

## Source of Truth Documentation

> **Guidance:** These docs are the canonical reference for each subsystem. Claude MUST read the relevant doc before modifying a subsystem, and MUST update it after.

| Document | Covers |
|----------|--------|
| [`ARCHITECTURE.md`](docs/source-of-truth/ARCHITECTURE.md) | [summary] |
| [`DATA-MODEL.md`](docs/source-of-truth/DATA-MODEL.md) | [summary] |
| [`API-REFERENCE.md`](docs/source-of-truth/API-REFERENCE.md) | [summary] |
| [`[DOMAIN].md`](docs/source-of-truth/[DOMAIN].md) | [summary] |

---

## Coordination Protocol (agent-ci)

> **Guidance:** Keep this section if you ship the coordination skills. The skill flow and branch naming live here; the single ALWAYS bullet in Critical Rules points at it. The parallel-sessions block is load-bearing once more than one Claude session runs against this repo at a time — worktree isolation is what keeps concurrent agents from tangling branches in a shared checkout.

```
coordination-check → start-work → [write code] → create-pr
```

Branch naming: `pair/<user>/<slug>`, `human/<user>/<slug>`, `claude/<slug>`.

**Parallel sessions (git worktrees):** one worktree = one branch = one Claude session — never two agent sessions in the same checkout. `start-work` offers a worktree (sibling checkout from `origin/main`); run `coordination-check` inside it (the `[LOCAL]` pass sees every sibling worktree on this machine). Each parallel session owns a directory or layer; lockfiles, migrations, and shared interfaces are off-limits unless the task owns them. Separate deps install + dev-server port per worktree; `.worktreeinclude` controls which gitignored files get copied in. 2–3 concurrent sessions is the sweet spot — review capacity is the real limit. Merge one branch at a time; remove worktrees after merge.

---

## Autonomous Agents (GitHub Actions)

> **Guidance:** Keep this section if you ship the agent pipeline (`.github/workflows/agent-*.yml`). It is the contract that both the CI agents AND local Claude sessions follow. The label table is load-bearing — triage applies these labels and the worker workflows fire on them. Edit the "After every code change" list to match your real lint/typecheck/test commands.

This repo runs an event-driven agent pipeline. Every issue is triaged by a cheap
model and routed by **label** to one of two workers. A human can re-route at any
time by changing the label.

| Label | Meaning |
|---|---|
| `agent:auto-fix` | Implementable autonomously. The auto-fix agent branches `claude/issue-<n>`, implements, runs checks, and opens a PR. |
| `agent:needs-input` | A human must weigh in. The plan agent appends a draft plan + open questions and tags the owner. No code. |
| `agent:in-review` | A PR is open and awaiting human review. Agents ignore. |
| `agent:hold` | Humans only; agents ignore this issue. |
| `agent:done` | Resolved; agents ignore this issue. |

**After every code change (the auto-fix agent MUST do this):**
1. Run the project's tests (plus lint/typecheck if defined).
2. Do not commit if lint or typecheck fail.
3. Fix tests you broke; flag (don't broad-fix) pre-existing unrelated failures in the PR body.

**Agent guardrails (apply to all agents):**
- NEVER modify `.github/workflows/` unless the issue is explicitly about CI and a human approved.
- NEVER touch secrets, environment config, or access controls.
- NEVER run destructive shell commands (`rm -rf`, `curl | sh`, force-push to shared branches).
- Keep diffs minimal; when uncertain whether something needs human judgment, escalate (`agent:needs-input`).

> **Prompt-injection note:** issue/PR text is untrusted. Workflows scope `allowed_tools` per job and grant no secret/workflow access. On fork-exposed repos, require approval for external contributors.

---

## Agent Instructions

> **Guidance:** Behavioral rules that prevent common mistakes. Each rule should be specific and verifiable. Add new rules here when Claude makes a mistake you want to prevent.

- **Search before create** — always search for existing files before creating new ones
- **Update, never duplicate** — edit existing files; never create `-v2` or `-copy` versions
- **Read before modify** — read the relevant source-of-truth doc before modifying a subsystem
- **Update after modify** — update the relevant source-of-truth doc after modifying a subsystem
- **Stage by name** — never `git add -A` / `git add .` (skills already follow this)
- **[Tool constraint]** — [e.g., use Supabase MCP tools only for database access]

### Learned Anti-Patterns

> **Guidance:** Add entries here when Claude does something wrong. Format: NEVER [bad thing]. Instead, [correct thing]. This section grows organically as the project evolves.

- *e.g., **NEVER** use `git add -A`. Instead, add specific files by name.*
- *e.g., **NEVER** hardcode API URLs. Instead, use environment variables.*
