---
description: "Bootstrap a target repository with the agent-ci coordination system PLUS a project-context-rich CLAUDE.md and a scaffolded docs/source-of-truth/ directory. Greenfield or brownfield. Discovers stack / routes / env vars / DB schema from the target repo, proposes a domain list for source-of-truth docs, and produces CLAUDE.md + source-of-truth stubs + coordination scaffolding as a single draft PR. Skills-only, no GitHub Actions enforcement."
---

# Init Skill

Point at any target repo. Get back: a tailored CLAUDE.md (project-context-rich, not generic), a scaffolded `docs/source-of-truth/` directory with stubs for each major domain, the coordination system (skills + `.coordination/` + `.github/` templates), and a draft PR. Greenfield (empty repo) or brownfield (existing repo) — existing content is preserved.

This skill runs from inside the agent-ci kit directory. It reads templates from `templates/` and skills from `.claude/skills/`, customizes them per discovery, and lands everything as a single draft PR in the target repo.

## Trigger conditions

- User says "init [path]", "bootstrap [repo]", "set up agent-ci in [repo]"
- User says "run the init skill" or "initialize a repo"
- User provides a path and asks for the full project dev setup

## Do not use when

- User is asking to run `coordination-check`, `start-work`, or other operational skills (those run in target repos)

## Inputs

- **Target repo path** (required): absolute path to the repository to bootstrap
- **Project description**: gathered interactively — 2-3 sentences about the app, for the Mission section
- **Risk profile**: low / medium / high
- **Team members**: GitHub usernames + domain ownership (optional — placeholders if skipped)

All other context (stack, env vars, routes, DB schema, dev URL ports, top-level dirs) is discovered.

## Workflow

### Step 1: Validate target repo

1. Verify the path exists and is a git repository:
   ```bash
   git -C <target> rev-parse --is-inside-work-tree
   ```
2. Verify it has a GitHub remote and extract owner/repo:
   ```bash
   git -C <target> remote get-url origin
   ```
3. Inventory existing agent-ci-relevant files:
   ```bash
   ls <target>/CLAUDE.md 2>/dev/null
   ls <target>/docs/source-of-truth/ 2>/dev/null
   ls <target>/docs/CLAUDE-TEMPLATE.md 2>/dev/null
   ls <target>/.coordination/ 2>/dev/null
   ls <target>/.claude/skills/ 2>/dev/null
   ls <target>/.github/ 2>/dev/null
   ```
   Record what exists; brownfield prompts in later steps will reference this.
4. Confirm with the user: "Ready to bootstrap `owner/repo` at `<path>`. Proceed?"

### Step 2: Discover repo structure

Run all discovery in parallel and summarize the findings as one report at the end.

**Top-level layout:**
```bash
find <target> -maxdepth 2 -type d \
  -not -path '*/.git/*' \
  -not -path '*/node_modules/*' \
  -not -path '*/.next/*' \
  -not -path '*/dist/*' \
  -not -path '*/build/*' \
  -not -path '*/vendor/*' \
  -not -path '*/__pycache__/*' \
  -not -path '*/.venv/*' \
  | sort
```

**Stack detection** — check for marker files:
- `package.json` → Node.js / TypeScript. Parse `dependencies` for framework hints: `next` (Next.js), `express` (Express), `react` / `vue` / `svelte`, `drizzle-orm`, `@prisma/client`, `next-auth`, `@playwright/test`, etc.
- `pyproject.toml` / `requirements.txt` → Python. Look for `fastapi`, `flask`, `django`, `sqlalchemy`, `alembic`.
- `go.mod` → Go.
- `Gemfile` → Ruby.
- `Cargo.toml` → Rust.

**Test command:** `package.json` scripts (`test`, `test:e2e`), `Makefile` `test` target, `pyproject.toml` pytest config, `playwright.config.{ts,js}`.

**Env vars:** parse `.env.example`, `.env.sample`, `.env.local.example` if present — extract variable names (left of `=`), drop values. Group by inferred purpose (`AUTH_*`, `DB_*` / `DATABASE_*`, third-party clients by prefix).

**Routes / endpoints:**
- Next.js App Router: `find src/app -name 'route.ts' -o -name 'page.tsx' | head -30`
- Next.js Pages Router: `find pages -name '*.{ts,tsx,js,jsx}' | head -30`
- Express: parse `app.use('/...')` mounts in entry file
- FastAPI: grep `@app.{get,post,put,delete}` or `@router.*`
- Go: grep `http.HandleFunc` / chi `r.{Get,Post}`

