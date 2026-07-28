---
description: "Bootstrap a target repository with the agent-ci coordination system: CLAUDE.md (or coordination sections appended to existing), .coordination manifest schema and modules map, .github templates (PR template, issue templates, CODEOWNERS skeleton), and all six coordination skills. Skills-only, no GitHub Actions enforcement. Run this skill from the agent-ci kit repo, pointed at a target repo path."
---

# Init Skill

Bootstraps a repository with the agent-ci coordination system. Skills-only, advisory — no GitHub Actions enforcement is installed (deliberately; see kit `README.md`).

This skill is run from within the agent-ci kit directory. It reads all templates from `templates/` and all skills from `.claude/skills/`, customizes them for the target repo, and commits everything as a single draft PR.

## Trigger conditions

- User says "init [path]", "bootstrap [repo]", "set up agent-ci in [repo]"
- User says "run the init skill" or "initialize a repo"
- User provides a path to a repo and asks to set up the coordination system

## Do not use when

- User is asking to run coordination-check, start-work, or other operational skills (those run in target repos, not here)
- The target repo already has `.coordination/` and `.claude/skills/` — warn and confirm before overwriting

## Inputs

- **Target repo path** (required): absolute path to the repository to bootstrap
- **Project description**: gathered interactively — 2-3 sentences about the app
- **Risk profile**: gathered interactively — low / medium / high
- **Team members**: GitHub usernames + domain ownership — optional at init time, can use placeholders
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
   ls <target>/CLAUDE.md 2>/dev/null
   ```
5. If `.coordination/` or `.claude/skills/` already exist, report what was found and ask: "These files already exist. Overwrite? (yes / no / show-diff)"
6. If `CLAUDE.md` already exists, **do not overwrite by default**. Ask whether to prepend coordination sections, replace entirely, or skip. Prepending is the safe default.
7. Confirm with the user: "Ready to bootstrap `owner/repo` at `<path>`. Proceed?"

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
4. Summarize findings: "Node.js project. Directories: src/, tests/, infra/. Test command appears to be `npm test`."

### Step 3: Gather project information

Present a single prompt asking for all required information at once:

```
I need a few details to customize the setup. Answer all in one message:

