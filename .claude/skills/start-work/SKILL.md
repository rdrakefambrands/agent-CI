---
description: "Start a work session: ask whether to create a new branch or switch to an existing one, then create or check out. No manifest, no draft PR — those are deferred to create-pr. Run after coordination-check has cleared."
---

# Start Work Skill

Gets you on the right branch in one question. Nothing else.

The branch manifest and draft PR are **deferred to `create-pr`** — this skill exists to remove friction at the *start* of work, when you don't yet know which files you'll touch. The kit used to write a manifest up-front, but in practice that just gates you on knowledge you don't have yet. Defer to PR time and `manifest-update` (called from `create-pr`) will fill in `files_touched` from the actual diff.

## Trigger conditions

- User says "start work", "start-work", "new branch", "switch branch"
- User says "start work on issue N" or "pick up issue N"
- Beginning of any coding session, after `coordination-check` has cleared

## Do not use when

- The user is resuming work on a branch they're already on (no action needed)
- The user wants to write an initial manifest before starting (rare — use `manifest-update` directly)

## Inputs

- **None required.** Branch name, type, and optional issue number are gathered interactively.
- The user may mention an issue number in their message (e.g. "start-work on issue 142") — capture it and pass to the slug as a prefix.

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

**Step 2c — Ensure local main is current.**

```bash
git fetch origin main
git checkout main
git pull --ff-only origin main
```

If `pull --ff-only` fails (local main has diverged), stop and tell the user. Do not auto-resolve.

**Step 2d — Create and check out the branch.**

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

Confirm: `✓ On branch <branch>. Ready to work.`

---

## What this skill does not do

- Does not write a `.coordination/<branch>.yaml` manifest. That happens in `create-pr` (or run `manifest-update` explicitly if you want it sooner).
- Does not open a draft PR. That happens in `create-pr`.
- Does not run `coordination-check`. Run that yourself before calling this skill.

## Example invocations

```
"start work"
"start-work on issue 142"
"new branch"
"switch branch"
"start work, slug add-export-feature"
```