**Database schema:**
- Drizzle: `drizzle.config.*`, `src/lib/db/schema.ts` or `db/schema.ts`
- Prisma: `prisma/schema.prisma`
- SQLAlchemy / Alembic: `models.py`, `alembic/`
- Raw SQL migrations: `migrations/`, `db/migrations/`

**Dev URL ports:** parse `package.json` scripts for `--port` flags, `next.config.*` for default 3000, FastAPI default 8000, Express defaults — falls back to "[port]" placeholders if unclear.

**Summarize findings to the user:**
```
Discovered:
  Stack       : Next.js 15 + Drizzle + Playwright (Node 20)
  Test cmd    : npx playwright test
  Routes      : 14 under src/app/api/** (REST), 9 server actions in src/actions/
  DB schema   : Drizzle at src/lib/db/schema.ts (9 tables detected)
  Env vars    : 11 names in .env.example (grouped: AUTH, DB, WORKDAY, GREENHOUSE, EMAIL)
  Dev URL     : http://localhost:3000

Existing files in target:
  - CLAUDE.md (227 lines)             → will offer merge in Step 5
  - docs/source-of-truth/ (10 docs)   → will offer fill-missing-only in Step 7
  - .coordination/ (absent)
  - .claude/skills/ (absent)
```

### Step 3: Gather project info

Single prompt:

```
A few details to customize the setup. Answer all in one message:

1. Mission — 1-3 sentences about what this project does, who uses it,
   and the core value proposition.
   (Example: "Internal HR tool replacing email/Smartsheet workflows
    for people movement requests. Used by managers, HR, and IT.
    Data integrity and PII handling are the top priorities.")

2. Risk profile: low (internal tool) / medium (production app) /
   high (handles PII, payments, or terminations)

3. Team members (optional — press enter to use placeholders):
   Format: "username - domain" per line
   Example:
     alex   - infra and CI
     jamie  - frontend
     sam    - backend API

4. Test command (if different from what I found: `<discovered command>`):
```

Wait for response.

### Step 4: Generate modules.yaml

From the top-level directory layout, generate `.coordination/modules.yaml` — globs mapped to module names, more-specific patterns first. Significant directories each get an entry.

```yaml
# Maps file path prefixes to logical module names.
# Used by coordination-check to derive modules_touched from files_touched.
# More-specific patterns should come BEFORE less-specific ones (first match wins).
modules:
  - pattern: "src/app/api/**"
    module: "api"
  - pattern: "src/components/**"
    module: "frontend"
  # ...
```

Present it and confirm.

### Step 4a: Propose domain list (NEW)

Source-of-truth docs are **domain-level** (5–8 docs), not module-level. Modules.yaml stays granular for collision detection; SOT docs cover broader areas.

Propose a default domain list based on the detected stack + discovered structure:

| Stack family | Suggested domains |
|---|---|
| Next.js + Drizzle/Prisma | `ARCHITECTURE`, `DATA-MODEL`, `API-REFERENCE`, `AUTH-AND-ROLES`, `INTEGRATIONS` (if external clients), `DASHBOARD-AND-UI`, `TESTING-AND-OPS` |
| Express + React | `ARCHITECTURE`, `DATA-MODEL`, `API-REFERENCE`, `AUTH`, `FRONTEND`, `INTEGRATIONS`, `TESTING-AND-OPS` |
| FastAPI / Flask + frontend | `ARCHITECTURE`, `DATA-MODEL`, `API-REFERENCE`, `AUTH`, `FRONTEND`, `TESTING-AND-OPS` |
| Library / SDK | `ARCHITECTURE`, `API-REFERENCE`, `TESTING-AND-OPS` |
| Generic | `ARCHITECTURE`, `DATA-MODEL` (if DB), `API-REFERENCE` (if routes), `TESTING-AND-OPS` |

Three docs are special — they get specialized templates (cross-cutting structure):
- `ARCHITECTURE.md` — always included
- `DATA-MODEL.md` — included if DB schema detected
- `API-REFERENCE.md` — included if routes / server actions detected

All other domains use the generic `MODULE-TEMPLATE.md` as their seed.

Present the proposed list and ask:
```
Proposed source-of-truth docs:

  ARCHITECTURE.md       (cross-cutting, always)
  DATA-MODEL.md         (DB schema detected)
  API-REFERENCE.md      (routes detected)
  AUTH-AND-ROLES.md     (per-domain)
  INTEGRATIONS.md       (external clients detected: Workday, Greenhouse, Resend)
  TESTING-AND-OPS.md    (per-domain)

Add, remove, or rename any? (press enter to accept)
```

Capture the final domain list. Each entry maps to one doc filename + (for non-cross-cutting docs) a domain title for the doc's heading.

### Step 5: Generate CLAUDE.md

Read `templates/CLAUDE.md`. Substitute placeholders from the discovery + Step 3 + Step 4a:

