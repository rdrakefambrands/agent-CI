# The Coordination System

This document specifies the coordination subsystem — the mechanism that prevents two developers (human or agent) from unknowingly working on overlapping code. It consists of three parts: a **manifest file** that each branch carries, a **coordination-check skill** that runs at session start, and **GitHub Actions** that validate and refresh manifests automatically.

## Design goals

The system must answer one question quickly and reliably: *has anything changed, or is anything currently changing, that affects what I'm about to do?*

Three sources of "changes" can affect intended work:

1. Merged commits that aren't in the local clone yet (recently-closed PRs).
2. Open PRs from other people whose work might collide.
3. Branch drift — the current branch has fallen behind main far enough that conflicts are already latent.

A complete answer checks all three. Missing any one leaves a class of surprise at merge time.

## The manifest file

### Location and naming

Each active feature branch carries a manifest at `.coordination/<branch-name>.yaml`. The filename matches the branch name with slashes replaced by hyphens — `pair/jamie/142-export-feature` becomes `.coordination/pair-jamie-142-export-feature.yaml`.

The manifest lives in the repo, committed to the branch. It travels with rebases. When the PR merges (squash-merge), the manifest file is deleted as part of the merge commit, or archived to `.coordination/archive/` if you want historical data. Deletion is simpler; archival is useful for metrics.

### Schema

```yaml
# Required fields
issue: 142                          # GitHub issue number
branch: pair/jamie/142-export-feature
author: jamie                       # GitHub username
mode: pair                          # solo-agent | pair | human
status: active                      # active | draft | review | merging

# Files and modules this work touches
files_touched:
  - src/api/export.ts
  - src/api/export.test.ts
  - src/models/export_job.ts
modules_touched:
  - api/export
  - models

# Metadata
description: |
  Adding async export endpoint for large result sets.
  Introduces new export_job table and background worker hookup.
started: 2026-04-22T09:00:00Z
last_updated: 2026-04-22T14:30:00Z

# Optional fields
coordination_priority: normal       # normal | refactor (refactor means "expected
                                    # to touch broadly, please coordinate around me")
blocked_by: []                      # Other branch names or PR numbers this depends on
notes: |                            # Free-form notes for teammates
  Will need a DB migration. Sam, this touches your area briefly.
```

### Validation

The schema is enforced by a JSON Schema file at `.coordination/schema.yaml` and checked by the manifest-enforcement workflow on every PR. Invalid manifests fail the check with a specific message; they don't block merge, but they do post a visible comment on the PR.

### What's mechanical vs. what's hand-edited

**Mechanical (maintained by skills and workflows):** `files_touched`, `last_updated`, `status` transitions.

**Hand-edited at branch creation:** `issue`, `branch`, `author`, `mode`, `description`, `modules_touched`.

**Hand-edited during work, optional:** `coordination_priority`, `blocked_by`, `notes`.

## The coordination-check skill

### Purpose

Run at the start of any coding session. Answers: "Given the files I intend to touch, is there anything I should know about?"

### Skill structure

The skill lives at `.claude/skills/coordination-check/SKILL.md`. Its trigger is broad — any session-start intent where files or modules are mentioned. It can also be invoked explicitly.

### Input

The skill takes a list of intended file paths or module names. These come from one of:

- The assigned issue's "Touched files or modules" field.
- Explicit user input: "I'm about to work on the export endpoint and its tests."
- The current working directory or recent `git status` if the session is resuming.

If no intended files are known, the skill runs all three passes with a wildcard and reports everything happening, as a situational awareness snapshot.

### The three passes

#### Pass 1: Merged commits you don't have yet

This is the "someone merged a PR two hours ago that touches your files" case.

```bash
git fetch origin main
# If on main:
git log HEAD..origin/main --name-only --pretty=format:"%H %an %s"
# If on a feature branch:
MERGE_BASE=$(git merge-base HEAD origin/main)
git log $MERGE_BASE..origin/main --name-only --pretty=format:"%H %an %s"
```

Intersect the changed files with the intended files. For each intersection, note the commit SHA, author, and message. These are reported as `[MERGED]` findings with the recommended action: `git pull` (or rebase onto main if on a feature branch).

#### Pass 2: Open PRs from others

This is the "someone else is currently working on a conflicting area" case.

```bash
# List open, non-draft PRs
gh pr list --state open --json number,title,headRefName,author,isDraft \
  --jq '.[] | select(.isDraft == false)'
```

For each open PR, fetch its manifest:

```bash
gh api "repos/:owner/:repo/contents/.coordination/$(manifest-filename-from-branch $BRANCH)?ref=$BRANCH"
```

Parse `files_touched` and `modules_touched`. Intersect with intended files and modules. Report intersections as `[ACTIVE]` findings with the PR number, author, and recommended action.

If a PR has `coordination_priority: refactor`, highlight it specifically: the user needs to decide whether to proceed and accept the merge cost, or defer their work until the refactor lands.

#### Pass 3: Branch drift (feature branches only)

This is the "your branch has silently fallen behind main and conflicts are already baked in" case.

