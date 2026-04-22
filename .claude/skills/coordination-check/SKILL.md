---
description: "Run a three-pass coordination check before starting a coding session. Checks for merged commits not yet pulled that affect intended files, open PRs from teammates that overlap intended files, and branch drift behind main. Outputs [MERGED], [ACTIVE], and [DRIFT] findings with recommended actions."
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

- **Intended files or modules**: list of file paths or module names the user plans to work on
- If not provided, run all three passes with a wildcard and report everything active (situational awareness mode)

## Workflow

### Preparation

Determine the intended files. If the user provided them explicitly, use those. If not, ask:
"What files or modules are you planning to work on? (Or say 'all' for a full snapshot.)"

Derive the current branch name:
```bash
git rev-parse --abbrev-ref HEAD
```

Note whether we're on `main` or a feature branch — this affects Pass 3.

---

### Pass 1: Merged commits not yet pulled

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
git log $MERGE_BASE..origin/main --name-only --pretty=format:"%H %an %ar %s"
```

Parse the output. For each commit, collect the list of changed files. Intersect with the intended files list.

For each intersection, record:
- Commit SHA (short)
- Author name
- Time ago
- Commit subject
- Which intended files it touched

Report each as a `[MERGED]` finding.

---

### Pass 2: Open PRs from other authors

Detect open PRs whose manifests overlap the intended files.

List open PRs, excluding drafts authored by the current user:
```bash
gh pr list --state open --json number,title,headRefName,author,isDraft \
  | jq '.[] | select(.isDraft == false)'
```

For each open PR, derive the manifest filename by replacing `/` with `-` in the branch name and appending `.yaml`:
```bash
# Example: pair/jamie/142-export-feature → pair-jamie-142-export-feature.yaml
MANIFEST_FILE=".coordination/$(echo $BRANCH | tr '/' '-').yaml"
```

Fetch the manifest from the PR's head ref:
```bash
gh api "repos/{owner}/{repo}/contents/$MANIFEST_FILE?ref=$BRANCH_NAME" \
  --jq '.content' | base64 -d
```

If the manifest doesn't exist for that PR, note it as "no manifest — unable to check" and continue.

Parse `files_touched` and `modules_touched` from the manifest. Intersect with intended files and modules.

For each intersection, record:
- PR number and title
- Author
- Draft status
- Which intended files overlap
- `coordination_priority` (if `refactor`, flag prominently)
- `notes` field from the manifest (if present)

Report each as an `[ACTIVE]` finding.

If a PR has `coordination_priority: refactor`, prepend a bold warning:
`⚠ REFACTOR IN PROGRESS — this PR is marked as broad-scope. Coordinate before proceeding.`

---

### Pass 3: Branch drift (feature branches only)

Skip this pass if currently on `main`.

Detect how far behind `origin/main` the current branch is, and whether the missing commits touch files already modified on this branch.

```bash
git fetch origin main
MERGE_BASE=$(git merge-base HEAD origin/main)
COMMITS_BEHIND=$(git rev-list --count $MERGE_BASE..origin/main)
```

Get the files changed by the missing commits:
```bash
git diff --name-only $MERGE_BASE origin/main
```

Get the files changed on the current branch:
```bash
git diff --name-only $MERGE_BASE HEAD
```

Intersect the two sets.

Report as `[DRIFT]` if:
- The branch is more than 10 commits behind, OR
- Any missing commits touch files already modified on this branch

---

### Output format

Always produce structured output in this exact format:

```
Coordination check — <list of intended files or "all files">

[MERGED] <file> was modified in commit <sha> (<author>, <time ago>):
         "<commit subject>"
         → Recommended: git pull (or git rebase origin/main if on a feature branch)

[ACTIVE] PR #<number> (<author>, open) touches <file>.
         "<PR title>"
         Manifest note: "<notes field if present>"
         → Recommended: coordinate with <author> before proceeding

[DRIFT]  Branch is <N> commits behind origin/main.
         <M> of those commits touch files on your branch: <file list>
         → Recommended: git rebase origin/main

---
Summary: <N> merged-conflict risk(s), <N> active overlap(s), <drift present / branch current>
```

If nothing is found across all three passes:
```
Coordination check — <files>

✓ No merged conflicts, no active overlaps, branch current.
Safe to proceed.
```

### Important constraints

- Never auto-pull, auto-rebase, or auto-abort. Surface the information only. The user decides what to do.
- Never modify any files during this check.
- If `gh` commands fail due to auth, report it and suggest `gh auth status`.
- If a manifest is malformed or missing for an open PR, note it rather than skipping silently.

## Example invocations

```
"check for collisions on src/api/export.ts and src/models/export_job.ts"
"run coordination-check before I start"
"is anyone else working on the auth middleware?"
"give me a full snapshot of what's active"
```
