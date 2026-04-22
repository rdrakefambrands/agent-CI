# CLAUDE.md Structure and Skill Catalog

This document covers the instruction layer and the skills layer — how Claude learns what the team expects, and what reusable capabilities the team builds on top.

## CLAUDE.md hierarchy

Three levels. Each has a specific job. Don't mix concerns across levels.

### Level 1: Root `CLAUDE.md` at the repo root

This is the shared team contract. Everyone sees it, everyone follows it. Keep it under 200 lines; if it grows past that, link to detail docs using `@path/to/file.md` syntax.

It contains, in order:

**1. Project overview.** Two or three sentences describing what the app is and what matters. Example: "This is a B2B analytics platform. Data integrity is more important than speed. User-facing changes require a screenshot in the PR description."

**2. Coordination protocol.** The non-negotiable session-start rules. This is the critical section for the coordination system to work.

**3. Branch, commit, and PR conventions.** Branch name prefixes, commit message format, PR template requirements.

**4. Code style summary.** Links to full style guide; inline mention of only the most-violated rules.

**5. Testing conventions.** What to run before claiming done, coverage expectations, which tests are flaky and may be retried.

**6. Forbidden patterns.** "Never do X" rules with concrete examples. Short list; long lists get ignored.

**7. Links to directory-scoped instructions.** `@frontend/CLAUDE.md`, `@backend/CLAUDE.md`, etc.

### Starter template for root CLAUDE.md

```markdown
# Project Name

[Two or three sentences about what this app does and what matters.]

## Coordination protocol (NON-NEGOTIABLE)

At the start of every coding session:
1. Run the `coordination-check` skill with the files you intend to touch.
2. Resolve any [MERGED], [ACTIVE], or [DRIFT] findings before writing code.

Before your first push on a new branch:
1. Use the `start-work` skill. It creates the branch, writes the manifest,
   opens the draft PR.
2. Never push a branch without a manifest at `.coordination/<branch>.yaml`.

Before requesting review:
1. Run the `manifest-update` skill to refresh `files_touched`.
2. Mark the draft PR as ready.

Never commit to main. Never merge your own PR.

## Branch naming

- `human/<name>/<issue>-<slug>` — human writing code directly.
- `pair/<name>/<issue>-<slug>` — human driving a Claude Code session.
- `claude/<issue>-<slug>` — GitHub Action creates from @claude dispatch.

## Commit messages

Conventional Commits: `type(scope): subject`. Types: feat, fix, refactor,
test, docs, chore. Keep subject under 72 characters.

## PR requirements

Every PR must link to its issue and include test evidence.
Squash-merge only. One logical change per PR.
Exactly one non-author approval required.

## Testing

Run `<your test command>` before claiming a change is done.
All tests must pass; flaky tests are listed in `docs/flaky-tests.md`.

## Forbidden patterns

- Never commit secrets, API keys, or credentials.
- Never use `console.log` in production paths; use the logger.
- Never modify `.coordination/` or `.github/` without explicit user confirmation.
- [Add team-specific forbidden patterns here.]

## See also

- `@frontend/CLAUDE.md` — frontend-specific conventions.
- `@backend/CLAUDE.md` — backend-specific conventions.
- `@docs/CONTRIBUTING.md` — full contributing guide.
```

### Level 2: Directory-scoped `CLAUDE.md`

Place in subdirectories where rules differ from the root. Common candidates:

**`frontend/CLAUDE.md`** — component patterns, state management rules, styling conventions, accessibility requirements.

**`backend/CLAUDE.md` or `api/CLAUDE.md`** — endpoint patterns, authentication handling, database access rules, error response formats.

**`tests/CLAUDE.md`** — test fixture conventions, mocking patterns, which tests are integration vs. unit, test naming.

**`infra/CLAUDE.md`** — deployment rules, secrets handling, what requires manual approval.

Each should be short. 50-100 lines is typical. They're loaded in addition to the root CLAUDE.md when Claude is working in that directory.

### Level 3: Personal `~/.claude/CLAUDE.md`

Individual preferences that don't belong in the shared repo. Examples: "I prefer verbose variable names," "always run prettier before committing," "I use tmux; adjust terminal commands accordingly."

This file is each developer's private setup. It's not versioned with the repo and shouldn't contain team rules.

## Skill catalog

Skills live in `.claude/skills/` at the repo root. Each skill is a directory containing a `SKILL.md` file that describes its trigger conditions and workflow, plus any supporting scripts or references.

### Tier 1: Coordination skills (required for Phase 2)

These three skills implement the coordination protocol. They are built first and no other skills are added until these are working reliably.

#### `coordination-check`

**Purpose.** Run the three-pass collision check (merged commits, open PRs, branch drift) described in [`02-coordination-system.md`](./02-coordination-system.md).

**Trigger.** Start of any coding session. Any time the user indicates they're about to touch new files or modules. Explicit invocation: "check for collisions."