| Placeholder | Source |
|---|---|
| `[PROJECT_NAME]` | Target repo name (from `gh repo view` or remote URL) |
| `[PROJECT_DESCRIPTION]` | Mission from Step 3 |
| `[RISK_PROFILE]` | Risk profile from Step 3 |
| `[TEST_COMMAND]` | From Step 2 / Step 3 |
| `[MISSION]` | Same as `[PROJECT_DESCRIPTION]` for now |
| `[STACK_TABLE]` | Markdown table from stack discovery |
| `[ARCHITECTURE_TABLE]` | Table — one row per domain from Step 4a, with detected entry-point + SOT doc link |
| `[DATA_MODEL_BLOCK]` | Stub with link to `DATA-MODEL.md` and table count if detected; "No relational database detected — section omitted." otherwise |
| `[API_CONTRACTS_BLOCK]` | Stub with link to `API-REFERENCE.md` and route-mount summary if detected; "No HTTP API detected — section omitted." otherwise |
| `[REPO_LAYOUT_TREE]` | Tree view of top-level dirs with one-line comments |
| `[ENV_VARS_BLOCK]` | Env var names grouped by purpose |
| `[DEV_URLS_TABLE]` | Table of discovered services + ports |
| `[SOT_DOCS_TABLE]` | Table of generated SOT docs from Step 4a |

**Brownfield handling** — if `CLAUDE.md` exists, ask:

```
Found existing CLAUDE.md (227 lines). How should I handle it?

  (a) Replace entirely — back up the existing as CLAUDE.md.bak
  (b) Prepend structured sections — keep your existing project-specific
      content below the new headers (default, recommended)
  (c) Only prepend the coordination protocol bullet — minimal merge,
      leave the rest of your CLAUDE.md alone

Choose: (a) / (b) / (c) [default: b]
```

For (b), construct the merged file as:
- New header (project name, risk profile)
- CRITICAL RULES section (with coordination protocol bullet)
- SELF-HEALING RULES section
- Mission section
- Stack / Architecture / Data Model / API Contracts / Repo Layout / Env Vars / Dev URLs / SOT table
- Coordination Protocol summary
- A horizontal rule
- The full existing CLAUDE.md content below

For (c), just insert the single coordination protocol bullet at the top of the existing file as a brief block.

Present the result for user review before writing.

### Step 6: Generate source-of-truth scaffolding

For each domain from Step 4a, generate a stub doc.

**Cross-cutting docs (specialized templates):**

- `ARCHITECTURE.md` — copy `templates/source-of-truth/ARCHITECTURE.md`, substitute `[GENERATED_MODULE_TABLE]` with rows derived from `modules.yaml` + the domain list (mapping each module to the SOT doc that covers it).
- `DATA-MODEL.md` — copy `templates/source-of-truth/DATA-MODEL.md`. Substitute the schema source-of-truth path and migration directory if detected. Otherwise leave placeholders.
- `API-REFERENCE.md` — copy `templates/source-of-truth/API-REFERENCE.md`. Populate the Route Summary table with detected mounts. Server Actions / REST Endpoints / Client Hooks subsections remain stubs.

**Per-domain docs (generic template):**

For each remaining domain (e.g., `AUTH-AND-ROLES.md`, `INTEGRATIONS.md`, `TESTING-AND-OPS.md`):
- Copy `templates/source-of-truth/MODULE-TEMPLATE.md`
- Substitute `[DOMAIN_TITLE]` with a human-readable title (e.g., "Authentication & Authorization")
- Leave the rest as stub placeholders

**Index doc:**

- `README.md` — copy `templates/source-of-truth/README.md`. Substitute `[PROJECT_NAME]`. Replace `[GENERATED_DOC_TABLE]` with the actual table of generated docs.

**Brownfield handling** — if `docs/source-of-truth/` already exists, list what's there and ask:

```
Found existing source-of-truth docs:
  ARCHITECTURE.md       (104 lines)
  AUTH-AND-ROLES.md     (174 lines)
  DATA-MODEL.md         (715 lines)
  ...

How should I handle this?
  (a) Fill missing only — add stubs for docs NOT already present (default)
  (b) Skip — don't touch docs/source-of-truth/ at all
  (c) Overwrite all — replace existing docs with stubs (DESTRUCTIVE)

Choose: (a) / (b) / (c) [default: a]
```

Default (a) generates only the docs that don't exist yet.

### Step 7: Generate CODEOWNERS

If team members were provided:
1. Default reviewer (`*`) = full team (any one satisfies branch protection)
2. Coordination paths (`.coordination/`, `.claude/`, `.github/`, `CLAUDE.md`) = full team
3. Domain ownership rules left as commented-out examples

