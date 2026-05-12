# CLAUDE.md — [PROJECT_NAME]

> **Risk profile:** [RISK_PROFILE]

[PROJECT_DESCRIPTION]

---

## CRITICAL RULES

- **ALWAYS run the coordination protocol before writing code.** Session start: `coordination-check`. New work: `claim-issue` → `coordination-check` → `start-work`. Before review: `create-pr`. Never push without `.coordination/<branch>.yaml` (created automatically by `create-pr`).
- **ALWAYS run `[TEST_COMMAND]` before claiming a change is done.** Include test evidence in the PR.
- **NEVER commit directly to `main`. NEVER merge your own PR without explicit team approval.** All work goes through a PR with at least one non-author approval.
- **NEVER commit secrets, API keys, or credentials.** `.env.local` is gitignored — keep it that way.
- **NEVER `git add -A` or `git add .`.** Stage files by name. Skills already follow this.
- **NEVER create `-v2`, `-copy`, or `-new` file variants.** Edit existing files.
- **[ADD PROJECT-SPECIFIC RULE]**

---

## SELF-HEALING RULES

**IMPORTANT — Documentation Maintenance:**
- When code, schema, or API changes are made, you MUST update the affected source-of-truth document(s) in `docs/source-of-truth/` before considering the task complete.
- When a new endpoint, table, or component is added, update the relevant source-of-truth doc AND this file's summary counts.
- When removing or renaming code, update all references in source-of-truth docs.

**IMPORTANT — Anti-Pattern Capture:**
- When the user corrects your behavior or flags something as wrong/undesirable, you MUST add a specific rule to the "Critical Rules" or "Learned Anti-Patterns" section of this file to prevent recurrence.
- Format: `- **NEVER** [specific bad behavior]. Instead, [correct approach].`

---

## Mission

[MISSION]

---

## Stack

[STACK_TABLE]

---

## Architecture

[ARCHITECTURE_TABLE]

**Critical architectural context:**
- [ADD 2-3 BULLETS OF CONTEXT CLAUDE CAN'T INFER FROM CODE]

---

## Data Model

[DATA_MODEL_BLOCK]

---

## API Contracts

[API_CONTRACTS_BLOCK]

---

## Repo Layout

```
[REPO_LAYOUT_TREE]
```

---

## Environment Variables

```bash
[ENV_VARS_BLOCK]
```

---

## Dev URLs

[DEV_URLS_TABLE]

---

## Source of Truth Documentation

These docs are the canonical reference for each subsystem. Claude MUST read the relevant doc before modifying a subsystem, and MUST update it after.

[SOT_DOCS_TABLE]

For the full set of conventions on how to maintain these docs (verification status, source-grounding, no duplication), see [`docs/source-of-truth/README.md`](docs/source-of-truth/README.md).

---

## Coordination Protocol (agent-ci)

Three skills, in this order:

```
coordination-check → start-work → [write code] → create-pr
```

`manifest-update` and `claim-issue` exist but are optional.

- **`coordination-check`** — three-pass collision check before writing code
- **`start-work`** — create or check out a branch (no manifest yet, deferred to `create-pr`)
- **`create-pr`** — auto-commit, manifest-update, rebase check, open or mark PR ready

Branch naming: `pair/<user>/<slug>`, `human/<user>/<slug>`, or `claude/<slug>`. Issue number in slug is optional.

Full reference: [`docs/CLAUDE-TEMPLATE.md`](docs/CLAUDE-TEMPLATE.md) for the structural reference, [the agent-ci kit](https://github.com/rdrakefambrands/agent-CI) for the methodology.

---

## Agent Instructions

- **Search before create** — always search for existing files before creating new ones
- **Read before modify** — read the relevant source-of-truth doc before modifying a subsystem
- **Update after modify** — update the relevant source-of-truth doc after modifying a subsystem
- **Stage by name** — never `git add -A`; the skills already follow this
- **[ADD PROJECT-SPECIFIC RULE]**

### Learned Anti-Patterns

> Add entries here when Claude does something wrong. Format: NEVER [bad thing]. Instead, [correct thing].

- *(populate as the project evolves)*

<!-- Directory-scoped CLAUDE.md files can be added at any subdirectory.
     They are loaded in addition to this file when Claude is working in that directory.
     Common candidates: frontend/CLAUDE.md, backend/CLAUDE.md, infra/CLAUDE.md -->