1. Project description: 2-3 sentences about what this app does and what matters most
   (e.g., "B2B SaaS platform. Data integrity is the top priority. All
   user-facing changes require a screenshot.")

2. Risk profile: low (internal tool) / medium (production app) / high (handles PII, payments, or terminations)

3. Team members (optional — press enter to use placeholders and fill in later):
   Format: "username - domain" per line
   Example:
     alex - infra and CI
     jamie - frontend
     sam - backend API

4. Test command (if different from what I found: `<discovered command>`):
```

Wait for the user's response.

### Step 4: Generate modules.yaml

Based on the discovered directory structure from Step 2, generate `.coordination/modules.yaml`. Format: globs mapped to module names, more-specific patterns first.

```yaml
# Maps file path prefixes to logical module names.
# Used by coordination-check to derive modules_touched from files_touched.
# More-specific patterns should come BEFORE less-specific ones (first match wins).
modules:
  - pattern: "src/api/**"
    module: "api"
  - pattern: "src/components/**"
    module: "frontend"
  # ... etc
```

Present it: "Here's the module mapping based on your directory structure. Edit anything wrong, or press enter to accept." Wait for confirmation or edits.

### Step 5: Generate CLAUDE.md (or coordination sections)

Read `templates/CLAUDE.md`. Substitute placeholders:
- `[PROJECT_DESCRIPTION_LINE_1]` → project name / one-line headline
- `[PROJECT_DESCRIPTION_LINE_2]` and `[PROJECT_DESCRIPTION_LINE_3]` → the 2–3 sentence description
- `[TEST_COMMAND]` → test command from Step 2 or Step 3
- `[RISK_PROFILE]` → risk profile (low/medium/high)

**If the target repo already has a `CLAUDE.md`** (per Step 1.6):
- **Prepend** the coordination sections from the template (the part after the project-description header, starting with `## Coordination protocol`) above the existing content, separated by a horizontal rule.
- Preserve everything else in the existing file as-is.
- Tell the user: "Coordination sections prepended above your existing CLAUDE.md content. Review the merged file before committing."

**If no existing `CLAUDE.md`**: write the full templated file.

Present the result for user review before writing.

### Step 6: Generate CODEOWNERS

If team members were provided:
1. Map each member's domain to directory paths using the discovered structure.
2. Default reviewer (`*`) = full team (so any one of them can satisfy branch protection).
3. Generate `.github/CODEOWNERS` with team-wide default + coordination-system entries.

If team members were skipped, use the placeholder template from `templates/github/CODEOWNERS` (the TODO-marked version).

### Step 7: Copy static templates

Read each file from `templates/` and write it to the target repo. Create directories as needed.

| Source (relative to kit root) | Destination (relative to target root) |
|---|---|
| `templates/coordination/schema.yaml` | `.coordination/schema.yaml` |
| `templates/github/PULL_REQUEST_TEMPLATE.md` | `.github/PULL_REQUEST_TEMPLATE.md` |
| `templates/github/ISSUE_TEMPLATE/feature.yml` | `.github/ISSUE_TEMPLATE/feature.yml` |
| `templates/github/ISSUE_TEMPLATE/bug.yml` | `.github/ISSUE_TEMPLATE/bug.yml` |

**No workflow files are copied.** The kit is skills-only by design.

### Step 8: Copy all skills

Copy every skill directory from `.claude/skills/` in this kit to `<target>/.claude/skills/`. This includes the init skill itself (useful for re-running or reference).

```bash
cp -r .claude/skills/. <target>/.claude/skills/
```

### Step 9: Write all generated files

Write the files generated in Steps 4–6 to the target repo:
- `<target>/.coordination/modules.yaml` (confirmed in Step 4)
- `<target>/CLAUDE.md` or the prepended sections (confirmed in Step 5)
- `<target>/.github/CODEOWNERS` (from Step 6)

### Step 10: Create branch and commit

1. Create and check out a new branch:
   ```bash
   git -C <target> checkout -b chore/add-agent-ci-scaffolding
   ```
2. Stage all new files (by name, never `git add -A` to avoid catching unrelated untracked files):
   ```bash
   git -C <target> add .coordination/ .github/PULL_REQUEST_TEMPLATE.md .github/ISSUE_TEMPLATE/ .github/CODEOWNERS .claude/skills/ CLAUDE.md
   ```
3. Show the user what will be committed:
   ```bash
   git -C <target> status
   ```
4. Confirm: "Ready to commit these files. Proceed?"
5. Commit:
   ```bash
   git -C <target> commit -m "chore: add agent-ci coordination scaffolding

   - CLAUDE.md with coordination protocol
   - .coordination/ with manifest schema and module map
   - .github/ with PR template, issue templates, and CODEOWNERS
   - .claude/skills/ with all six coordination skills

   Skills-only / advisory model — no GitHub Actions enforcement is
   installed. See CLAUDE.md for the three-skill flow."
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

   Bootstraps this repo with the agent-ci coordination system. Adds branch/manifest discipline and six coordination skills. **Advisory only — no GitHub Actions enforcement is installed.**

   ## What's included

   - **CLAUDE.md** — coordination protocol, branch naming, PR rules, forbidden patterns
   - **.coordination/schema.yaml** — manifest validation schema
   - **.coordination/modules.yaml** — path → module mapping for this repo
   - **.github/CODEOWNERS** — auto-review routing
   - **.github/PULL_REQUEST_TEMPLATE.md** — PR body format
   - **.github/ISSUE_TEMPLATE/** — feature and bug templates
   - **.claude/skills/** — `claim-issue`, `coordination-check`, `start-work`, `manifest-update`, `create-pr`, `init`

   ## What's deliberately NOT included

   - No `manifest-enforcement.yml` / `manifest-refresh.yml` / `collision-dashboard.yml`
   - No `claude-review.yml` / `claude-dispatch.yml`

   The kit is skills-only by design. Earlier versions shipped these workflows; real usage in two repos found they added more friction than safety. If a concrete failure mode demands enforcement later, add the specific workflow for the specific problem.

   ## Before merging

   - [ ] Review and customize CLAUDE.md (especially Forbidden patterns)
   - [ ] Fill in real GitHub usernames in CODEOWNERS if placeholders were used
   - [ ] Review modules.yaml and adjust module boundaries if needed
   - [ ] Configure branch protection on `main`: require ≥1 approval, require linear history, require branches up-to-date

   ## After merging

   The five-skill flow is usable immediately. Day one: run `coordination-check` before your first piece of work.
   EOF
   )"
   ```

### Step 11: Print post-setup checklist

After the PR is open, print a numbered checklist of remaining manual steps:

```
✓ Draft PR open: <pr-url>

Manual steps remaining:

  [ ] 1. Configure branch protection on `main`
         Settings → Branches → Add rule → main
         Required: pull request before merging (≥1 approval),
                   require branches up to date, require linear history

  [ ] 2. Fill in .github/CODEOWNERS with real usernames
         (only if team members were deferred during init)

  [ ] 3. Review and finalize CLAUDE.md before the team reads it
         Especially the "Forbidden patterns" section

  [ ] 4. Review .coordination/modules.yaml
         Adjust module mappings as your repo structure evolves

The coordination skills are usable immediately — no external services
or secrets required.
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