If team members were skipped, use the placeholder template from `templates/github/CODEOWNERS`.

### Step 8: Copy static templates

Read each file from `templates/` and write to the target repo:

| Source (relative to kit) | Destination (relative to target) |
|---|---|
| `templates/coordination/schema.yaml` | `.coordination/schema.yaml` |
| `templates/github/PULL_REQUEST_TEMPLATE.md` | `.github/PULL_REQUEST_TEMPLATE.md` |
| `templates/github/ISSUE_TEMPLATE/feature.yml` | `.github/ISSUE_TEMPLATE/feature.yml` |
| `templates/github/ISSUE_TEMPLATE/bug.yml` | `.github/ISSUE_TEMPLATE/bug.yml` |
| `templates/CLAUDE-TEMPLATE.md` | `docs/CLAUDE-TEMPLATE.md` (reference doc — preserved verbatim) |

**No workflow files are copied.** The kit is skills-only by design.

### Step 9: Copy all skills

```bash
cp -r .claude/skills/. <target>/.claude/skills/
```

This includes the init skill itself.

### Step 10: Write all generated files

Write the files generated in Steps 4–7 to the target repo:
- `<target>/.coordination/modules.yaml`
- `<target>/CLAUDE.md` (or merged variant per Step 5 choice)
- `<target>/.github/CODEOWNERS`
- `<target>/docs/source-of-truth/README.md` and each domain doc

### Step 11: Create branch and commit

1. Create branch:
   ```bash
   git -C <target> checkout -b chore/add-agent-ci-scaffolding
   ```
2. Stage by name (never `-A`):
   ```bash
   git -C <target> add .coordination/ \
     .github/PULL_REQUEST_TEMPLATE.md .github/ISSUE_TEMPLATE/ .github/CODEOWNERS \
     .claude/skills/ \
     docs/source-of-truth/ docs/CLAUDE-TEMPLATE.md \
     CLAUDE.md
   ```
3. Show `git status` and confirm: "Ready to commit. Proceed?"
4. Commit:
   ```bash
   git -C <target> commit -m "chore: bootstrap agent-ci + project scaffolding

   - CLAUDE.md with coordination protocol + stack/architecture/SOT context
   - docs/source-of-truth/ with index + per-domain stubs (verification pending)
   - docs/CLAUDE-TEMPLATE.md as the structural reference
   - .coordination/ with manifest schema and module map
   - .github/ with PR template, issue templates, and CODEOWNERS
   - .claude/skills/ with all six coordination skills

   Skills-only / advisory model — no GitHub Actions enforcement is
   installed. See CLAUDE.md for the three-skill flow."
   ```
5. Push and open draft PR:
   ```bash
   git -C <target> push -u origin chore/add-agent-ci-scaffolding
   gh pr create --repo <owner>/<repo> --title "chore: bootstrap agent-ci + project scaffolding" --draft --body "..."
   ```

PR body should mention: what's included (CLAUDE.md, SOT, coordination, .github), what's NOT included (no workflows — skills-only), and the pre-merge checklist (review CLAUDE.md, fill CODEOWNERS if deferred, configure branch protection, populate SOT stubs as you work).

### Step 12: Print post-setup checklist

```
✓ Draft PR open: <pr-url>

Manual steps remaining:

  [ ] 1. Configure branch protection on `main`
         Settings → Branches → Add rule → main
         Required: pull request before merging (≥1 approval),
                   require branches up to date, require linear history

  [ ] 2. Fill in .github/CODEOWNERS with real usernames
         (only if team members were deferred during init)

  [ ] 3. Review and finalize CLAUDE.md
         Especially: Mission, Critical Rules, Architectural Context, env vars

  [ ] 4. Populate docs/source-of-truth/ stubs as you touch each subsystem
         Each stub opens with a "Verification pending" marker — replace
         with "Verified against <source> on <date>" once reconciled
         against code.

  [ ] 5. Adjust .coordination/modules.yaml as repo structure evolves

The coordination skills are usable immediately — no external services
or secrets required.
```

## Expected output

- Draft PR open in the target repo on branch `chore/add-agent-ci-scaffolding`
- Tailored CLAUDE.md (project-context-rich, not generic)
- `docs/source-of-truth/` with stubs for each major domain + index README
- `docs/CLAUDE-TEMPLATE.md` reference doc
- Full coordination scaffolding (skills, schema, modules, CODEOWNERS, PR/issue templates)
- Printed post-setup checklist

## Example invocations

```
"init /Users/alex/projects/my-app"
"bootstrap the repo at ~/code/dashboard"
"set up agent-ci in /workspace/api-service"
```
