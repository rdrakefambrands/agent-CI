---
description: "Finalize a branch and open (or mark ready) a pull request. Auto-commits any dangling changes, runs manifest-update (creating the manifest if missing), runs the project's checks (advisory), verifies the branch is rebased on main, gathers the PR description in one prompt, and opens or transitions the PR. Reminds about worktree cleanup when run from a parallel worktree."
---

# Create PR Skill

Transitions work from "in progress" to "ready for review." Does the full set of pre-PR steps so nothing gets forgotten: commit, manifest, rebase check, description, open/mark-ready.

This skill is the **mandatory entry point for getting a PR up** — it ensures every branch has a manifest before it hits review.

## Trigger conditions

- User says "create a PR", "open a PR", "mark the PR ready", "run create-pr", "I'm done"
- Work is complete and ready for review

## Do not use when

- Work isn't done yet (keep iterating; run `manifest-update` mid-session if you want visibility)
- The PR is already open and ready for review (this skill is idempotent enough to re-run safely, but it's wasted motion)

## Workflow

### Step 1: Commit any uncommitted changes

```bash
git status --short
```

If there are staged or unstaged changes to tracked files (excluding manifest files, which Step 2 will handle):

1. Show what changed:
   ```bash
   git diff --stat
   git diff --stat --cached
   ```
2. Generate a concise conventional-commit message that summarises the changes (`feat(scope):`, `fix(scope):`, `refactor(scope):`, `chore(scope):`, etc. — pick based on the diff).
3. Show the proposed message and ask: `Commit with this message? (yes / edit)`
4. Stage and commit (add files by name — never `git add -A` or `git add .`):
   ```bash
   git add <specific files>
   git commit -m "<message>"
   ```

**Never stage these files**:
- `.env`, `.env.*`
- `node_modules/`, build outputs
- Anything containing secrets/credentials

If the working tree is clean, skip this step silently.

### Step 2: Run manifest-update

Invoke the `manifest-update` skill. It will:
- Identify the manifest filename (slashes → dashes)
- Recompute `files_touched` from the current diff
- Recompute `modules_touched`
- Create the manifest from scratch if it doesn't exist
- Commit the manifest update

This means **you can call `create-pr` on a branch with no manifest** and it will Just Work.

### Step 3: Run project checks (advisory)

Read the test command from the repo's CLAUDE.md (the `ALWAYS run ... before claiming a change is done` rule). Run it, plus lint/typecheck if the project defines them.

If the checks pass, note it — it becomes the default "Test evidence" answer in Step 6. If they fail:

```
Checks failed:
  <one-line summary per failure>

Fix before opening the PR, or open anyway? (fix / open anyway)
```

Never silently open a PR over failing checks, and never hard-gate — the user decides (pre-existing unrelated failures are a legitimate reason to proceed; flag them in the PR body). If no test command is discoverable from CLAUDE.md or the project config, say so and move on.

### Step 4: Verify rebase on main

```bash
git fetch origin main
MERGE_BASE=$(git merge-base HEAD origin/main)
COMMITS_BEHIND=$(git rev-list --count "$MERGE_BASE..origin/main")
```

If `COMMITS_BEHIND > 0`:
```
Branch is <N> commits behind origin/main.
Rebase now? (yes / no)
```

If yes:
```bash
git rebase origin/main
```

If conflicts occur, **stop and report**. Do not auto-resolve. Tell the user to resolve conflicts manually and re-run `create-pr` when done.

If the user says no, proceed but warn that the PR may need to be rebased before merge.

### Step 5: Push the branch

```bash
git push -u origin HEAD
```

If the push is rejected due to non-fast-forward (e.g. after a rebase), ask the user:
```
Push was rejected. Force-push? (yes / no)
```

Only force-push with explicit consent. Never auto-force.

### Step 6: Gather PR description

Ask the user in one prompt:

```
Ready to open the PR. Answer all four in one message:

1. Summary — what changed and why (2-5 sentences)
2. Test evidence — what did you run, what passed?
3. Review focus — what should the reviewer look at most carefully?
4. Risk — anything uncertain, side-effectful, or worth flagging? (or: None)
```

Wait for the user's response.

### Step 7: Build the PR body

Check whether `.github/PULL_REQUEST_TEMPLATE.md` exists. If yes, use it as the structure and fill in the user's answers. If no, use this inline template:

```markdown
<Closes #N — only if the manifest has an `issue` field>

## Autonomy mode
<one checkbox marked, based on manifest `mode`>
- [ ] Solo agent (Claude opened this PR from @claude dispatch)
- [ ] Pair (human driving Claude Code session)
- [ ] Human only

## Summary
<user's summary>

## Test evidence
<user's test evidence>

## Review focus
<user's review focus>

## Risk
<user's risk>

## Manifest
`.coordination/<manifest-filename>.yaml`
```

Show the full body to the user and ask: `PR description looks right? (yes / edit)`

### Step 8: Open or update the PR

Check for an existing PR on this branch:
```bash
gh pr list --head "$(git rev-parse --abbrev-ref HEAD)" --state open --json number,isDraft
```

**If a draft PR exists** — edit its body and mark ready:
```bash
gh pr edit --body "<body>"
gh pr ready
```

**If a ready PR exists** — just edit its body (don't try to re-mark-ready):
```bash
gh pr edit --body "<body>"
```

**If no PR exists** — create one:
```bash
gh pr create \
  --base main \
  --title "<derived from branch slug or first commit subject>" \
  --body "<body>"
```

For the title:
- Prefer the issue title if the manifest has an `issue` field (`gh issue view <N> --json title --jq '.title'`)
- Otherwise use the first commit subject or a humanized version of the branch slug
- Strip Conventional Commit prefix if present (the PR title should be human-readable)

### Step 9: Confirm (+ worktree cleanup reminder)

```
✓ Manifest updated
✓ Checks: <passed | failed, opened anyway — flagged in PR body | none found>
✓ Branch current with main
✓ Branch pushed
✓ PR open: <pr-url>

Reviewers auto-requested via CODEOWNERS.
```

**If this session is running inside a linked worktree** — detect with:
```bash
[ "$(git rev-parse --git-dir)" != "$(git rev-parse --git-common-dir)" ]
```
append:
```
This session is in the worktree <path>. The PR is up, so once you're done
here the worktree can go — from the main checkout:

  git worktree remove <path>

Keep it if you expect review follow-ups on this branch.
```

Do not remove it yourself — git refuses to remove the worktree you're standing in, and the user may still want the session.

## Example invocations

```
"create a PR"
"open the PR"
"mark the PR ready"
"I'm done, run create-pr"
```