**Inputs.** List of file paths or module names the user intends to work on. If not provided, runs with a wildcard and reports all active work.

**Outputs.** Structured `[MERGED]`, `[ACTIVE]`, `[DRIFT]` findings with recommended actions.

**Dependencies.** `git`, `gh` CLI, read access to the repo.

#### `manifest-update`

**Purpose.** Update the current branch's manifest with the current set of touched files.

**Trigger.** Before `git push`, before marking a draft PR as ready for review, explicit invocation.

**Workflow.**
1. Run `git diff main --name-only` to get the current changed files.
2. Read `.coordination/<branch>.yaml`.
3. Update `files_touched` and `last_updated`.
4. Optionally update `modules_touched` by mapping paths through `.coordination/modules.yaml`.
5. Commit the change with message `chore: update manifest`.

**Outputs.** The updated manifest path and a summary of changes.

#### `start-work`

**Purpose.** Bundle the atomic "I'm starting new work" workflow so nothing gets skipped.

**Trigger.** Explicit invocation at the start of new work, after `coordination-check` has cleared.

**Inputs.** Issue number, branch type (`human` / `pair` / `claude`), brief description, list of expected files and modules.

**Workflow.**
1. Verify issue exists and is assigned.
2. Create branch with correct naming.
3. Write `.coordination/<branch>.yaml` with initial manifest.
4. Commit the manifest.
5. Push the branch to origin.
6. Open a draft PR linking to the issue, with the manifest linked in the body.

**Outputs.** Branch name, PR URL, confirmation that the manifest is visible.

### Tier 2: PR workflow skills (required for Phase 2)

#### `create-pr`

**Purpose.** Open a pull request with the team's required format.

**Trigger.** Explicit invocation when a branch is ready for review.

**Workflow.**
1. Run `manifest-update` first.
2. Ensure branch is rebased on current main.
3. Verify CI has been run locally (tests pass, lint clean).
4. Generate PR body from the template, pre-filling linked issue, autonomy mode, summary, test evidence, and manifest link.
5. Prompt user for "review focus" and "risk" sections.
6. Create the PR (or mark draft as ready) via `gh pr create` or `gh pr ready`.

#### `claim-issue`

**Purpose.** Lightweight wrapper to pick up a new issue properly.

**Workflow.**
1. Verify issue is not already assigned.
2. Assign it to the current user.
3. Summarize acceptance criteria and ask for confirmation.
4. Suggest the `start-work` skill as the next step.

### Tier 3: Team-specific scaffolding skills (Phase 3+)

These depend entirely on your stack and the workflows your team repeats. Examples:

**`new-api-endpoint`** — scaffolds a new REST endpoint with handler, validation, tests, and OpenAPI spec.

**`new-migration`** — creates a database migration file, up/down scripts, and a rollback note.

**`add-feature-flag`** — registers a new flag in your config, adds a conditional pattern, documents default behavior.

**`bump-dependency`** — runs your dependency update, runs the test suite, checks for breaking changes, drafts a PR with version notes.

Build these based on demand, not speculation. Rule of thumb: if you've done the same sequence three times, make it a skill the fourth time.

### Skill authoring conventions

Every `SKILL.md` should have:

- A clear, specific description in frontmatter. This is the trigger contract. "Creating a new authenticated REST endpoint in the /api/v2 namespace, including request validation, tests, and OpenAPI documentation" is specific enough to trigger reliably. "Add endpoint" is not.
- An explicit list of trigger conditions in the body.
- A step-by-step workflow.
- Examples of correct invocation and the expected outputs.
- Any "do not" rules — cases where the skill should *not* be used, to prevent misfiring.

Skills are versioned with the code. When a skill changes behavior, bump a version number in its frontmatter and note the change in the team's weekly retro.

### When Claude should use a skill vs. not

Add this section to root CLAUDE.md once skills exist:

```markdown
## Using skills

Before implementing a multi-step workflow from scratch, check `.claude/skills/`
for an existing skill. If one applies, use it. Skills encode our team's
conventions; reimplementing them leads to drift.

If a skill seems close but doesn't quite fit, surface this in the session
rather than silently going off-script. The skill may need updating.
```

## Maintenance

The CLAUDE.md hierarchy and skill catalog require active maintenance. Assign this to the designated system owner.

**Weekly (tacked onto triage):** review anything that felt friction-y with Claude this week. Was it a missing rule in CLAUDE.md, a missing skill, or just a one-off? Add or update accordingly.

**Monthly:** audit skills for staleness. Any skill that hasn't been invoked in a month is either no longer needed or has a description that no longer triggers. Either fix the description or delete the skill.

**Quarterly:** have Claude read the codebase and diff its understanding of the architecture against what CLAUDE.md claims. Stale claims in CLAUDE.md are the single most harmful kind of drift because they actively mislead Claude toward producing wrong-looking-right code.
