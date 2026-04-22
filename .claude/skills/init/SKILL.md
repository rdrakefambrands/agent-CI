---
description: "Bootstrap a target repository with the full agent-ci coordination system. Sets up CLAUDE.md, .coordination manifest schema and modules map, all GitHub Actions workflows, .github templates, and all coordination skills. Run this skill from the agent-ci kit repo, pointed at a target repo path."
---

# Init Skill

Bootstraps a repository with the complete agent-ci coordination system. This skill is run from within the agent-ci kit directory. It reads all templates from `templates/` and all skills from `.claude/skills/`, customizes them for the target repo, and commits everything as a single draft PR.

## Trigger conditions

- User says "init [path]", "bootstrap [repo]", "set up agent-ci in [repo]"
- User says "run the init skill" or "initialize a repo"
- User provides a path to a repo and asks to set up the coordination system

## Do not use when

- User is asking to run coordination-check, start-work, or other operational skills (those are separate)
- The target repo already has `.coordination/` and `.claude/skills/` — warn and ask before overwriting

## Inputs

- **Target repo path** (required): absolute path to the repository to bootstrap
- **Project description**: gathered interactively — 2-3 sentences about the app
- **Team members**: GitHub usernames + domain ownership — optional at init time, can use placeholders
- **Risk profile**: gathered interactively — low / medium / high
- **Starting autonomy posture**: gathered interactively — review-only / assisted / agentic
- **Test command**: discovered from the repo or asked explicitly

## Workflow

### Step 1: Validate target repo

1. Verify the path exists and is a git repository:
   ```bash
   git -C <target> rev-parse --is-inside-work-tree
   ```
2. Verify it has a GitHub remote:
   ```bash
   git -C <target> remote get-url origin
   ```
3. Extract owner and repo name from the remote URL (handle both HTTPS and SSH formats).
4. Check for existing agent-ci files:
   ```bash
   ls <target>/.coordination/ 2>/dev/null
   ls <target>/.claude/skills/ 2>/dev/null
   ```
5. If agent-ci files already exist, report what was found and ask: "These files already exist. Overwrite? (yes / no / show-diff)"
6. Confirm with the user: "Ready to bootstrap `owner/repo` at `<path>`. Proceed?"

### Step 2: Discover repo structure

1. List the top-level directory layout:
   ```bash
   find <target> -maxdepth 2 -type d \
     -not -path '*/.git/*' \
     -not -path '*/node_modules/*' \
     -not -path '*/.next/*' \
     -not -path '*/dist/*' \
     -not -path '*/build/*' \
     -not -path '*/vendor/*' \
     | sort
   ```
2. Check for clues about the stack: `package.json`, `Makefile`, `pyproject.toml`, `go.mod`, `Gemfile`, `Cargo.toml`, `requirements.txt`.
3. Look for an existing test command: check `package.json` scripts for `test`, `Makefile` for a `test` target, `pyproject.toml` for pytest config.
4. Summarize findings: "I see a Node.js project with directories: src/, tests/, infra/. Test command looks like `npm test`."

### Step 3: Gather project information

Present a single prompt asking for all required information at once. Example:

```
I need a few details to customize the setup. Answer all in one message:

1. Project description: 2-3 sentences about what this app does and what matters most
   (e.g., "B2B SaaS platform. Data integrity is the top priority. All user-facing changes require a screenshot.")

2. Risk profile: low (internal tool) / medium (production app) / high (handles payments or PII)

3. Starting autonomy posture:
   - review-only: Claude comments on PRs, humans write all code
   - assisted: humans drive sessions with Claude Code locally
   - agentic: Claude opens PRs from @claude dispatch on issues

4. Team members (optional — press enter to use placeholders and fill in later):
   Format: "username - domain" per line
   Example:
     alex - infra and CI
     jamie - frontend
     sam - backend API

5. Test command (if different from what I found: `<discovered command>`):
```

Wait for the user's response before continuing.

### Step 4: Generate modules.yaml

Based on the discovered directory structure from Step 2, generate a `.coordination/modules.yaml` mapping. The format maps glob patterns to module names:

```yaml
# Maps file path prefixes to logical module names.
# Used by coordination-check to derive modules_touched from files_touched.
modules:
  - pattern: "src/api/**"
    module: "api"
  - pattern: "src/components/**"
    module: "frontend"
  # ... etc
```

Generate an initial mapping from what you discovered. Significant directories each get a module entry. Then present it:

"Here's the module mapping based on your directory structure. Edit anything wrong, or press enter to accept:"

Show the YAML. Wait for confirmation or edits.

### Step 5: Generate CLAUDE.md

Read `templates/CLAUDE.md`. Substitute the following placeholders:
- `[PROJECT_DESCRIPTION]` → project description from Step 3
- `[TEST_COMMAND]` → test command from Step 2 or Step 3
- `[RISK_PROFILE]` → risk profile (low/medium/high)

For the autonomy posture, comment out or remove the sections that don't apply:
- If `review-only`: note in the posture section that @claude dispatch is not yet enabled
- If `assisted`: note that humans drive, Claude assists locally
- If `agentic`: leave the full @claude section intact

Present the full generated CLAUDE.md for user review before writing it.

### Step 6: Generate CODEOWNERS

If team members were provided:
1. Map each member's domain to directory paths using the discovered structure.
2. Default reviewer (`*`) = the first listed team member, or ask.
3. Generate `.github/CODEOWNERS` with entries for each domain.
4. Always add the coordination system entry: both `.coordination/` and `.claude/` require all team members as reviewers.

