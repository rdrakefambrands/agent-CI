# Agent-CI Kit

A small bootstrapper + a canonical home for six coordination skills, shared across the repos that use them. **Advisory coordination (skills) + an autonomous agent pipeline (GitHub Actions): issues are triaged and routed to a coding agent or a planning agent.**

## What this kit gives you

Run `init` against any target repo and you get a full development scaffolding:

**1. Project-context CLAUDE.md** — auto-populated from discovery:
- Stack table (versions detected from `package.json` / `pyproject.toml` / `go.mod`)
- Architecture table (one row per major domain, linked to its source-of-truth doc)
- Repo layout, environment variables, dev URLs
- Critical rules with the coordination protocol distilled to a single bullet
- Self-healing rules (documentation maintenance, anti-pattern capture)

**2. Source-of-truth scaffolding** at `docs/source-of-truth/`:
- `README.md` — index of canonical docs + rules + verification status
- `ARCHITECTURE.md` — system layers, module boundaries (populated from `modules.yaml`)
- `DATA-MODEL.md` (if a DB schema is detected) — enums, tables, migrations, schema drift
- `API-REFERENCE.md` (if routes are detected) — route summary, server actions, REST, client hooks
- One per-domain stub (e.g., `AUTH-AND-ROLES.md`, `INTEGRATIONS.md`) generated from a generic template
- All stubs marked `Verification pending — populate from code`

**3. Coordination system** at `.coordination/` + `.claude/skills/`:
- Manifest schema and a path-to-module map customized to the repo's directory layout
- All six coordination skills (`coordination-check`, `start-work`, `create-pr`, `manifest-update`, `claim-issue`, `init`)
- Worktree plumbing for parallel sessions: `.worktreeinclude` (populated from discovered env files) + `.claude/worktrees/` gitignored

**4. GitHub plumbing** at `.github/`:
- PR template, feature/bug issue templates, CODEOWNERS skeleton

**5. Autonomous agent pipeline** at `.github/workflows/`:
- `agent-triage.yml` — a cheap model classifies every issue and applies one routing label
- `agent-autofix.yml` — a coding agent branches, implements, runs checks, and opens a PR
- `agent-plan.yml` — a planning agent appends a draft plan + open questions when a human decision is needed
- Toolchain in `agent-autofix.yml` is substituted to the detected stack during init

**6. Structural reference** at `docs/CLAUDE-TEMPLATE.md`:
- A guidance-annotated copy of the CLAUDE.md template so future structural extensions have a reference

