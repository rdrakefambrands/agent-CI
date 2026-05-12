# Agent-CI Kit

This repo is a bootstrapper for the agent-ci coordination system. It contains the canonical versions of six coordination skills and the `init` flow that installs them into a target repo. See [README.md](README.md) for the full pitch.

## What this repo is

- `.claude/skills/` — the six coordination skills, including `init`
- `templates/` — files that `init` copies and customizes into target repos
- `README.md` — the methodology, the quick start, the rationale for what's intentionally absent

This is **not** a typical application repo. The coordination skills here (`coordination-check`, `start-work`, etc.) are for use in target repos, not for coordinating work on this kit itself.

## Working on the kit

Standard git workflow: branch, commit, PR. No `.coordination/<branch>.yaml` manifests — that machinery is for target repos.

- The `init` skill IS meant to run from here, pointed at a target repo path.
- The other coordination skills travel with the target repo. Don't run them against the kit.
- When you change a skill, test it against a real target repo before merging.

## Key paths

- `.claude/skills/init/` — the entry point; reads from `templates/` and writes to a target repo
- `.claude/skills/<other>/` — operational skills that get copied to target repos
- `templates/CLAUDE.md` — the root CLAUDE.md template deployed to target repos (has placeholders)
- `templates/coordination/schema.yaml` — the manifest schema
- `templates/github/` — PR template, issue templates, CODEOWNERS skeleton

## Lean by design

This kit deliberately ships no GitHub Actions workflows. Two repos that use it tried the workflow-enforced variant and removed it. If you're tempted to add enforcement back, do it in a specific target repo for a specific failure mode — don't bake it into the kit.
