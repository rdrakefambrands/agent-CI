# The Working Methodology

This document describes the target end state of how the team operates. It's the shared reference for "how we do work here." The other docs in this plan describe the mechanisms that make this methodology possible; this doc describes the methodology itself.

## The operating model in one sentence

Every unit of work is a GitHub issue, every change lands in main through a short-lived feature branch with a pull request, every PR gets both automated review from Claude and approval from one human teammate who was not the author, and the distinction between "human wrote it," "human paired with Claude," and "Claude wrote it autonomously" is visible at every step.

## Work intake

No work starts without a GitHub issue, including work you'd normally "just do." This sounds heavy for three people but it's the anchor that makes agent workflows coherent. An issue gives Claude a durable artifact to read, gives humans a place to refine the prompt before dispatching, and gives you a history of what was done and how.

### Issue template requirements

Every issue uses a template with these fields, all required:

- **Problem statement.** One or two sentences describing what's wrong or what's needed.
- **Acceptance criteria.** Testable and specific. "The export endpoint returns a 202 with a job ID when the result set exceeds 10k rows" is acceptance criteria. "Exports work better" is not.
- **Touched files or modules, if known.** A best guess; it's allowed to be wrong.
- **Test strategy.** What kinds of tests will verify this — unit, integration, manual QA, none needed.
- **Size estimate.** Small (under a day), medium (one to three days), large (more than three days).

### Required labels

Two labels route the work:

**Autonomy label.** One of `agent:solo`, `agent:pair`, or `agent:none`.

`agent:solo` means the issue is well-specified enough that someone can tag `@claude` and trust the output with review. Typical candidates: test additions, small refactors, documentation updates, dependency bumps, bug fixes with a known root cause.

`agent:pair` means a human will drive with Claude Code locally. Typical candidates: features, anything with design ambiguity, anything touching authentication or payments.

`agent:none` means a human writes this without delegating to Claude. Typical candidates: architectural changes, anything where the constraint is judgment rather than execution.

**Domain label.** One of `area:frontend`, `area:api`, `area:infra`, or whatever taxonomy fits your app. Used for CODEOWNERS routing and for filtering the board.

### Weekly triage

Thirty minutes, once a week, synchronous. Go through new issues, apply labels, assign to a human owner. The owner is accountable for landing the change even if Claude writes it. Claude is never the assignee.

## Branching model

Trunk-based development with short-lived feature branches. Main is always deployable. No develop branch. No release branches unless you have a release train — which, at three people, you don't.

### Branch naming

Branch names encode origin, owner, and the issue, in that order. Three prefixes:

`human/<name>/<issue>-<slug>` for a human writing code directly, with or without Claude as an editor assistant.

`pair/<name>/<issue>-<slug>` for a human driving a Claude Code session where Claude is doing meaningful writing under their direction.

`claude/<issue>-<slug>` for branches the GitHub Action creates when someone dispatches an `@claude` task.

Examples: `human/alex/142-fix-timezone-bug`, `pair/jamie/156-add-export-feature`, `claude/161-backfill-missing-tests`.

The prefix makes it trivial to see how much work comes from each mode, which matters for tuning the system over time.

### Branch lifetime

Target: two working days from branch creation to merged PR. If a branch goes stale, the owner rebases from main daily — not merges, rebases, because squash-merge-to-main works cleanest with linear history.

If a piece of work will take longer than two days, it ships behind a feature flag and gets merged incrementally. Long-lived branches are where agent workflows cause the most pain: main moves under them, Claude operates on stale context, and the merge becomes expensive. Short branches are the single biggest lever for keeping agent workflows clean.

## Execution modes

### Solo agent mode

The assigned human opens the issue, confirms the acceptance criteria are crisp, and posts a comment starting with `@claude` and a refined prompt referencing the acceptance criteria, relevant files, and test strategy. The GitHub Action creates a `claude/<issue>-<slug>` branch, implements the change, runs tests, and opens a draft PR with a manifest.

The auto-review workflow runs on the PR. The assigned human reviews. If changes are needed, they either comment `@claude <follow-up>` on the PR or take the branch over locally and finish it themselves.

**Decision threshold:** if Claude's output needs more than two rounds of `@claude` revisions, take it over. More than two rounds usually means the issue wasn't specified well enough for solo-agent mode; the right fix is better issue hygiene, not more prompting.

### Pair mode

The human checks out a new branch locally and runs Claude Code in their terminal. They drive — deciding approach, reading the diff, catching where Claude is about to do something wrong. Claude is doing the typing. The human commits in logical chunks, not one giant Claude-generated commit, so the PR history is reviewable. They push, the manifest refresh workflow updates the manifest, they open the PR (or it opens as draft on first push). One of the other two humans reviews and approves.

### Human-only mode

The human writes the code. They might ask Claude questions in a separate context — "what does this error mean," "explain this library" — but Claude isn't writing the diff. The PR template has a checkbox for "Claude wrote code in this PR"; they leave it unchecked. Auto-review still runs; another human still reviews and approves.

### Why distinguish the modes

When something breaks in production, you want to know which mode produced it. Over six months you'll learn that, say, your solo-agent PRs are reliable for tests but concerning for business logic, and you can adjust the autonomy labels accordingly. The distinction isn't about blame — it's about calibration.