The pipeline needs the [Claude GitHub app](https://github.com/apps/claude) installed and an `ANTHROPIC_API_KEY` repo secret — that's the only external dependency. **Brownfield-safe:** existing `CLAUDE.md` is preserved (you choose merge strategy), existing `docs/source-of-truth/` is preserved (fill-missing by default), and existing `agent-*.yml` workflows are never overwritten.

## Quick start

**Prerequisites:**
- [Claude Code](https://claude.ai/code) installed and authenticated
- [`gh` CLI](https://cli.github.com/) installed and authenticated (`gh auth status`)
- `git` configured

**Bootstrap a repo:**

```bash
git clone <this-repo-url>
cd agent-CI
claude  # open Claude Code in this directory
```

Then in Claude Code:
```
init /path/to/your/target-repo
```

The `init` skill discovers the repo's structure, asks a couple of questions, generates customized files, and opens a draft PR in the target repo. Nothing is committed until you confirm.

After `init` runs, the target repo has everything it needs. Team members working in that repo don't need this kit — the skills travel with the repo.

---

## The coordination model

### Three-skill flow

```
coordination-check → start-work → [write code] → create-pr
```

That's the whole required path. `manifest-update` and `claim-issue` exist but are optional.

- **`coordination-check`** — four passes before you write code: `[MERGED]` (commits on origin/main touching your intended files), `[ACTIVE]` (open PRs whose manifests overlap), `[LOCAL]` (sibling git worktrees on this machine whose branches — including uncommitted work — overlap), `[DRIFT]` (your branch behind main with file overlap). Surfaces info; never auto-pulls.
- **`start-work`** — new branch, existing branch, or a parallel worktree for a second concurrent session. Creates or switches; doesn't write a manifest, doesn't open a PR. Both deferred to `create-pr`.
- **`create-pr`** — auto-commits dangling work, runs `manifest-update` (creating the manifest if missing), runs the project's checks (advisory — reports failures, you decide), checks rebase, gathers description in one prompt, opens or marks the PR ready. From a worktree, reminds you to remove it once the PR merges.

### Branch naming

Three prefixes:
- `pair/<github-username>/<slug>` — driving a Claude Code session (most common)
- `human/<github-username>/<slug>` — writing code directly, no Claude in the diff
- `claude/<slug>` — created by the GitHub-Action agents; the auto-fix worker uses `claude/issue-<n>`

Issue number prefix in the slug is optional. `pair/rdrake/142-fix-foo` and `pair/rdrake/fix-foo` are both valid.

### The manifest

Every branch that goes through `create-pr` gets a manifest at `.coordination/<branch-with-slashes-to-dashes>.yaml`. The manifest declares `files_touched` (auto-computed from `git diff origin/main`) and `modules_touched` (derived via `modules.yaml`). Other teammates' `coordination-check` reads these to surface overlap.

Manifests are written by skills, not by hand. Nothing enforces their presence — it's a social contract.

One field is the exception: `intended_scope` is hand-declared (path globs the branch intends to own). It exists for parallel local sessions — declare your lane before your first commit and every other session's `coordination-check` sees it.

### Parallel sessions (git worktrees)

Running two agents in one checkout doesn't work — one session's `git checkout` yanks the branch out from under the other, and both end up tangled across feature branches. Worktrees fix this at the git layer: each session gets its own working directory and branch, all sharing one repository.

The rules the kit bakes in:

- **One worktree = one branch = one Claude session.** `start-work` offers a worktree whenever a second session is needed; it branches from `origin/main` into a sibling directory (`../<repo>-<slug>`) without ever touching your main checkout — so starting parallel work can't collide with a running session.
- **`git worktree add -b`, not `claude --worktree`, for real work.** The native flag names branches `worktree-<name>`, which breaks the `pair/<user>/<slug>` contract. The skill keeps the naming; the native flag stays great for throwaway experiments.
- **`coordination-check` runs inside each worktree.** Its `[LOCAL]` pass enumerates sibling worktrees and diffs their branches — including uncommitted changes — so parallel sessions on one machine see each other *before* any PR exists. This closes the visibility gap that manifests (PR-time) can't cover.
- **Each session owns a directory or layer, not an idea.** Lockfiles, migrations, and shared interfaces are off-limits to a parallel session unless the task explicitly owns them. Declare the lane via `intended_scope` when sessions overlap in time.
- **`.worktreeinclude` makes worktrees usable.** A fresh worktree has no `.env` — this file (installed by `init`, populated from discovered env files) lists which gitignored files get copied in. Each worktree also needs its own dependency install and dev-server port.
- **2–3 parallel sessions is the sweet spot; ~5 is the laptop ceiling.** Past that you're bottlenecked on disk, RAM, and — mostly — your own review capacity. Merge one branch at a time; remove worktrees after merge (`create-pr` reminds you).

---

## The agent pipeline

Coordination is advisory; **issue handling is autonomous.** Every issue event runs a cheap triage pass that routes by label to one of two workers.

```
issue opened/edited/assigned/labeled
        │
        ▼
  agent-triage.yml   Haiku, read + label only. Applies exactly one of:
        │            agent:auto-fix  |  agent:needs-input
   ┌────┴───────────────────────────┐
   ▼                                ▼
agent-autofix.yml              agent-plan.yml
Opus 4.8. branch claude/issue-N, Opus 4.8. append draft plan +
implement, run checks, open PR, open questions to the issue,
request review (assignee→author). tag the owner. NO code.
Can self-escalate to needs-input.
```

**Why this shape**

- **Triage is a separate cheap pass.** Classification runs on every issue event with a small model and label-only tools. The expensive coding agent only spawns once routing is decided, so per-issue spend stays predictable.
- **Routing via labels, not direct dispatch.** The label is the contract. A human overrides at any time by changing it (flip `agent:needs-input` back to `agent:auto-fix` after answering, or add `agent:hold` to take an issue off the agents). The full contract lives in the target's `CLAUDE.md`. The flip is also the intended plan→execute handoff: the plan agent's questions get answered on the issue, then a *fresh* auto-fix run implements from the finalized plan without the deliberation context (the spec-worker split).
- **Reviewer = assignee, else author.** The auto-fix PR requests review from the assigned user, falling back to the issue creator.
- **Auto-fix can self-escalate.** If the coding agent discovers mid-task that the issue needs a decision, it stops, comments, and re-labels to `agent:needs-input` rather than shipping a guess.

**Setup:** install the [Claude GitHub app](https://github.com/apps/claude) (or run `/install-github-app`) and add an `ANTHROPIC_API_KEY` repo secret. The `agent:*` labels self-create on the first triage run. Cost knobs (`--model`, `--max-turns`, `timeout-minutes`, `concurrency`) are documented inline in each workflow.

**Prompt-injection caveat:** the official action is not hardened against prompt injection, and issue/PR text is untrusted. Mitigations baked in: minimal `allowed_tools` per job, no secret/workflow access, and a guardrails section in `CLAUDE.md`. On fork-exposed repos, also require approval for external contributors and don't run the auto-fix job on `pull_request` from forks.

---

## What this kit deliberately does NOT do

- **No coordination *enforcement*.** No manifest validator, no auto-refresher, no collision dashboard. The two repos this kit was built for both tried coordination-gating CI and removed it — it added more bugs than value. Coordination stays a social contract (skills). The agent pipeline is a different thing: it *does* work (issue → PR), it doesn't *gate* human work.
- **No PR-review agent (yet).** The auto-fix worker opens a PR and requests human review; nothing auto-reviews or auto-merges it. Parallel worktrees multiply open PRs, so the pressure is real — the kit's answer is on the authoring side: the target CLAUDE.md tells sessions to run `/code-review` before `create-pr` on nontrivial diffs, and `create-pr` runs the project's checks before opening. If that's not enough for your repo, add a comment-only review workflow there — it still shouldn't auto-merge.
- **No methodology docs.** This README is the methodology. No 5-part rollout plan, no week-by-week checklists. The kit is small enough to read in one sitting.

If a concrete failure mode someday demands coordination enforcement — say, manifests routinely going stale or someone repeatedly pushing without one — add the specific workflow that solves the specific problem. Don't add the workflow because the methodology says so.

---

## Skills in this kit

| Skill | Purpose |
|---|---|
| `init` | Bootstrap a target repo with everything below |
| `coordination-check` | Four-pass collision check (incl. sibling worktrees) before writing code |
| `start-work` | Create or switch to a branch, or spin up a parallel worktree |
| `manifest-update` | Refresh `.coordination/<branch>.yaml` (auto-creates if missing) |
| `create-pr` | Commit + manifest + checks + rebase check + open PR (+ worktree cleanup reminder) |
| `claim-issue` | Assign a GitHub issue and verify acceptance criteria are clear |

All skills are stateless — they read git and the filesystem at invocation time, not from conversation context. Clear context between sessions freely.

---

## Updating the kit

Changes here propagate to new `init` runs. Repos already bootstrapped need to be updated manually (re-copy `.claude/skills/` from this kit, or cherry-pick specific skill changes).

Standard git workflow applies inside this repo: branch, commit, PR. No `.coordination/` manifests are kept here — that's only for target repos.

When evolving a skill:
1. Make the change here, test against a real target repo
2. PR the change in this kit
3. Once merged, propagate to consuming repos as needed
