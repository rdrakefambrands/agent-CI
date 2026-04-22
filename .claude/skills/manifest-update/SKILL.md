---
description: "Update the current branch's coordination manifest (.coordination/<branch>.yaml) with the actual set of files changed relative to main. Updates files_touched and last_updated, then commits the change. Run before pushing and before marking a draft PR ready for review."
---

# Manifest Update Skill

Keeps the branch manifest accurate by syncing `files_touched` with the real diff against main. Run before every push and before transitioning a draft PR to ready-for-review.

## Trigger conditions

- User says "update the manifest", "refresh the manifest", "run manifest-update"
- About to run `git push` (run this first)
- About to mark a draft PR as ready for review
- Explicitly invoked before `create-pr`

## Do not use when

- On the `main` branch (there is no manifest for main)
- The branch has no commits yet beyond the manifest (nothing to update)

## Workflow

### Step 1: Identify the manifest

Get the current branch name:
```bash
git rev-parse --abbrev-ref HEAD
```

Derive the manifest filename by replacing `/` with `-` in the branch name:
```
pair/jamie/142-export-feature → pair-jamie-142-export-feature.yaml
```

Manifest path: `.coordination/<derived-filename>.yaml`

If the manifest doesn't exist, stop and say:
"No manifest found at `.coordination/<filename>.yaml`. Use the `start-work` skill to create the branch and manifest together, or create the manifest manually using the schema at `.coordination/schema.yaml`."

### Step 2: Compute the current diff

Get all files changed on this branch relative to main:
```bash
git diff origin/main --name-only
```

Filter out coordination infrastructure from the file list:
- Exclude `.coordination/` files (manifest updates shouldn't list themselves)

If the diff is empty (no files changed beyond the manifest), note it and ask if the user wants to continue anyway.

### Step 3: Derive modules_touched

Read `.coordination/modules.yaml` to map file paths to module names.

For each file in the diff, find the first matching pattern in `modules.yaml`. Collect the unique set of matched module names.

If `modules.yaml` doesn't exist, skip this step and leave `modules_touched` unchanged.

### Step 4: Read the current manifest

Read `.coordination/<filename>.yaml`. Preserve all existing fields — only update `files_touched`, `modules_touched`, and `last_updated`.

### Step 5: Write the updated manifest

Update the manifest with:
- `files_touched`: the list from Step 2
- `modules_touched`: the set from Step 3 (if modules.yaml exists)
- `last_updated`: current UTC timestamp in ISO 8601 format (`2026-04-22T14:30:00Z`)

Write the file back. Do not reformat or reorder other fields.

### Step 6: Show the diff and confirm

Show what changed in the manifest:
```bash
git diff .coordination/<filename>.yaml
```

If `files_touched` changed significantly (more than 3 additions/removals), note it:
"Manifest now includes <N> files (was <M>). The additions are: <list>"

Ask: "Commit this manifest update? (yes / no)"

### Step 7: Commit

```bash
git add .coordination/<filename>.yaml
git commit -m "chore: update manifest"
```

Report: "Manifest updated and committed. Ready to push."

### What this skill does not do

- Does not push to origin (that's the user's next step)
- Does not open or update the PR
- Does not validate the manifest against the schema (that's the manifest-enforcement workflow's job)
- Does not change `status`, `mode`, `author`, `issue`, or `description` — those are hand-maintained

## Example invocations

```
"update the manifest before I push"
"refresh the manifest"
"run manifest-update"
```
