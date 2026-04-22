# GitHub Actions and Repository Configuration

This document covers the automation layer: the GitHub Actions workflows that enforce the protocol at the server, plus the branch protection, CODEOWNERS, and secret configuration that support them.

## Required workflows

Five workflows make up the full system. Three are essential; two are optional enhancements.

### 1. Auto-review on PR (essential, Phase 1)

**File:** `.github/workflows/claude-review.yml`

**Purpose.** On every PR open or update, run Claude as a reviewer. Post findings as a PR comment. Informational — does not block merge.

**Trigger.** `pull_request: [opened, synchronize, reopened]`.

**Sketch.**

```yaml
name: Claude PR Review
on:
  pull_request:
    types: [opened, synchronize, reopened]
    paths-ignore:
      - '*.md'
      - 'docs/**'
      - '.coordination/**'

jobs:
  review:
    runs-on: ubuntu-latest
    permissions:
      pull-requests: write
      contents: read
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
      - uses: anthropics/claude-code-action@v1
        with:
          anthropic_api_key: ${{ secrets.ANTHROPIC_API_KEY }}
          prompt: "/review"
```

**Phase 1 note.** Start with `pull-requests: write` for comments only, no `contents: write`. Claude can comment but cannot push changes. After two weeks of trust-building, decide whether to expand.

### 2. @claude dispatch (essential, Phase 2)

**File:** `.github/workflows/claude-dispatch.yml`

**Purpose.** When someone mentions `@claude` in an issue or PR comment, hand off the task to Claude. For issues, Claude creates a branch and opens a draft PR. For PR comments, Claude applies requested changes to the existing branch.

**Trigger.** `issue_comment: [created]`, `pull_request_review_comment: [created]`.

**Sketch.**

```yaml
name: Claude Dispatch
on:
  issue_comment:
    types: [created]
  pull_request_review_comment:
    types: [created]

jobs:
  claude:
    if: contains(github.event.comment.body, '@claude')
    runs-on: ubuntu-latest
    permissions:
      contents: write
      pull-requests: write
      issues: write
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0
      - uses: anthropics/claude-code-action@v1
        with:
          anthropic_api_key: ${{ secrets.ANTHROPIC_API_KEY }}
```

**Phase 2 note.** Limit the paths where `@claude` can write via a `paths` filter or a prompt instruction. Start with docs or internal tooling; expand based on merge-without-edits data.

### 3. Manifest enforcement (essential, Phase 2)

**File:** `.github/workflows/manifest-enforcement.yml`

**Purpose.** On every PR, verify the branch has a valid manifest at `.coordination/<branch>.yaml` matching the schema and reflecting the actual diff.

**Trigger.** `pull_request: [opened, synchronize, reopened]`.

**Logic.**

1. Derive manifest filename from branch name (replace slashes with hyphens).
2. Check that the file exists. If missing, post a comment with the `start-work` skill instructions. Fail the check (informationally).
3. Validate YAML against the schema at `.coordination/schema.yaml`. If invalid, post details. Fail the check.
4. Compare `files_touched` against the actual diff (`git diff origin/main --name-only`). If mismatch beyond a tolerance (say, manifest missing more than 2 files the diff has), post a comment suggesting `manifest-update`. Do not fail the check — manifests drift between pushes and this is expected.

The workflow posts structured comments so Claude's auto-review and human reviewers can see the manifest state at a glance.

### 4. Manifest refresh (essential, Phase 2)

**File:** `.github/workflows/manifest-refresh.yml`

**Purpose.** On every push to a non-main branch, auto-update `files_touched` and `last_updated` in the manifest. Commit the update back to the branch via a bot account.

**Trigger.** `push` on any branch other than `main`.

**Logic.**

1. Check that a manifest exists. If not, do nothing (manifest-enforcement will catch this separately).
2. Compute `git diff origin/main --name-only`.
3. Update the manifest's `files_touched` and `last_updated` fields.
4. Commit with message `chore: refresh manifest [skip ci]` to avoid re-triggering workflows.
5. Push to the same branch.

**Note on `[skip ci]`.** Include it in the commit message so the manifest refresh doesn't cause an infinite loop of refreshes. This means CI won't re-run on the refresh commit itself, which is correct.

**Bot account.** Use a dedicated GitHub App or machine user for the commit. Don't use a human's credentials, and don't use the default `GITHUB_TOKEN` if you want the commit to trigger downstream workflows (it can't, by design).

### 5. Collision dashboard (optional, Phase 3)

**File:** `.github/workflows/collision-dashboard.yml`

**Purpose.** On a schedule (every 15 minutes), read all open PR manifests, detect file-level overlaps, and post a summary to Slack or update a pinned GitHub issue titled "Active Collision Map."

**Trigger.** `schedule: cron: '*/15 * * * *'` plus `workflow_dispatch` for manual runs.

**Logic.**

1. List open, non-draft PRs.
2. For each, fetch the manifest from the head ref.
3. Build a map of file → list of PRs touching it.
4. For any file touched by 2+ PRs, emit a collision entry.
5. Post or update the dashboard.

This is the passive awareness layer. It replaces the Obsidian collision map idea at a fraction of the maintenance cost. Optional because the active `coordination-check` skill catches collisions at session start; the dashboard is for people who want passive awareness without running a session.

## Branch protection rules

Configure on `main` via the GitHub UI (Settings → Branches → Branch protection rules). Document the intended state here so it's versionable:

