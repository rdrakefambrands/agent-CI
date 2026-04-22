# Agent-CI Kit

This is the agent-ci kit repo — a reusable tool for bootstrapping other repositories with the full agent-ci coordination system.

## What this repo is

This repo contains:
- `.claude/skills/` — coordination skills, including `init` which bootstraps target repos
- `templates/` — files that `init` copies and customizes into target repos
- `*.md` docs — the methodology and system design reference

This is NOT a typical application repo. The skills here are for setting up OTHER repos, not for coordinating work on this repo itself.

## Working in this repo

When making changes to skills or templates:
- The `coordination-check`, `start-work`, `manifest-update`, and `create-pr` skills are for use in TARGET repos, not here
- Do not create `.coordination/` manifests for work done in this repo
- Standard git workflow applies: branch, commit, PR — but without the coordination overhead that target repos use

The `init` skill IS meant to be run from here, pointed at a target repo path.

## Key directories

- `.claude/skills/init/` — the entry point; reads from `templates/` and deploys to a target repo
- `.claude/skills/` (all others) — operational skills that get copied to target repos
- `templates/CLAUDE.md` — the root CLAUDE.md template deployed to target repos (has placeholders)
- `templates/coordination/schema.yaml` — the manifest schema; edit carefully, it validates all manifests
- `templates/github/workflows/` — the five GitHub Actions workflows deployed to target repos

## Updating skills or templates

Changes here propagate to new `init` runs. Repos already bootstrapped need to be updated manually (or re-run the parts of `init` that copy skills). When making meaningful changes, bump the version comment at the top of the relevant SKILL.md and note what changed.

## Docs

The numbered `.md` files at the root are the methodology reference. Read them in order the first time:
- `01-methodology.md` — the working methodology (branches, PRs, rituals)
- `02-coordination-system.md` — manifest spec and coordination-check detail
- `03-claude-md-and-skills.md` — CLAUDE.md hierarchy and skill catalog design
- `04-github-actions.md` — all five workflows, branch protection, CODEOWNERS, secrets
- `05-rollout-checklist.md` — week-by-week rollout tasks with exit criteria
