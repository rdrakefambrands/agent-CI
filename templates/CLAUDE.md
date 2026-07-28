# [PROJECT_DESCRIPTION_LINE_1]

[PROJECT_DESCRIPTION_LINE_2]
[PROJECT_DESCRIPTION_LINE_3]

Risk profile: [RISK_PROFILE]

---

## Coordination protocol

Three skills, in this order:

```
coordination-check → start-work → [write code] → create-pr
```

That's the whole required flow. `manifest-update` and `claim-issue` exist but are optional.

**At the start of every coding session:**
1. Run `coordination-check` with the files you intend to touch (or "all" for a full snapshot).
2. Resolve any `[MERGED]` or `[DRIFT]` findings before writing code. Surface `[ACTIVE]` findings to the relevant teammate.

**When starting a new piece of work:**
1. Run `start-work`. One question: new branch or existing? It creates the branch and gets out of your way.
2. The manifest is **not** written at this stage — it's deferred to `create-pr`. If you want teammates' Pass 2 to see your in-progress files before then, run `manifest-update` after your first commit.

**When ready for review:**
1. Run `create-pr`. It auto-commits any dangling changes, runs `manifest-update` (creating the manifest if missing), verifies you're rebased on main, asks for the description in one prompt, and opens or marks the PR ready.

**Never commit directly to main. Never merge your own PR without explicit team approval.**

> **Why the manifest is deferred to `create-pr`:** in practice, you don't know which files you'll touch until you've started touching them. Writing a manifest at branch-creation time meant either guessing wrong or stalling on the question. Deferring it to PR time means the manifest reflects reality, not intent.

> **Why there's no CI enforcement:** this system is advisory by design. Manifest validity, branch-naming, and PR discipline are social contracts, not server-side gates. Earlier versions of this kit shipped enforcement workflows; real usage in two repos found they added more friction than safety. If a concrete failure mode demands enforcement later, add the specific workflow for the specific problem — don't add workflows preemptively.

---

## Stateless skills + context-clearing

Each skill reads its state from git and the filesystem at invocation time — they don't depend on conversation context. This means you can (and should) clear context between sessions to preserve the context window for the work that matters.

A common pattern:

```
Session 1: coordination-check → resolve findings → clear context
Session 2: start-work → [write code] → create-pr
```

`start-work` and `create-pr` don't need anything from the `coordination-check` conversation — the resolved git state persists in the repo, not in the chat.

---

## Optional skills

- **`claim-issue`** — assigns a GitHub issue to you and verifies acceptance criteria are clear. Useful for formal tickets; not needed for ad-hoc work.
- **`manifest-update`** — refreshes the manifest with the current diff. Useful mid-session if you want teammates' `coordination-check` Pass 2 to see your in-progress files. `create-pr` runs it automatically, so it's only needed for explicit mid-session visibility.

---

## Branch naming

Three prefixes:

- `pair/<github-username>/<slug>` — developer driving a Claude Code session (most common)
- `human/<github-username>/<slug>` — developer writing code directly, no Claude in the diff
- `claude/<slug>` — reserved for a future GitHub-Action-created branch (not currently wired)

The `<slug>` is a short kebab-case description. **An issue number prefix is optional**:
- `pair/rdrake/142-fix-export-timeout` — slug starts with issue number
- `pair/rdrake/fix-export-timeout` — no formal issue, ad-hoc work

Both are valid. `create-pr` adds `Closes #N` to the PR body only when the manifest has an `issue` field (auto-derived from the slug prefix when it's numeric).

---

## Commit messages

Conventional Commits: `type(scope): subject`

Types: `feat`, `fix`, `refactor`, `test`, `docs`, `chore`
Keep subject under 72 characters. No period at the end.

`create-pr` will generate Conventional Commit messages automatically when it auto-commits dangling changes.

---

## PR requirements

- Every PR must link to its issue with `Closes #N` in the body when an issue exists. `create-pr` handles this.
- Squash-merge only. One logical change per PR.
- At least one non-author approval before merge. Branch protection on `main` should enforce this.
- Branch must be rebased on current `main` before merge.

---

## Testing

Run `[TEST_COMMAND]` before claiming any change is done.
All tests must pass. Flaky tests are listed in `docs/flaky-tests.md` if that file exists.
Include test evidence in the PR description — what you ran and what passed.

---

## Forbidden patterns

- Never commit secrets, API keys, or credentials.
- Never modify `.coordination/schema.yaml` without all team members reviewing.
- Never self-approve a PR without explicit team agreement.
- Never `git add -A` or `git add .` — stage files by name. Skills already follow this rule.
- [ADD TEAM-SPECIFIC FORBIDDEN PATTERNS HERE]

---

## The manifest in brief

Every branch that goes through `create-pr` gets a manifest at `.coordination/<branch-with-slashes-to-dashes>.yaml`. Slashes in the branch name are flattened to dashes:

| Branch | Manifest path |
|---|---|
| `pair/rdrake/142-fix-foo` | `.coordination/pair-rdrake-142-fix-foo.yaml` |
| `claude/156-backfill` | `.coordination/claude-156-backfill.yaml` |
| `human/jamie/export-csv` | `.coordination/human-jamie-export-csv.yaml` |

You do not hand-edit `files_touched` or `modules_touched` — those are derived from `git diff origin/main` by `manifest-update` (called automatically from `create-pr`).

`coordination_priority: refactor` is the escape hatch for branches that touch broadly. Other teammates' `coordination-check` will flag your PR prominently.

`blocked_by: [142]` declares PR dependencies.

---

## See also

- `.coordination/schema.yaml` — manifest format and required fields
- `.coordination/modules.yaml` — path-to-module mapping for collision detection
- `.github/CODEOWNERS` — who reviews what

<!-- Directory-scoped CLAUDE.md files can be added at any subdirectory.
     They are loaded in addition to this file when Claude is working in that directory.
     Common candidates: frontend/CLAUDE.md, backend/CLAUDE.md, infra/CLAUDE.md -->