- **Require a pull request before merging:** enabled.
- **Require approvals:** 1, non-author.
- **Dismiss stale approvals when new commits are pushed:** enabled.
- **Require review from Code Owners:** enabled.
- **Require status checks to pass:**
  - Your CI test suite.
  - Lint/typecheck.
  - Manifest enforcement.
  - (Auto-review is informational and should *not* be required.)
- **Require branches to be up to date before merging:** enabled.
- **Require linear history:** enabled (supports squash-merge discipline).
- **Do not allow bypassing the above settings:** enabled. No bypass, not even for repo admins.
- **Restrict who can push to matching branches:** empty. No one pushes directly to main.

## CODEOWNERS

**File:** `.github/CODEOWNERS`

Purpose: auto-request reviews from the right teammate based on what's changing.

**Starter template.**

```
# Default reviewer for anything not otherwise matched
*                                   @alex

# Frontend
/frontend/                          @jamie
/src/components/                    @jamie

# Backend API
/backend/                           @sam
/src/api/                           @sam

# Data models (shared responsibility)
/src/models/                        @sam @jamie

# Infrastructure and CI config
/.github/                           @alex
/infra/                             @alex

# Coordination system (everyone reviews changes to the protocol itself)
/.coordination/                     @alex @jamie @sam
/.claude/                           @alex @jamie @sam
```

**Rules:**
- Claude is never listed in CODEOWNERS.
- CODEOWNERS is about *routing*, not restriction — anyone can still edit anywhere. Default reviewer is auto-requested.
- Changes to the coordination protocol itself (`.coordination/` and `.claude/skills/`) require review from all three teammates, since these rules affect everyone.

## Required secrets

Configure in Settings → Secrets and variables → Actions.

**`ANTHROPIC_API_KEY`** — the API key used by `anthropics/claude-code-action@v1`. Provision a dedicated key for the GitHub Actions usage, separate from individual developer keys, so you can track and rotate it independently.

**`MANIFEST_BOT_TOKEN`** (if using a separate bot for manifest refresh) — a personal access token or GitHub App token with `contents: write` scope for the repo. Used by the manifest-refresh workflow to push updates.

**`SLACK_WEBHOOK_URL`** (optional, for the collision dashboard) — webhook for posting to your team's coordination channel.

## Installation order

Do these in sequence. Each step depends on the prior ones.

**Step 1.** Install the Claude GitHub App on the repo. Run `/install-github-app` from Claude Code in the terminal, or install manually from [github.com/apps/claude](https://github.com/apps/claude). The app will request permissions for Contents (read/write), Issues (read/write), and Pull requests (read/write). A repo admin must approve.

**Step 2.** Add `ANTHROPIC_API_KEY` to repo secrets.

**Step 3.** Create `.github/workflows/claude-review.yml` with the auto-review workflow. Commit to main via a PR.

**Step 4.** Open a trivial test PR and verify Claude posts a review comment. If not, check the Actions tab for errors.

**Step 5.** Configure branch protection as described above. This is the single most important step for keeping main clean; don't skip it.

**Step 6.** Create `.github/CODEOWNERS`. Test by opening a PR that touches each area and confirming the right reviewer is auto-requested.

**Step 7.** (Phase 2 begins here.) Create `.coordination/schema.yaml`, `.coordination/modules.yaml`, and the three manifest-adjacent workflow files (`manifest-enforcement`, `manifest-refresh`, `claude-dispatch`).

**Step 8.** Build the tier-1 skills (`coordination-check`, `manifest-update`, `start-work`) and commit them to `.claude/skills/`.

**Step 9.** Update root CLAUDE.md to reference the coordination protocol and the skills.

**Step 10.** Retrofit manifests to existing open branches using a one-time script. Typical script sketch: for each open PR, fetch the head ref, compute `git diff main --name-only`, and write an initial manifest to `.coordination/<branch>.yaml`. Commit to the branch.

**Step 11.** (Phase 3.) Enable `@claude` dispatch on a limited path. Add the collision dashboard if desired.

## Costs to plan for

**GitHub Actions minutes.** The auto-review and manifest workflows run on every PR. For a three-person team at normal velocity, expect single-digit dollars per month in Actions consumption on a private repo. Public repos have generous free tiers.

**Anthropic API usage.** Auto-review consumes tokens on every PR. `@claude` dispatch consumes meaningfully more. Budget: solo-agent PRs tend to use several times the tokens of a review-only run. Set up cost alerts in your Anthropic account.

**Engineering time.** Budget a half-day for the initial install (steps 1-6). Budget 2-3 days for building the tier-1 skills properly. Budget another day for the retrofit and Phase 2 cutover.

## What to monitor

After the system is live, watch these signals:

**Workflow failure rate.** If manifest-enforcement is failing on most PRs, the skills or the discipline need attention.

**Auto-review quality.** Track how often Claude's auto-review surfaces something the human reviewer would have caught vs. noise. This is the input to CLAUDE.md improvement.

**Time from PR open to merge.** Should be stable or improving. If it's growing, the coordination overhead is too high; investigate.

**@claude merge-without-edits rate.** For solo-agent PRs, how often does the first pass land without human edits? This tells you where autonomy is trustworthy.

**Manifest drift rate.** How often does manifest-refresh detect a change? If it's high, the skills aren't running or discipline is slipping.