If team members were skipped:
```
# TODO: Fill in team members before Phase 1 is complete.
# See 04-github-actions.md for format.

*                                   @TODO-default-reviewer

/.coordination/                     @TODO-all-team-members
/.claude/                           @TODO-all-team-members
/.github/                           @TODO-all-team-members
```

### Step 7: Copy static templates

Read each file from `templates/` and write it to the target repo. Create directories as needed.

Copies:
| Source (relative to kit root) | Destination (relative to target root) |
|---|---|
| `templates/coordination/schema.yaml` | `.coordination/schema.yaml` |
| `templates/github/PULL_REQUEST_TEMPLATE.md` | `.github/PULL_REQUEST_TEMPLATE.md` |
| `templates/github/ISSUE_TEMPLATE/feature.yml` | `.github/ISSUE_TEMPLATE/feature.yml` |
| `templates/github/ISSUE_TEMPLATE/bug.yml` | `.github/ISSUE_TEMPLATE/bug.yml` |
| `templates/github/workflows/claude-review.yml` | `.github/workflows/claude-review.yml` |
| `templates/github/workflows/claude-dispatch.yml` | `.github/workflows/claude-dispatch.yml` |
| `templates/github/workflows/manifest-enforcement.yml` | `.github/workflows/manifest-enforcement.yml` |
| `templates/github/workflows/manifest-refresh.yml` | `.github/workflows/manifest-refresh.yml` |
| `templates/github/workflows/collision-dashboard.yml` | `.github/workflows/collision-dashboard.yml` |

### Step 8: Copy all skills

Copy every skill directory from `.claude/skills/` in this kit to `<target>/.claude/skills/`. This includes the init skill itself (useful for re-running or reference).

For each skill directory found under `.claude/skills/`:
```bash
cp -r .claude/skills/<skill>/ <target>/.claude/skills/<skill>/
```

### Step 9: Write all generated files

Write the files generated in Steps 4-6 to the target repo:
- `<target>/.coordination/modules.yaml` (confirmed in Step 4)
- `<target>/CLAUDE.md` (confirmed in Step 5)
- `<target>/.github/CODEOWNERS` (from Step 6)

### Step 10: Create branch and commit

1. Create and check out a new branch:
   ```bash
   git -C <target> checkout -b chore/add-agent-ci-scaffolding
   ```
2. Stage all new files:
   ```bash
   git -C <target> add .coordination/ .github/ .claude/ CLAUDE.md
   ```
3. Show the user what will be committed:
   ```bash
   git -C <target> status
   ```
4. Confirm: "Ready to commit these files. Proceed?"
5. Commit:
   ```bash
   git -C <target> commit -m "chore: add agent-ci coordination scaffolding

   - Root CLAUDE.md with team conventions and coordination protocol
   - .coordination/ with manifest schema and module map
   - .github/ with PR template, issue templates, and 5 workflows
   - .claude/skills/ with all coordination skills"
   ```
6. Push the branch:
   ```bash
   git -C <target> push -u origin chore/add-agent-ci-scaffolding
   ```
7. Open a draft PR:
   ```bash
   gh pr create \
     --repo <owner>/<repo> \
     --title "chore: add agent-ci coordination scaffolding" \
     --draft \
     --body "$(cat <<'EOF'
   ## What this does

   Bootstraps this repo with the agent-ci coordination system.

   ## What's included

   - **CLAUDE.md** — root team contract (customize before merging)
   - **.coordination/schema.yaml** — manifest validation schema
   - **.coordination/modules.yaml** — path-to-module mapping (review and adjust)
   - **.github/CODEOWNERS** — auto-review routing (fill in team if deferred)
   - **.github/PULL_REQUEST_TEMPLATE.md** — required PR format
   - **.github/ISSUE_TEMPLATE/** — feature and bug templates
   - **.github/workflows/** — claude-review, claude-dispatch, manifest-enforcement, manifest-refresh, collision-dashboard
   - **.claude/skills/** — all coordination skills

   ## Before merging

   - [ ] Review and customize CLAUDE.md
   - [ ] Fill in CODEOWNERS if team members were deferred
   - [ ] Review modules.yaml and adjust module mappings
   - [ ] Add ANTHROPIC_API_KEY to repo secrets
   - [ ] Install the Claude GitHub App on this repo
   - [ ] Configure branch protection per 04-github-actions.md

   ## After merging

   Phase 1 can begin. See 05-rollout-checklist.md.
   EOF
   )"
   ```

### Step 11: Print post-setup checklist

After the PR is open, print a numbered checklist of remaining manual steps:

```
✓ Draft PR open: <pr-url>

Manual steps remaining before Phase 1:

  [ ] 1. Add ANTHROPIC_API_KEY to repo secrets
         Settings → Secrets and variables → Actions → New repository secret

  [ ] 2. Install the Claude GitHub App
         gh: gh auth status (confirm auth), then install from https://github.com/apps/claude
         or: Settings → GitHub Apps → Install

  [ ] 3. Configure branch protection on main
         Settings → Branches → Add rule → main
         Required settings are documented in 04-github-actions.md

  [ ] 4. Fill in .github/CODEOWNERS
         (only if team members were deferred during init)

  [ ] 5. Review and finalize CLAUDE.md before the team reads it

  [ ] 6. Schedule the Week 0 team alignment meeting (60 min, synchronous)
         Agenda: risk profile, CODEOWNERS split, autonomy posture, merge strategy

When all items are checked, merge the PR and start Phase 1.
```

## Expected output

- Draft PR open in the target repo on branch `chore/add-agent-ci-scaffolding`
- All agent-ci files staged and committed
- Printed post-setup checklist

## Example invocations

```
"init /Users/alex/projects/my-app"
"bootstrap the repo at ~/code/dashboard"
"set up agent-ci in /workspace/api-service"
```
