---
description: "Finalize a branch and open (or mark ready) a pull request. Runs manifest-update, verifies the branch is rebased on main, checks that CI has been run, generates the full PR description from the team template, and transitions the draft PR to ready-for-review."
---

# Create PR Skill

Transitions work from "in progress" to "ready for review." Handles all the pre-PR steps so nothing gets forgotten: manifest refresh, rebase check, CI verification, and a complete PR description.

## Trigger conditions

- User says "create a PR", "open a PR", "mark the PR ready", "run create-pr"
- User says the branch is done and ready for review
- After completing a piece of work and running tests

## Do not use when

- Work is not done yet (use `start-work` and keep the branch as draft)
- The PR is already open and ready — this would reopen it as draft unnecessarily

## Workflow

### Step 1: Run manifest-update

Invoke the `manifest-update` skill to refresh `files_touched` and `last_updated`. Do not skip this even if the manifest looks current.

If manifest-update fails or the manifest is missing, stop and resolve that first.

### Step 2: Verify rebase on main

```bash
git fetch origin main
MERGE_BASE=$(git merge-base HEAD origin/main)
COMMITS_BEHIND=$(git rev-list --count $MERGE_BASE..origin/main)
```

If `COMMITS_BEHIND > 0`:
```
The branch is <N> commits behind origin/main.
Recommended: git rebase origin/main

Rebase now? (yes / no / skip-for-now)
```

If the user says yes, run:
```bash
git rebase origin/main
```

If conflicts occur, stop and report them. Do not auto-resolve.

### Step 3: Verify CI has run

Check if CI is passing:
```bash
gh pr checks
```

If the PR has failing checks, report them:
```
CI is not fully passing:
  ✗ <check-name>: <status>

Proceed anyway? (yes / no)
```

If CI hasn't run yet (no checks present), note it: "No CI checks have run yet. Make sure to push first."

### Step 4: Gather PR description content

Ask the user for the parts of the PR description that can't be derived mechanically. Present as a single prompt:

```
Almost ready. Fill in the following (you can answer in one message):

1. Summary of changes (2-5 sentences: what changed and why)

2. Test evidence (what did you run, what passed?)
   Example: "Ran npm test — all 47 tests pass. Manually verified the export
   flow with a 50k-row dataset."

3. Review focus (what should the reviewer look at most carefully?)
   Example: "The timeout logic in export.ts line 82 — I'm not certain
   about the retry interval."

4. Risk (anything uncertain, side effects, or worth flagging?)
   Example: "This adds a DB migration. First deploy will take ~30 seconds."
   Or: "None."
```

Wait for the user's response.

### Step 5: Generate the PR description

Get the PR's linked issue and current branch info:
```bash
gh pr view --json number,title,headRefName,body
```

Read the manifest to get `mode`, `issue`, and the manifest filename.

Build the complete PR body:

```markdown
Closes #<issue>

## Autonomy mode
- [<x if solo-agent>] Solo agent (Claude opened this PR from @claude dispatch)
- [<x if pair>] Pair (human driving Claude Code session)
- [<x if human>] Human only

## Summary
<summary from user>

## Test evidence
<test evidence from user>

## Review focus
<review focus from user>

## Risk
<risk from user>

## Manifest
`.coordination/<manifest-filename>.yaml`
```

Show the full body to the user for review. Ask: "PR description looks right? (yes / edit)"

### Step 6: Update the PR and mark ready

If the PR already exists as a draft:
```bash
gh pr edit --body "<full-body>"
gh pr ready
```

If the PR doesn't exist yet:
```bash
gh pr create \
  --title "<branch-title-or-issue-title>" \
  --body "<full-body>"
```

### Step 7: Confirm

Print a summary:

```
✓ Manifest updated
✓ Branch current with main
✓ PR ready for review: <pr-url>

The right reviewer has been auto-requested via CODEOWNERS.
```

## Example invocations

```
"create a PR for this branch"
"mark the PR ready"
"I'm done — open the PR"
"run create-pr"
```
