# Agent-CI Kit

A small bootstrapper + a canonical home for six coordination skills, shared across the repos that use them. **Skills-only, advisory, no GitHub Actions enforcement.**

## What this kit gives you

Run `init` against any target repo and you get:

- **6 coordination skills** in `.claude/skills/` — `coordination-check`, `start-work`, `create-pr`, `manifest-update`, `claim-issue`, plus a copy of `init` itself
- **`.coordination/schema.yaml`** + **`.coordination/modules.yaml`** — manifest schema and a path-to-module map customized to the repo's directory layout
- **`CLAUDE.md`** — repo-root team contract, with the coordination protocol prepended (or written from scratch if there's no existing file)
- **`.github/`** — PR template, issue templates, and a `CODEOWNERS` skeleton ready for real usernames

That's it. No GitHub Actions, no enforcement workflows, no Claude API integration.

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

- **`coordination-check`** — three passes before you write code: `[MERGED]` (commits on origin/main touching your intended files), `[ACTIVE]` (open PRs whose manifests overlap), `[DRIFT]` (your branch behind main with file overlap). Surfaces info; never auto-pulls.
- **`start-work`** — one question: new branch or existing? Creates or switches; doesn't write a manifest, doesn't open a PR. Both deferred to `create-pr`.
- **`create-pr`** — auto-commits dangling work, runs `manifest-update` (creating the manifest if missing), checks rebase, gathers description in one prompt, opens or marks the PR ready.

### Branch naming

Three prefixes:
- `pair/<github-username>/<slug>` — driving a Claude Code session (most common)
- `human/<github-username>/<slug>` — writing code directly, no Claude in the diff
- `claude/<slug>` — reserved for a future GitHub-Action-created branch (not currently wired)

Issue number prefix in the slug is optional. `pair/rdrake/142-fix-foo` and `pair/rdrake/fix-foo` are both valid.

### The manifest

Every branch that goes through `create-pr` gets a manifest at `.coordination/<branch-with-slashes-to-dashes>.yaml`. The manifest declares `files_touched` (auto-computed from `git diff origin/main`) and `modules_touched` (derived via `modules.yaml`). Other teammates' `coordination-check` reads these to surface overlap.

Manifests are written by skills, not by hand. Nothing enforces their presence — it's a social contract.

---

## What this kit deliberately does NOT do

- **No GitHub Actions enforcement.** No manifest validator, no auto-refresher, no collision dashboard, no Claude review/dispatch. The two repos this kit was built for both tried CI workflows and removed them — they added more bugs than value. Coordination is a social contract.
- **No autonomy gating.** There's no "review-only / assisted / agentic" posture in CLAUDE.md anymore. Everyone using this kit is driving Claude Code sessions locally. If you want Claude-on-GitHub, wire it yourself.
- **No methodology docs.** This README is the methodology. No 5-part rollout plan, no week-by-week checklists. The kit is small enough to read in one sitting.

If a concrete failure mode someday demands CI enforcement — say, manifests routinely going stale or someone repeatedly pushing without a manifest — add the specific workflow that solves the specific problem. Don't add the workflow because the methodology says so.

---

## Skills in this kit

| Skill | Purpose |
|---|---|
| `init` | Bootstrap a target repo with everything below |
| `coordination-check` | Three-pass collision check before writing code |
| `start-work` | Create or switch to a branch — one question |
| `manifest-update` | Refresh `.coordination/<branch>.yaml` (auto-creates if missing) |
| `create-pr` | Commit + manifest + rebase check + open PR |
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
