---
description: "Start a work session: create a new branch, switch to an existing one, or spin up a parallel git worktree so a second Claude session can run without touching this checkout. No manifest, no draft PR — those are deferred to create-pr. Run after coordination-check has cleared."
---

# Start Work Skill

Gets you on the right branch in one or two questions. Nothing else.

The branch manifest and draft PR are **deferred to `create-pr`** — this skill exists to remove friction at the *start* of work, when you don't yet know which files you'll touch. The kit used to write a manifest up-front, but in practice that just gates you on knowledge you don't have yet. Defer to PR time and `manifest-update` (called from `create-pr`) will fill in `files_touched` from the actual diff.

**Parallel sessions:** one worktree = one branch = one Claude session. Two sessions in the same checkout collide — one session's `git checkout` yanks the branch out from under the other. When another session is (or will be) active in this repo, take the worktree path below. It branches from `origin/main` directly and never touches this checkout.

## Trigger conditions

- User says "start work", "start-work", "new branch", "switch branch"
- User says "start work on issue N" or "pick up issue N"
- User says "new worktree", "parallel session", "start work in a worktree"
- Beginning of any coding session, after `coordination-check` has cleared

## Do not use when

- The user is resuming work on a branch they're already on (no action needed)
- The user wants to write an initial manifest before starting (rare — use `manifest-update` directly)

## Inputs

- **None required.** Branch name, type, checkout mode, and optional issue number are gathered interactively.
- The user may mention an issue number in their message (e.g. "start-work on issue 142") — capture it and pass to the slug as a prefix.
- The user may say "worktree" or "parallel" — capture it and skip the checkout-mode question (default to worktree).

## Workflow

### Step 1: New or existing?

Ask:
```
New branch or existing? (new / existing)
```

---

### If new

**Step 2a — Gather the slug.**

Ask for a short kebab-case slug describing the work (e.g. `fix-filter-bug`, `add-fabric-export`).

If the user mentioned an issue number in the original message, default the slug to `<issue>-<user-slug>` (e.g. `142-fix-filter-bug`). Otherwise just `<user-slug>`. Show the proposed final slug and confirm.

**Step 2b — Determine the branch prefix.**

Default to `pair/` — most sessions are human-driven Claude Code work. Only override if the user explicitly says "human only" or "no Claude" (use `human/`) or this skill was invoked from an @claude dispatch context (use `claude/`).

For `claude/` prefix, the branch name is `claude/<slug>` (no username). For `human/` and `pair/`, the branch name is `<prefix>/<username>/<slug>`.

Get the GitHub username:
```bash
gh api user --jq '.login'
```

Show the proposed branch name and confirm:
```
Branch: pair/rdrake/142-fix-filter-bug
Looks right? (yes / edit)
```

**Step 2c — Here or in a parallel worktree?**

Skip this question (default to `worktree`) if the user said "worktree" or "parallel" in the invocation. Otherwise check for siblings first:

```bash
git worktree list
```

Ask:
```
Work in this checkout, or in a parallel worktree? (here / worktree)

  here     — this checkout switches to the new branch. Fine when this is
             the only active session in this repo.
  worktree — a sibling directory gets its own checkout, so this checkout
             (and any session running in it) is untouched. Use when
             another Claude session is active here.
```

If `git worktree list` showed existing sibling worktrees, list them in the prompt so the user knows what's already running.

---

**If here — Step 2d: Sync main and branch.**

```bash
git fetch origin main
git checkout main
git pull --ff-only origin main
```

If `pull --ff-only` fails (local main has diverged), stop and tell the user. Do not auto-resolve.

```bash
git checkout -b <branch-name>
```

Confirm:
```
✓ On branch <branch-name>. Ready to work.

The manifest will be created automatically when you run `create-pr`.
If you want it sooner (so teammates can see your in-progress files
via coordination-check Pass 2), run `manifest-update` after your
first commit.
```

---

**If worktree — Step 2e: Create the worktree.**

```bash
git fetch origin main
REPO=$(basename "$(git rev-parse --show-toplevel)")
git worktree add "../$REPO-<slug>" -b <branch-name> origin/main
```

Notes on why this shape:
- **Branches from `origin/main`, not local `main`** — no session ever needs to check out the main checkout's branch to start work, so parallel sessions can't contend over it.
- **`git worktree add -b`, not `claude --worktree`** — the native flag names its branch `worktree-<name>`, which breaks the `pair/<user>/<slug>` naming contract. Creating the worktree manually keeps the contract; the native flag is fine for throwaway experiments that won't become PRs.
- **Sibling directory** (`../<repo>-<slug>`) — easy to `cd` into and visible in the file manager, unlike nested `.claude/worktrees/` paths.

**Copy gitignored env files.** A worktree is a fresh checkout — `.env` files don't come along, and `.worktreeinclude` is only processed automatically for worktrees Claude Code itself creates. Apply it manually: if the repo root has a `.worktreeinclude`, copy each listed file that exists (and is gitignored) from this checkout into the worktree at the same relative path. If there is no `.worktreeinclude`, check for `.env` / `.env.local` and ask before copying.

Confirm:
```
✓ Worktree created: ../<repo>-<slug>  (branch <branch-name>, from origin/main)
✓ Copied env files: <list, or "none found">

Next steps — in a NEW terminal:

  cd ../<repo>-<slug>
  <install command — worktrees share .git but not node_modules/.venv,
   e.g. npm install / pnpm install / poetry install>
  claude

Then in that session: run `coordination-check` (its [LOCAL] pass will see
this and any other sibling worktrees) and start working. The manifest is
created automatically by `create-pr`. If several parallel sessions will
overlap in time, consider running `manifest-update` early and filling in
`intended_scope` so the other sessions' coordination-check sees your lane.

Rules of thumb for parallel sessions: 2–3 is the sweet spot (review
capacity is the real limit), each session owns a directory or layer, and
nobody touches lockfiles / migrations / shared interfaces unless the task
explicitly owns them.
```

Do **not** `cd` this session into the new worktree — the whole point is that the new directory belongs to a *different* session.

---

### If existing

**Step 3a — List recent branches.**

```bash
git branch -a --sort=-committerdate | head -20
```

Ask: `Which branch?`

**Step 3b — Check it out.**

```bash
git checkout <branch>
git pull --ff-only origin <branch> 2>/dev/null || true
```

The `|| true` is intentional — the branch may not have an upstream yet, and that's fine.

**If checkout fails because the branch is checked out in another worktree** (git refuses with `already used by worktree at <path>`), don't force it. Report where it lives and offer the choice:
```
Branch <branch> is already checked out in <path> — another session may
be using it. Options:
  (a) switch to that directory instead (cd <path>)
  (b) pick a different branch
```

Confirm: `✓ On branch <branch>. Ready to work.`

---

## What this skill does not do

- Does not write a `.coordination/<branch>.yaml` manifest. That happens in `create-pr` (or run `manifest-update` explicitly if you want it sooner).
- Does not open a draft PR. That happens in `create-pr`.
- Does not run `coordination-check`. Run that yourself before calling this skill (and again inside a new worktree — the `[LOCAL]` pass is checkout-specific).
- Does not remove worktrees. `create-pr` reminds you after the PR is up; `git worktree remove <path>` from the main checkout does it.

## Example invocations

```
"start work"
"start-work on issue 142"
"new branch"
"switch branch"
"start work, slug add-export-feature"
"start work on issue 87 in a parallel worktree"
"new worktree for the auth refactor"
```
