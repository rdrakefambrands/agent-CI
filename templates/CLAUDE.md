# [PROJECT_DESCRIPTION_LINE_1]

[PROJECT_DESCRIPTION_LINE_2]
[PROJECT_DESCRIPTION_LINE_3]

Risk profile: [RISK_PROFILE] | Autonomy posture: [AUTONOMY_POSTURE]

---

## Coordination protocol (NON-NEGOTIABLE)

**At the start of every coding session:**
1. Run the `coordination-check` skill with the files you intend to touch.
2. Resolve any `[MERGED]`, `[ACTIVE]`, or `[DRIFT]` findings before writing code.

**When starting any new piece of work:**
1. Run `claim-issue` to verify the issue is assigned and acceptance criteria are clear.
2. Run `coordination-check` on the files the issue touches.
3. Run `start-work` — it creates the branch, writes the manifest, and opens the draft PR.
4. Never push a branch without a manifest at `.coordination/<branch>.yaml`.

**Before every push:**
1. Run `manifest-update` to refresh `files_touched` in the manifest.

**Before requesting review:**
1. Run `create-pr` — it handles the rebase check, final manifest update, and PR description.

**Never commit directly to main. Never merge your own PR.**

---

## Using skills

Before implementing a multi-step workflow from scratch, check `.claude/skills/` for an existing skill. If one applies, use it. Skills encode the team's conventions; reimplementing them leads to drift.

If a skill seems close but doesn't quite fit, say so rather than silently going off-script. The skill may need updating.

Available skills:
- `claim-issue` — intake a GitHub issue before starting
- `coordination-check` — three-pass collision check
- `start-work` — create branch + manifest + draft PR
- `manifest-update` — refresh manifest before push
- `create-pr` — finalize description and mark PR ready

---

## Branch naming

Three prefixes only:
- `human/<name>/<issue>-<slug>` — developer writing code directly
- `pair/<name>/<issue>-<slug>` — developer driving a Claude Code session
- `claude/<issue>-<slug>` — GitHub Action created from @claude dispatch

Examples: `human/alex/142-fix-timezone-bug`, `pair/jamie/156-add-export-feature`, `claude/161-backfill-tests`

---

## Commit messages

Conventional Commits: `type(scope): subject`

Types: `feat`, `fix`, `refactor`, `test`, `docs`, `chore`
Keep subject under 72 characters. No period at the end.

---

## PR requirements

- Every PR must link to its issue with `Closes #N` in the body.
- Squash-merge only. One logical change per PR.
- Exactly one non-author approval required before merge.
- Manifest must be valid (enforced by CI).
- Branch must be rebased on current main before merge.

---

## Testing

Run `[TEST_COMMAND]` before claiming any change is done.
All tests must pass. Flaky tests are listed in `docs/flaky-tests.md` if that file exists.
Include test evidence in the PR description — what you ran and what passed.

---

## Forbidden patterns

- Never commit secrets, API keys, or credentials.
- Never modify `.coordination/schema.yaml` without all team members reviewing.
- Never modify `.github/workflows/` without explicit user confirmation in the session.
- Never self-approve a PR, even for trivial changes.
- [ADD TEAM-SPECIFIC FORBIDDEN PATTERNS HERE]

---

## See also

- `.coordination/schema.yaml` — manifest format and required fields
- `.coordination/modules.yaml` — path-to-module mapping
- `.github/CODEOWNERS` — who reviews what
- `docs/` — additional team docs if present

<!-- Directory-scoped CLAUDE.md files can be added at any subdirectory.
     They are loaded in addition to this file when Claude is working in that directory.
     Common candidates: frontend/CLAUDE.md, backend/CLAUDE.md, infra/CLAUDE.md -->
