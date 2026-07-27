---
description: "Run a coordination check before starting a coding session. Four passes: [MERGED] commits on origin/main that touch intended files, [ACTIVE] open PRs whose manifests overlap intended files, [LOCAL] sibling git worktrees on this machine whose branches touch intended files, [DRIFT] commits on origin/main that touch files already changed on this branch. Surfaces information only — never auto-pulls or auto-rebases."
---

# Coordination Check Skill

Answers one question before any coding begins: *has anything changed, or is anything currently changing, that affects the files I'm about to touch?*

Run this at the start of every session, every time you change your intended scope, or any time you want a situational awareness snapshot.

## Trigger conditions

- Start of any coding session where files or modules are mentioned
- User says "check for collisions", "run coordination-check", "is it safe to start on X"
- User mentions they're about to work on specific files or a feature area
- Resuming work after being away from a branch

## Do not use when

- User is asking about git history or blame (that's just `git log`)
- User wants to check their own PR status (use `gh pr status`)

## Inputs

- **Intended files or modules** (optional): list of file paths or module names the user plans to work on
- If not provided, run all four passes in **situational awareness mode** — report everything found across the repo

## Reliability of each pass

Be honest with the user about what this skill can and can't see:

| Pass | Source | Reliability |
|------|--------|------------|
| `[MERGED]` | `git log origin/main` | **Fully reliable** — what's merged is merged |
| `[ACTIVE]` | manifests on open PRs | **Partial coverage** — only branches that have run `create-pr` have a manifest. In-progress branches without a PR yet are invisible. Verbal coordination fills the gap. |
| `[LOCAL]` | `git worktree list` + live diffs | **Fully reliable for this machine only** — sees every sibling worktree including uncommitted work, even pre-PR. Parallel sessions on *other* machines are invisible (Pass 2 covers them once they open a PR). |
| `[DRIFT]` | `git diff` against `origin/main` | **Fully reliable** — directly compares your branch to remote main |

State this distinction in the output so the user knows when to trust the all-clear vs when to ask the team verbally.

## Workflow

### Preparation

Determine the intended files. If the user provided them, use those. If not, ask:
```
What files or modules are you planning to work on?
(Or say "all" / "snapshot" for a full situational awareness pass.)
```

Determine the current branch:
```bash
BRANCH=$(git rev-parse --abbrev-ref HEAD)
```

Whether on `main` or a feature branch affects Pass 4 (skip Pass 4 on main).

---

### Pass 1 — `[MERGED]` *(fully reliable)*

Detect commits on `origin/main` that touch the intended files but aren't in the local clone.

```bash
git fetch origin main
```

If on `main`:
```bash
git log HEAD..origin/main --name-only --pretty=format:"%H %an %ar %s"
```

If on a feature branch:
```bash
MERGE_BASE=$(git merge-base HEAD origin/main)
git log "$MERGE_BASE..origin/main" --name-only --pretty=format:"%H %an %ar %s"
```

Parse the output. For each commit, collect changed files. Intersect with the intended file list. (In situational awareness mode, include all commits.)

For each finding, record:
- Commit SHA (short)
- Author
- Time ago
- Commit subject
- Which intended files it touched

---

### Pass 2 — `[ACTIVE]` *(partial coverage — manifests only exist after create-pr runs)*

Detect open PRs whose manifests overlap the intended files.

List open non-draft PRs (exclude the current user's own PRs):
```bash
gh pr list --state open --json number,title,headRefName,author,isDraft \
  | jq '.[] | select(.isDraft == false and .author.login != "'"$(gh api user --jq .login)"'")'
```

For each open PR, derive the manifest filename by replacing `/` with `-` in the branch name:
```bash
MANIFEST_FILE=".coordination/$(echo "$BRANCH" | tr '/' '-').yaml"
```

Fetch the manifest from the PR's head ref:
```bash
gh api "repos/{owner}/{repo}/contents/$MANIFEST_FILE?ref=$BRANCH" \
  --jq '.content' | base64 -d
```

If the manifest doesn't exist for that PR, note it: `PR #N (author): no manifest — unable to check`. Continue.

Parse `files_touched` and `modules_touched` from the manifest. Intersect with intended files/modules.

For each finding, record:
- PR number and title
- Author
- Which intended files overlap
- `coordination_priority` (if `refactor`, flag prominently — see below)
- `notes` field from the manifest, if present

**If a PR has `coordination_priority: refactor`**, prepend a bold warning to its `[ACTIVE]` line:
```
⚠ REFACTOR IN PROGRESS — PR #N is marked as broad-scope. Coordinate with <author> before proceeding.
```

---

### Pass 3 — `[LOCAL]` *(fully reliable for this machine — sibling worktrees)*

Detect other git worktrees on this machine whose branches touch the intended files. This is the only pass that sees a parallel Claude session *before* it opens a PR — worktrees share one repository, so a sibling's branch and even its uncommitted changes are directly inspectable.

```bash
git worktree list --porcelain
```

If the current checkout is the only worktree, note `✓ No sibling worktrees` and move on.

For each worktree **other than the current one**, collect two file sets:

1. **Committed work** — refs are shared across worktrees, so this runs from anywhere:
   ```bash
   git diff --name-only "$(git merge-base <branch> origin/main)" <branch>
   ```
2. **Uncommitted work** — staged, unstaged, and untracked files in that worktree:
   ```bash
   git -C <worktree-path> status --porcelain | awk '{print $NF}'
   ```

Union the two sets, exclude `.coordination/` files, and intersect with the intended files. (In situational awareness mode, report each worktree's full set.)

For each finding, record:
- Worktree path and branch
- Which intended files overlap
- Whether the overlap includes **uncommitted** changes (flag it — that session is likely mid-edit right now)

If a sibling worktree's branch is `main` or detached, report it but skip the diff (nothing to compare).

---

### Pass 4 — `[DRIFT]` *(fully reliable — feature branches only)*

Skip if currently on `main`.

```bash
git fetch origin main
MERGE_BASE=$(git merge-base HEAD origin/main)
COMMITS_BEHIND=$(git rev-list --count "$MERGE_BASE..origin/main")
```

Get the files changed by the missing commits:
```bash
git diff --name-only "$MERGE_BASE" origin/main > /tmp/missing-files.txt
```

Get the files changed on the current branch:
```bash
git diff --name-only "$MERGE_BASE" HEAD > /tmp/branch-files.txt
```

Intersect the two sets.

**Report as `[DRIFT]` if either is true:**
- The branch is more than **10 commits behind** `origin/main`
- Any missing commits touch files **already modified on this branch** (direct overlap, regardless of count)

If neither, branch is "current enough" — note as `✓ Branch current` and move on.

---

### Output format

```
Coordination check — <files, or "situational awareness">

[MERGED] (fully reliable)
  <file> — commit <sha> by <author>, <time ago>
  "<commit subject>"
  → Recommended: git pull origin main (on main) or git rebase origin/main (on feature branch)

[ACTIVE] (partial coverage — manifests only exist for branches that have run create-pr)
  PR #<n> by <author>: <title>
  Overlaps on: <file list>
  Manifest note: "<notes field, if present>"
  → Recommended: coordinate with <author> before proceeding

  ⚠ REFACTOR IN PROGRESS — PR #M (<author>) is marked as broad-scope. Coordinate before proceeding.

[LOCAL] (fully reliable on this machine)
  Worktree <path> (branch <branch>)
  Overlaps on: <file list> (includes uncommitted changes)
  → Recommended: another session on this machine is on these files right
    now — check what it's doing (or wait for its PR) before touching them

[DRIFT] (fully reliable)
  Branch is <N> commits behind origin/main.
  <M> of those commits touch files on your branch: <file list>
  → Recommended: git rebase origin/main

---
Summary:
  <N> merged-conflict risk(s) — pull or rebase to incorporate
  <N> active overlap(s) — verbal coordination needed
  <N> local worktree overlap(s) — a parallel session on this machine is on these files
  Drift: <none | N commits behind, M overlapping>

Reminder: Pass 2 sees only PR manifests. Teammates with in-progress
branches that haven't run create-pr yet are invisible to this check —
except parallel sessions on THIS machine, which Pass 3 sees directly.
Ask in chat if you're touching a hot area.
```

If all passes are clean:
```
Coordination check — <files>

✓ No merged conflicts on your intended files
✓ No active PR overlaps (Pass 2 partial — only sees branches with manifests)
✓ No sibling worktree overlaps (this machine)
✓ Branch current with main

Safe to proceed.
```

---

### Important constraints

- **Never auto-pull, auto-rebase, or auto-abort.** Surface information only. The user decides what to do.
- **Never modify any files** during this check.
- If `gh` commands fail due to auth, report it and suggest `gh auth status`.
- If a manifest is malformed or missing for an open PR, note it explicitly rather than skipping silently.
- If the user is on `main`, Pass 4 is skipped and the output should say so.
- Pass 3 reads sibling worktrees' state but must **never write into them** — no fetch, checkout, or file changes in another session's directory.

## Example invocations

```
"check for collisions on src/api/export.ts and src/models/export_job.ts"
"run coordination-check before I start"
"is anyone else working on the auth middleware?"
"give me a full snapshot of what's active"
"coordination check — situational awareness"
```

## Project-specific extensions (optional)

Some teams add a **Pass 4 — post-merge deployment verification** that runs after a merge to `main` lands. The pattern:

1. Inspect the latest run of the project's deploy workflow (e.g. `gh run list --workflow=deploy.yml`)
2. Classify: `[DEPLOY-RUNNING]`, `[DEPLOY-OK]`, `[DEPLOY-FAILED]`
3. Detect concurrent-merge race conditions (multiple commits to `main` within a short window, multiple deploy runs overlapping) → `[DEPLOY-RACE]`
4. Only declare the merge complete if the deploy succeeded and no race was detected

This is project-specific (deploy workflow name, race window, success criteria all vary). Implement it in a per-repo override of this skill if needed — don't add it to the kit version.