```bash
git fetch origin main
MERGE_BASE=$(git merge-base HEAD origin/main)
COMMITS_BEHIND=$(git rev-list --count $MERGE_BASE..origin/main)
git diff --name-only $MERGE_BASE origin/main
```

If the branch is more than (say) 10 commits behind, or if any of the missing commits touch files already modified on the current branch, report as `[DRIFT]` with the recommended action: rebase onto origin/main.

### Output format

Structured, three-state, with clear recommended actions:

```
Collision check for: src/api/export.ts, src/models/export_job.ts

[MERGED] src/api/export.ts was modified by commit a3f9c2b (jamie, 2h ago):
         "feat: add streaming export support (#157)"
         You do not have this change locally.
         → Recommended: git pull origin main

[ACTIVE] PR #161 (sam, open, draft=false) touches src/models/export_job.ts.
         Manifest description: "Adding indexes to export_job table."
         → Recommended: coordinate with sam before proceeding

[DRIFT]  Your branch is 14 commits behind origin/main.
         3 of those commits touch files on your branch.
         → Recommended: git rebase origin/main

Summary: 2 merged-conflict risks, 1 active overlap, branch drift present.
Proceed with caution or resolve findings above before writing code.
```

The user decides what to do. The skill never auto-pulls, auto-rebases, or auto-aborts. Surfacing the information is the whole value; resolving is a human judgment.

## Race conditions and how we close them

### The simultaneous-start race

Two devs run `coordination-check` within seconds of each other, both see "clean," both start work on overlapping files.

**Mitigation:** make opening a draft PR with a manifest the *first* step of new work, before any coding. The moment the branch exists with a manifest, the other dev's next check sees you. The window shrinks from hours to the time between `git push -u origin <branch>` and the next `coordination-check` run.

This is enforced by a norm plus a `start-work` skill (see `03-claude-md-and-skills.md`) that bundles: create branch → write initial manifest → push → open draft PR, as a single workflow.

### The stale-manifest case

A dev opened a branch yesterday with one set of files, and during today's work has drifted into different files. Their manifest says they're touching `api/export.ts` but they've now also started editing `api/import.ts`. Other devs' coordination checks don't know about the new file.

**Mitigation:** the manifest-refresh GitHub Action runs on every push and auto-updates `files_touched` from the actual diff against main. As long as the dev pushes regularly (which they should, for CI to run), the manifest stays current without manual effort. See `04-github-actions.md` for the workflow.

### The forgotten-manifest case

A dev creates a branch and skips the manifest entirely.

**Mitigation:** the manifest-enforcement workflow runs on PR open and checks that a manifest file exists for the branch. If missing, it posts a comment with instructions and fails the check (informationally, not blocking merge). The `create-pr` skill won't open a PR without a manifest. Between these two, missing manifests are caught before causing coordination blindness.

## What the system does not protect against

**Semantic conflicts where two people edit different files but their changes interact.** If Jamie adds a field to a shared interface and Sam removes a related function from a different file, file-level collision detection won't catch it. CI tests catch this; the coordination system doesn't try.

**Collisions on parts of files rather than whole files.** Two people can safely edit the same file if they're in different functions. The manifest could support `regions_touched` at finer granularity, but the default is file-level, which over-reports rather than under-reports. That's the right failure mode — a false-positive conversation is cheaper than a missed collision.

**Work that happens without running the check.** This is a discipline problem, not a tooling problem. CLAUDE.md makes it expected; the draft-PR-first pattern makes skipping it painful; the monthly retro surfaces skipping as a pattern if it happens. Beyond that, trust.

**Rapid-fire merges during Phase 1.** Until branches are consistently short-lived and manifests are consistently accurate, expect false positives and false negatives. Budget the first two weeks for the team to build the habits; the system becomes reliable as the inputs become reliable.

## The skills involved, at a glance

Three skills form the coordination machinery. They're specified in detail in [`03-claude-md-and-skills.md`](./03-claude-md-and-skills.md); this is just the summary:

**`coordination-check`** — runs the three-pass check. Invoked at session start and whenever the user changes their intended scope.

**`manifest-update`** — reads the current diff against main, updates `files_touched` and `last_updated` in the manifest, commits the change. Invoked before push and before marking PR ready for review.

**`start-work`** — bundles the "new branch" workflow: create branch, write initial manifest, initial commit, push, open draft PR. Invoked once at the start of any new piece of work, after the coordination check has cleared.

## Bootstrap sequence

To introduce this system to an existing repo:

1. Create `.coordination/` directory at repo root.
2. Add `.coordination/schema.yaml` with the manifest JSON Schema.
3. Add `.coordination/modules.yaml` mapping path globs to module names (used by `coordination-check` to derive `modules_touched` from file paths).
4. Add the manifest-enforcement and manifest-refresh GitHub Actions workflows (see `04-github-actions.md`).
5. Add the three skills to `.claude/skills/`.
6. Update root `CLAUDE.md` with the coordination protocol section (see `03-claude-md-and-skills.md`).
7. Existing open branches get retrofitted manifests as a one-time task — a script can scaffold initial manifests from `git log main..<branch> --name-only` for each active branch.

Budget half a day for the bootstrap. The skills are the bulk of the work; the rest is file creation.
