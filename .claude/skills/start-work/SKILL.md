---
description: "Start a new piece of work: creates the correctly-named feature branch, writes the initial coordination manifest, commits it, pushes to origin, and opens a draft PR. Run this after coordination-check has cleared and you're ready to begin a new issue."
---

# Start Work Skill

The atomic new-branch workflow. Bundles every step that must happen before coding starts so nothing gets skipped: branch creation, manifest, draft PR. Once this completes, you are visible to other teammates' coordination checks.

Run this after `coordination-check` has cleared. Never create branches manually when working under this system.

## Trigger conditions

- User says "start work on issue #N", "start-work", "begin issue N"
- User says "create a branch for issue N" or "pick up issue N"
- After running `claim-issue` and `coordination-check` for an issue

## Do not use when

- Resuming work on an existing branch (just pull, rebase, and continue)
- The user has already pushed a branch and needs to add a manifest (use `manifest-update` and open the draft PR manually)

## Inputs

- **Issue number** (required): the GitHub issue number being worked
- **Branch type** (required): `human`, `pair`, or `claude`
  - `human`: developer writing code directly
  - `pair`: developer driving a Claude Code session
  - `claude`: GitHub Action created the branch from @claude dispatch
- **Slug** (required): short kebab-case description, e.g., `fix-timezone-bug`
- **Expected files and modules** (optional): from the issue's "Touched files" field; can be approximate

## Workflow

### Step 1: Verify the issue

```bash
gh issue view <issue-number> --json number,title,assignees,labels,body
```

Check:
- The issue exists
- It has an assignee (the current user, or confirm if unassigned)
- It has an autonomy label (`agent:solo`, `agent:pair`, or `agent:none`)
- It has a domain label (`area:*`)

If the issue is unassigned, ask: "Issue #N is unassigned. Assign it to you before starting? (yes / no)"

Show the issue title and acceptance criteria. Ask: "Starting work on: '[title]'. Confirm? (yes / no)"

### Step 2: Derive branch name

Build the branch name from the inputs:
- `human/<git-username>/<issue>-<slug>` for `human` type
- `pair/<git-username>/<issue>-<slug>` for `pair` type
- `claude/<issue>-<slug>` for `claude` type

Get the current git username:
```bash
git config user.name | tr '[:upper:]' '[:lower:]' | tr ' ' '-'
```

Or use the GitHub username:
```bash
gh api user --jq '.login'
```

Example result: `pair/rdrake/142-fix-export-timeout`

Show the branch name and confirm before creating.

### Step 3: Create the branch

Ensure the local main is current first:
```bash
git fetch origin main
git checkout main
git pull origin main
```

Create and check out the new branch:
```bash
git checkout -b <branch-name>
```

### Step 4: Write the initial manifest

Derive the manifest filename by replacing `/` with `-` in the branch name, plus `.yaml`.

Get the current UTC timestamp:
```bash
date -u +"%Y-%m-%dT%H:%M:%SZ"
```

Write `.coordination/<manifest-filename>.yaml`:

```yaml
issue: <issue-number>
branch: <branch-name>
author: <github-username>
mode: <human|pair|solo-agent>
status: draft

files_touched:
<list of expected files, or [] if unknown>

modules_touched:
<list of expected modules, or [] if unknown>

description: |
  <one or two sentences summarizing what this branch does, from the issue title>

started: <timestamp>
last_updated: <timestamp>

coordination_priority: normal
blocked_by: []
notes: ""
```

For `mode`: use `solo-agent` when branch type is `claude`, otherwise match the branch type.

If expected files were provided, populate `files_touched`. If not, leave as `[]` with a note that `manifest-update` will fill them in after first commit.

### Step 5: Commit the manifest

```bash
git add .coordination/<manifest-filename>.yaml
git commit -m "chore: add branch manifest for #<issue-number>"
```

### Step 6: Push the branch

```bash
git push -u origin <branch-name>
```

### Step 7: Open a draft PR

```bash
gh pr create \
  --title "<issue-title>" \
  --draft \
  --body "$(cat <<'EOF'
Closes #<issue-number>

## Autonomy mode
- [ ] Solo agent (Claude opened this PR from @claude dispatch)
- [x] Pair (human driving Claude Code session)  ← adjust as needed
- [ ] Human only

## Summary
_To be filled in as work progresses._

## Test evidence
_To be filled in before requesting review._

## Review focus
_What should the reviewer look at most carefully?_

## Risk
_Anything uncertain or worth flagging?_

## Manifest
`.coordination/<manifest-filename>.yaml`
EOF
)"
```

Adjust the autonomy mode checkbox based on the branch type (`human`, `pair`, or `claude`).

### Step 8: Confirm and summarize

Print a summary:

```
✓ Branch created:  <branch-name>
✓ Manifest written: .coordination/<manifest-filename>.yaml
✓ Draft PR open:   <pr-url>

You are now visible to your teammates' coordination checks.

Next steps:
  1. Write code
  2. Run `manifest-update` before each push
  3. When ready for review, run `create-pr` to mark the PR ready and finalize the description
```

## Example invocations

```
"start work on issue 142"
"start-work issue 156, pair mode, slug add-export-feature"
"begin issue 178 as a human branch"
```
