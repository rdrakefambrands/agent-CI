# Contributing to [PROJECT_NAME]

Welcome. This project uses the **agent-ci coordination system** — a skills-driven workflow for humans and Claude Code working in parallel without stepping on each other.

## Before you write code

1. **Read [`CLAUDE.md`](CLAUDE.md)** — the team contract. Critical rules, conventions, forbidden patterns.
2. **Skim [`docs/source-of-truth/`](docs/source-of-truth/)** — the canonical reference for each subsystem you'll touch.
3. **Run `coordination-check`** in a Claude Code session before starting work. It surfaces merged commits, active overlapping PRs, and branch drift on the files you intend to touch.

## The three-skill flow

```
coordination-check → start-work → [write code] → create-pr
```

That's the whole required path. Two more skills are optional:
- `claim-issue` — when picking up a tracked GitHub issue
- `manifest-update` — when you want mid-session visibility before the PR is open

Full reference: [`docs/source-of-truth/AGENT-CI.md`](docs/source-of-truth/AGENT-CI.md) (if present) or the kit at [`github.com/rdrakefambrands/agent-CI`](https://github.com/rdrakefambrands/agent-CI).

## Branch naming

Three prefixes:
- `pair/<github-username>/<slug>` — Claude Code session (most common)
- `human/<github-username>/<slug>` — coding without Claude
- `claude/<slug>` — reserved for future `@claude` dispatch

Issue number prefix in the slug is optional. `pair/rdrake/142-fix-foo` and `pair/rdrake/fix-foo` are both valid.

## Commits

Conventional Commits: `type(scope): subject` — types: `feat`, `fix`, `refactor`, `test`, `docs`, `chore`. Keep subject under 72 characters. No trailing period.

`create-pr` will auto-generate Conventional Commit messages when it auto-commits dangling changes.

## PRs

- Link the issue with `Closes #N` in the body when applicable
- Squash-merge only. One logical change per PR.
- At least one non-author approval before merge (branch protection enforces this).
- Branch must be rebased on `main` before merge.
- Use the PR template at [`.github/PULL_REQUEST_TEMPLATE.md`](.github/PULL_REQUEST_TEMPLATE.md) — `create-pr` fills it for you.

## Documentation maintenance

When you change code, schema, or contracts, **update the relevant source-of-truth doc in the same PR**. This is the most-violated rule on most teams; if you only do one thing from this guide, do this one.

If a doc claim becomes outdated and you can't update it on the spot, flag the affected section as `Verification pending` rather than silently leaving the wrong claim in place.

## Found a bug, want to flag risk, want to suggest a feature?

Open an issue using one of the templates in [`.github/ISSUE_TEMPLATE/`](.github/ISSUE_TEMPLATE/).

## Questions

Start a discussion or ping the team. The fastest way to understand how this project works is to read `CLAUDE.md` end-to-end (≈200 lines) and skim the source-of-truth index — together that's about 20 minutes.
