# Agent-CI Kit

A packaged implementation of an AI-first CI/CD methodology. Clone this repo, open Claude Code inside it, and run the `init` skill to bootstrap any target repository with the full coordination system.

## Quick start

**Prerequisites:**
- [Claude Code](https://claude.ai/code) installed and authenticated
- [`gh` CLI](https://cli.github.com/) installed and authenticated (`gh auth status`)
- `git` configured with your GitHub username

**To bootstrap a repo:**

```bash
git clone <this-repo-url>
cd agent-ci
claude  # open Claude Code in this directory
```

Then in Claude Code:
```
init /path/to/your/target-repo
```

The `init` skill will discover the repo's structure, ask four questions, generate all configuration files customized to that repo, and open a draft PR. Nothing is committed until you confirm.

**Skills available in this kit** (run from inside this directory):

| Skill | When to use |
|---|---|
| `init /path/to/repo` | First-time setup of any target repo |
| `coordination-check` | Check for collisions before starting work (also installed into target repos) |
| `start-work` | Create branch + manifest + draft PR (also installed into target repos) |
| `manifest-update` | Refresh manifest before pushing (also installed into target repos) |
| `create-pr` | Finalize and open a PR for review (also installed into target repos) |
| `claim-issue` | Claim a GitHub issue and validate its criteria (also installed into target repos) |

After `init` runs, all skills are installed into the target repo's `.claude/skills/`. Team members working in that repo don't need this kit — the skills travel with the repo.

---

# Agentic CI/CD Implementation Plan

This is the implementation plan for an AI-first CI/CD methodology for a three-person team working on a single application. The goal is a system where humans and Claude-based agents can work in parallel on the same codebase without stepping on each other, with every change flowing through a consistent, reviewable, and coordinated pipeline.

## What this system is

At its heart, the system is a coordination protocol expressed through four reinforcing layers. Every unit of work becomes a GitHub issue, every change lands through a short-lived feature branch with a pull request, every branch carries a structured manifest declaring what it touches, and every developer (human or agent) runs a coordination check before starting work to detect collisions with in-flight or recently-merged work. Human review gates the merge into main.

The novel piece of this design is the **coordination system** — a manifest file that each branch carries declaring the files and modules it touches, combined with a pre-session skill that checks three sources of potential conflict before any code is written. This is documented in detail in [`02-coordination-system.md`](./02-coordination-system.md).

## The four layers

**Instruction layer.** A hierarchy of `CLAUDE.md` files that tell Claude how your team works. Repo-root `CLAUDE.md` for shared conventions, directory-scoped `CLAUDE.md` for area-specific rules, and personal `~/.claude/CLAUDE.md` for individual preferences. Covered in [`03-claude-md-and-skills.md`](./03-claude-md-and-skills.md).

**Skills layer.** Reusable workflows stored in `.claude/skills/` at the repo root. The most important skills are the coordination skills (`coordination-check`, `manifest-update`, `create-pr`), followed by team-specific scaffolding skills that encode your common patterns. Covered in [`03-claude-md-and-skills.md`](./03-claude-md-and-skills.md).

**Automation layer.** GitHub Actions that enforce the protocol at the server: auto-review on every PR, `@claude` dispatch for issue-to-PR workflows, manifest validation on PR open, manifest refresh on push, and an optional collision dashboard. Covered in [`04-github-actions.md`](./04-github-actions.md).

**Coordination layer.** The manifest file format, the three-pass coordination check (merged commits, open PRs, branch drift), and the draft-PR-on-first-push discipline that closes race conditions. Covered in [`02-coordination-system.md`](./02-coordination-system.md).

## Document map

| File | Purpose |
|------|---------|
| [`01-methodology.md`](./01-methodology.md) | The target working methodology — branches, PRs, execution modes, rituals |
| [`02-coordination-system.md`](./02-coordination-system.md) | Manifest spec, coordination-check skill, race condition handling |
| [`03-claude-md-and-skills.md`](./03-claude-md-and-skills.md) | CLAUDE.md hierarchy and the initial skill catalog |
| [`04-github-actions.md`](./04-github-actions.md) | Workflows, branch protection, CODEOWNERS, secrets |
| [`05-rollout-checklist.md`](./05-rollout-checklist.md) | Week-by-week tasks to actually execute the plan |

Read them in order the first time. After that, treat the methodology doc as the shared reference and the others as specs for specific subsystems.

## Phased rollout at a glance

The full detail lives in [`05-rollout-checklist.md`](./05-rollout-checklist.md), but the shape is three phases over roughly five weeks.

**Phase 1 — Foundation (weeks 1-2).** Write the root `CLAUDE.md` together as a team. Set up branch protection on main. Deploy the auto-review GitHub Action in comment-only mode. Adopt the branch-naming convention and PR template. Don't build skills yet — spend the two weeks building the *habit* of the basic flow.

**Phase 2 — Coordination and skills (weeks 3-4).** Introduce the manifest file format. Build the three core coordination skills (`coordination-check`, `manifest-update`, `create-pr`). Deploy the manifest enforcement and refresh GitHub Actions. Enable `@claude` issue-to-PR on one low-stakes path (docs or internal tooling is the usual starting point).

**Phase 3 — Expansion (week 5+).** Add team-specific scaffolding skills based on the workflows you repeat most. Expand `@claude` to additional paths based on Phase 2 data. Optionally add the collision dashboard workflow. Start the monthly metrics review.

## Prerequisites before starting

Three things need to be true before Phase 1 starts, or the rest won't take.

**A designated owner.** One of the three of you needs to own this system — maintaining CLAUDE.md, updating skills, triaging agent behavior changes. Without an owner, it rots within a month. The owner doesn't have to do all the work; they just have to be accountable that it stays current.

**Team buy-in on the branch and PR rules.** The methodology only works if everyone follows it. If someone on the team is going to keep pushing directly to main "just this once," stop and fix that first. Branch protection will enforce this at the server, but the team needs to understand why.

**A repo admin willing to configure protections and install the GitHub app.** The initial setup requires admin access to install the Claude GitHub app, add secrets, and configure branch protection. Budget an hour for the admin on day one.

## Key decisions to make before Phase 1

These shape everything downstream and should be agreed before you write any CLAUDE.md content.

**What's your risk profile?** A production app handling user data or payments has different guardrails than an internal dashboard. This determines how aggressive the autonomy labels can be and which paths get the strictest human review.

**Who owns what area?** CODEOWNERS routing requires a default reviewer per domain. This doesn't mean only that person can touch the area — it means their review is auto-requested on relevant PRs. Agree on the split before configuring.

**How much agent autonomy are you starting with?** The three postures — review-only (Claude comments, humans write), assisted (humans drive with Claude in editors), agentic (Claude opens PRs from issues) — are all valid. Most teams start with review-only and expand gradually. Decide where you're starting so Phase 1 CLAUDE.md reflects that.

**What's your merge strategy?** This plan assumes squash-and-merge with linear history on main. If you prefer merge commits or rebase-merge, adjust the methodology doc accordingly but keep the "one PR, one logical change" discipline.

## What this plan does not cover

Deployment and release management. Observability and incident response. Security review beyond what auto-review catches. The actual content of your application's CLAUDE.md rules (those are yours to write; this plan tells you where they go and how they're structured).

If you want to extend this to cover those areas later, the layered structure makes it easy — they become additional skills, additional workflows, or additional sections in the methodology doc.