## The PR lifecycle

### PR template

Every PR uses a template with:

- **Linked issue.** Required. Enforced by CI if you want to be strict.
- **Autonomy mode.** Checkboxes for solo-agent, pair, human.
- **Summary of changes.** What changed and why.
- **Test evidence.** What was run, what passed.
- **Review focus.** What you specifically want the reviewer to look at.
- **Risk section.** Anything the author is uncertain about.
- **Manifest link.** Reference to `.coordination/<branch>.yaml`.

### What happens when a PR opens

Two things run automatically: your normal CI (tests, lint, typecheck) and Claude's auto-review workflow, which posts a comment with findings. The auto-review is informational, never blocking. It's there to surface issues faster, not to gate merges.

### Reviewer responsibilities by mode

For **human-only** PRs, review normally — logic, design, tests.

For **pair mode** PRs, trust the human's judgment on approach but scrutinize diff quality. Pair sessions can produce verbose or scattered changes.

For **solo-agent** PRs, read every line. Claude can produce code that compiles, passes tests, and is still subtly wrong in ways a glance won't catch. Solo-agent PRs get the most careful human review, not the least.

### Merge conditions

A PR is mergeable when:

1. CI is green.
2. Claude's auto-review has posted (even if it flagged things — flags are informational).
3. Exactly one non-author human has approved.
4. All review comments are either addressed or explicitly acknowledged.
5. The branch is up-to-date with main (rebase, not merge-commit).
6. The manifest is valid and up-to-date (enforced by the manifest-enforcement workflow).

No self-approval, even for trivial changes. With three people this occasionally means waiting a few hours for a review; the discipline is worth more than the time saved.

### Merge strategy

Squash-and-merge. One PR becomes one commit on main. The commit message is the PR title plus a reference to the issue. This keeps main's history readable and makes reverts clean.

## Coordination protocol

The coordination system is the subsystem that prevents two people from stepping on each other's work. Full technical spec lives in [`02-coordination-system.md`](./02-coordination-system.md); the methodology rule is simple:

**Before starting any coding session, run the `coordination-check` skill.** It will tell you whether there are merged commits you haven't pulled that affect your intended files, open PRs that might collide, or branch drift you need to address.

**Before your first push on a new branch, open a draft PR with a manifest.** This makes you visible to other teammates' coordination checks within minutes, closing the race-condition window.

**Before merging, ensure the manifest reflects the final diff.** The `manifest-update` skill and the refresh workflow handle this mechanically; you just need to not skip it.

## Keeping out of each other's way

This is the hard part with three people on one app, and where the coordination system earns its keep.

**Scope isolation through issues.** Issue assignment is a soft lock. If you're assigned issue 142, nobody else starts work that touches the same files without coordinating. The weekly triage catches violations.

**CODEOWNERS as routing, not ownership.** Each of you is the default reviewer for a domain. This auto-requests the right reviewer but doesn't restrict who can touch what. Claude is never in CODEOWNERS.

**Daily rebase discipline.** First thing each morning, every active branch rebases from main. Conflicts get resolved then, not at merge time.

**Feature flags for cross-cutting changes.** If a change touches code others are actively in, ship it dark behind a flag and enable it later. This is the pressure-release valve that lets short branches work.

## Rituals and cadence

Less ceremony than you'd think, more than zero.

**Weekly triage, 30 minutes, synchronous.** Before the week starts. Go through new issues, apply labels, assign.

**Daily async check-in, 2 minutes per person, in Slack.** What I merged yesterday, what I'm picking up today, any blockers. For agent workflows specifically, this surfaces "I'm going to `@claude` this whole chunk today" so someone else isn't about to start it manually.

**Weekly agent retro, 15 minutes, tacked onto triage.** One question: what did Claude do well this week, what did it do badly. Every friction becomes either a new CLAUDE.md rule or a new skill.

**Monthly metrics review.** How many PRs from each mode. Merge-without-edits rate on solo-agent. Revert rate by mode. You're looking for drift: if solo-agent quality is falling, something in CLAUDE.md or your skills has gone stale.

## When things go wrong

Clear revert policy matters more with agents in the loop because change volume goes up and so does the chance of a bad one slipping through.

**Any teammate can revert any merge within 24 hours of it landing, without asking.** Just open the revert PR, tag the original author, ship it. The original author then fixes forward in a new PR. This removes social friction around reverts. After 24 hours, reverts require a conversation because other work has probably built on top.

**Production incidents trace back to the origin mode.** If a solo-agent PR broke prod, that goes into the monthly review and probably means tightening autonomy labels for that area. If a human-only PR broke prod, that's normal incident response. "Claude wrote it" is never an excuse or a scapegoat; the human who merged it is accountable.

## Summary of non-negotiables

These are the rules that cannot be bent without breaking the system:

1. No work starts without an issue.
2. No commits directly to main. Ever. For anyone.
3. No self-approval on PRs.
4. Every branch has a manifest before its first push.
5. `coordination-check` runs at the start of every session.
6. The three branch-name prefixes are used correctly.
7. Squash-merge only; linear history on main.
8. One PR, one logical change.

Everything else in this doc is convention and can be adjusted based on what your team learns in the monthly review. These eight are load-bearing.
