---
description: "Create or update the current branch's coordination manifest (.coordination/<branch-with-slashes-to-dashes>.yaml) with the actual set of files changed relative to main. Creates the manifest automatically if it doesn't exist. Run before pushing if you want mid-session visibility, or let create-pr call it for you."
---

# Manifest Update Skill

Keeps the branch manifest accurate and creates one if it doesn't yet exist. Never halts on a missing manifest.

Called automatically as Step 2 of `create-pr`, so most users don't invoke it directly. Two exceptions: mid-session, if you want teammates' `coordination-check` Pass 2 to see your in-progress files before you open a PR, run this after your first commit; and at the start of a parallel-worktree session, run it and hand-fill `intended_scope` so sibling sessions' coordination-check sees your lane before any commits exist.

## Trigger conditions

- Invoked as a step inside `create-pr`
- User says "update the manifest", "refresh the manifest", "run manifest-update"
- User explicitly wants mid-session visibility before pushing

## Do not use when

- On the `main` branch (manifests only exist for feature branches)

## Workflow

### Step 1: Identify the manifest

Get the current branch name:
```bash
git rev-parse --abbrev-ref HEAD
```

**Derive the manifest filename by replacing `/` with `-` and appending `.yaml`.** This is mandatory — branch names contain slashes that cannot appear as path segments in `.coordination/`.

Examples:
- `pair/rdrake/142-fix-filter-bug` → `.coordination/pair-rdrake-142-fix-filter-bug.yaml`
- `claude/156-backfill` → `.coordination/claude-156-backfill.yaml`
- `human/jamie/export-csv` → `.coordination/human-jamie-export-csv.yaml`

```bash
BRANCH=$(git rev-parse --abbrev-ref HEAD)
MANIFEST_FILE=".coordination/$(echo "$BRANCH" | tr '/' '-').yaml"
```

### Step 2: Compute the current diff

```bash
git fetch origin main
git diff origin/main --name-only
```

**Exclude `.coordination/` files** from the result — a manifest should not list itself.

```bash
git diff origin/main --name-only | grep -v '^\.coordination/' > /tmp/files_touched.txt
```

If the diff is empty (no files changed yet beyond ignored paths), note it and continue — an empty `files_touched: []` is valid for a brand-new branch.

### Step 3: Derive modules_touched

Read `.coordination/modules.yaml` (if it exists). For each file in the diff, find the first matching pattern (order matters — more-specific patterns come first in `modules.yaml`). Collect the unique set of matched module names.

**If `modules.yaml` doesn't exist, skip this step** and leave `modules_touched` empty or unchanged. Do not error.

### Step 4: Create or update the manifest

Get the current UTC timestamp:
```bash
NOW=$(date -u +"%Y-%m-%dT%H:%M:%SZ")
```

Get the GitHub username:
```bash
AUTHOR=$(gh api user --jq '.login')
```

**If the manifest exists:** read it, update only `files_touched`, `modules_touched`, and `last_updated`. Preserve all other fields exactly as they are — do not reorder or reformat.

**If the manifest does not exist:** create it with minimal fields derived from the current branch state:

```yaml
branch: <branch-name>
author: <author>
mode: <inferred from branch prefix: pair / human / solo-agent>
status: active
files_touched: <list from Step 2, or [] if empty>
modules_touched: <list from Step 3, or []>
description: ""
started: <NOW>
last_updated: <NOW>
coordination_priority: normal
blocked_by: []
notes: ""
```

Mode inference from branch prefix:
- `pair/...` → `mode: pair`
- `human/...` → `mode: human`
- `claude/...` → `mode: solo-agent`

The `issue` field is **optional**. Only include it if the branch slug starts with a number followed by `-` (e.g. `pair/rdrake/142-fix-foo` → `issue: 142`).

When auto-creating, tell the user:
```
No manifest found — created one from the current diff.
You can fill in `description` and `notes` later if useful.
```

### Step 5: Commit

```bash
git add "$MANIFEST_FILE"
git commit -m "chore: update manifest"
```

If `create-pr` called this skill, return — the parent flow handles the next steps. Otherwise tell the user:
```
✓ Manifest updated and committed. Push when ready.
```

## What this skill does not do

- Does not push to origin (caller's responsibility)
- Does not open or modify a PR
- Does not change `status`, `mode`, `author`, `issue`, `description`, `intended_scope`, `coordination_priority`, `blocked_by`, or `notes` once they're set — those are hand-maintained
- Does not validate against `.coordination/schema.yaml` — nothing does; the kit deliberately ships no coordination-enforcement workflows. The schema documents the contract.

## Example invocations

```
"update the manifest before I push"
"refresh the manifest"
"run manifest-update"
```
