# Rollout Checklist

Week-by-week tasks to actually implement the plan. Each week has a clear objective, a list of concrete tasks, and exit criteria that must be met before moving to the next phase.

This is designed to be executed by the designated system owner with the other two teammates participating for specific decisions and reviews.

## Week 0: Prerequisites

**Objective:** Ensure the team is ready to begin. Nothing implemented yet.

**Tasks:**

- [ ] Designate one teammate as the system owner. This person will own CLAUDE.md, the skills, and the coordination system going forward. Accountability, not all the work.
- [ ] All three teammates read this plan (README plus the four detail docs).
- [ ] Team alignment meeting (60 minutes). Discuss the four key decisions in the README: risk profile, CODEOWNERS split, starting autonomy posture, merge strategy. Document decisions in a short team-decisions doc.
- [ ] Confirm one teammate has GitHub admin access on the repo.
- [ ] Obtain an Anthropic API key for GitHub Actions usage (separate from individual developer keys).

**Exit criteria:**
- System owner named.
- Team-decisions doc exists and everyone has read it.
- Admin access and API key are in hand.

## Week 1: Foundation part 1 — CLAUDE.md and branch protection

**Objective:** Establish the baseline rules and enforcement before any automation.

**Tasks:**

- [ ] Draft root `CLAUDE.md` using the template from `03-claude-md-and-skills.md`. Start from the template; customize the project-overview, style, and forbidden-patterns sections for your app.
- [ ] Review root CLAUDE.md as a team in a working session. 30-60 minutes. Expect disagreements; resolve them now.
- [ ] Commit root `CLAUDE.md` to main via a PR (the last PR that will ever merge without most of the rules in place).
- [ ] Configure branch protection on main per `04-github-actions.md`. Do this before the next phase; nothing else works if main isn't protected.
- [ ] Create `.github/CODEOWNERS` reflecting the domain split decided in Week 0.
- [ ] Create PR template at `.github/PULL_REQUEST_TEMPLATE.md`.
- [ ] Create issue template at `.github/ISSUE_TEMPLATE/` covering the fields described in the methodology doc.
- [ ] Install the Claude GitHub App on the repo.
- [ ] Add `ANTHROPIC_API_KEY` to repo secrets.

**Exit criteria:**
- Branch protection is active on main.
- Nobody can push directly to main, including admins.
- Root CLAUDE.md, CODEOWNERS, and templates are live.
- Claude GitHub App is installed.

## Week 2: Foundation part 2 — Auto-review and habit-building

**Objective:** Get the auto-review workflow running and let the team build habits around the basic flow.

**Tasks:**

- [ ] Create `.github/workflows/claude-review.yml` in review-only mode (no write permissions). Auto-review fires on every PR.
- [ ] Adopt the branch-naming convention for all new work. No more arbitrary branch names.
- [ ] Every PR this week uses the PR template, links its issue, and sets the autonomy checkbox correctly (most will be `human` or `pair` since skills don't exist yet).
- [ ] Team reviews auto-review quality daily. Each teammate keeps a short log: was Claude's review useful / wrong / noise. These notes feed into CLAUDE.md updates.
- [ ] End-of-week retro (15 minutes). Based on the week's log, update CLAUDE.md. Iterate on the forbidden-patterns, testing, and style sections.

**Exit criteria:**
- All new branches follow the naming convention.
- Every PR has auto-review running.
- CLAUDE.md has been updated at least once based on what the team learned.
- The team is comfortable with the base flow before adding complexity.

**Do not move to Phase 2 if the habit hasn't taken.** If branch naming is slipping, if people are still force-pushing, if PR templates are being ignored — stop and address these first. The coordination system relies on the base habits being solid.

## Week 3: Coordination part 1 — Manifests and enforcement

**Objective:** Introduce the manifest format and enforce it at the server.

**Tasks:**

- [ ] Create `.coordination/` directory at repo root.
- [ ] Write `.coordination/schema.yaml` with the manifest schema from `02-coordination-system.md`.
- [ ] Write `.coordination/modules.yaml` mapping your repo's path globs to module names. 30-minute exercise as a team.
- [ ] Create `.github/workflows/manifest-enforcement.yml`. Deploy in informational mode — it posts comments but doesn't fail the build yet.
- [ ] Create `.github/workflows/manifest-refresh.yml`. Set up the bot account / PAT. Test on a throwaway branch.
- [ ] Update root CLAUDE.md with the coordination protocol section (see template in `03-claude-md-and-skills.md`).
- [ ] One-time retrofit: write manifests for every currently-open branch. Script or manual, depending on how many. Commit to each branch.
- [ ] Team dry-run: each teammate manually creates a manifest for their next branch and pushes to verify manifest-refresh works.

**Exit criteria:**
- Every open branch has a valid manifest.
- Manifest-enforcement and manifest-refresh workflows are live.
- CLAUDE.md references the coordination protocol.

## Week 4: Coordination part 2 — Skills

**Objective:** Build the tier-1 skills so the coordination protocol is workable without memorization.

**Tasks:**

- [ ] Build `coordination-check` skill. Test with all three passes: merged commits, open PRs, branch drift. Verify output format matches `02-coordination-system.md`.
- [ ] Build `manifest-update` skill. Test that it correctly updates `files_touched` from diff.
- [ ] Build `start-work` skill. Test end-to-end: issue → branch → manifest → draft PR.
- [ ] Add the three skills to `.claude/skills/` and commit.
- [ ] Team training session (30 minutes). Each teammate runs through the happy path on a test issue: pick up issue, run `coordination-check`, run `start-work`, do trivial work, run `manifest-update`, open PR via `create-pr`, merge.
- [ ] Update CLAUDE.md to reference the skills and make their use expected.
- [ ] End-of-week retro. How did the skills feel? Update based on friction.

**Exit criteria:**
- Tier-1 skills work correctly end-to-end.
- Every teammate has used the skills at least twice on real work.
- Manifest-enforcement moves from informational to required (can be added to branch protection required checks).

## Week 5: Expansion part 1 — @claude dispatch on a limited path

**Objective:** Enable autonomous agent PRs on a low-stakes path and start gathering data.

**Tasks:**

- [ ] Decide which path gets `@claude` first. Recommended: `docs/`, internal tooling, or tests. Not production code paths.
- [ ] Create `.github/workflows/claude-dispatch.yml` with a paths filter restricting it to the chosen area.
- [ ] Update the issue template to clarify which issues are `agent:solo` candidates.
- [ ] Team picks 3-5 low-stakes issues from the backlog, labels them `agent:solo`, and dispatches with `@claude`.
- [ ] Track outcomes per PR: merged as-is / merged with edits / closed / reverted.
- [ ] End-of-week retro. Based on outcomes, decide whether to expand the path filter or tighten the autonomy rules.

**Exit criteria:**
- `@claude` dispatch works on the chosen path.
- At least 3 solo-agent PRs have been attempted with outcomes tracked.
- Decision documented on whether to expand the scope next week.

## Week 6+: Ongoing

**Objective:** Move into steady-state operations. Iterate based on data.

**Tasks (ongoing):**

- [ ] Weekly triage (30 minutes). New issues, labels, assignments.
- [ ] Weekly retro tacked onto triage (15 minutes). What did Claude do well / badly? Update CLAUDE.md and skills.
- [ ] Daily async check-in (2 minutes per person in Slack).
- [ ] Build tier-3 scaffolding skills based on demand. Don't speculate; build after the third repetition of a workflow.
- [ ] Monthly metrics review. PR counts by mode, merge-without-edits rate, revert rate, manifest drift rate.

**Optional additions:**

- [ ] Collision dashboard workflow (low cost, nice passive awareness).
- [ ] Additional `@claude` paths as trust grows.
- [ ] MCP server integrations for issue tracker, monitoring, docs.

## Metrics to track

These are the numbers to review monthly. Capture them in a shared doc or spreadsheet.

**PR volume by mode.** How many PRs this month were `human`, `pair`, `claude`? The ratio should shift gradually toward more `pair` and `claude` as trust builds, but not faster than the merge-without-edits rate supports.

**Solo-agent merge-without-edits rate.** Of the PRs Claude opened autonomously, what percentage were merged with zero human code changes? This is the trust signal. Falling rates mean CLAUDE.md or skills are stale.

**Revert rate by mode.** Of the PRs merged, how many were reverted within 24 hours? Should be near-zero for all modes. If one mode's revert rate is significantly higher, that mode's scope is too broad.

**Manifest drift rate.** How often does manifest-refresh detect a drift (i.e., the manifest was out of date when the workflow ran)? High rates mean the skills aren't running reliably.

**Time from PR open to merge.** Should be stable or improving. Growth suggests coordination overhead is too high.

**Auto-review signal rate.** Of Claude's auto-review comments this month, how many did human reviewers act on vs. ignore? Low action rates mean the review prompt needs tuning.

## Success criteria for the system as a whole

After 8-12 weeks of steady state, you should see:

- Zero direct pushes to main. Ever.
- Every PR has a valid manifest. Violations are rare and caught by enforcement.
- `coordination-check` catches real collisions before they become merge conflicts. Ask the team: in the last month, how many times did someone pull in changes they wouldn't have noticed without running the check?
- Solo-agent PRs merge without edits at a rate the team is comfortable with (target varies, but 60%+ is a reasonable aspiration for simple tasks).
- Nobody is complaining about the coordination overhead. It should be invisible — a habit, not a burden.
- CLAUDE.md and skills have been updated at least monthly. Static rules are drifting rules.

## Failure modes to watch for

**Skill rot.** Skills stop being used because their descriptions no longer trigger, or because they fail silently. Fix: monthly audit, delete unused skills.

**CLAUDE.md bloat.** Root CLAUDE.md grows past 200 lines and nothing in it gets followed. Fix: split into directory-scoped files, prune rules that aren't enforced.

**Manifest theater.** Manifests exist but are inaccurate because nobody runs `manifest-update` and the workflow refresh covers for it imperfectly. Fix: investigate the workflow, tighten the skill, or make manifests required (fail the build) if the team is ready for that strictness.

**Autonomy drift.** `@claude` gets used on issues that shouldn't have been `agent:solo` because the triage got lazy. Fix: revisit the autonomy label definitions in the monthly review.

**Owner burnout.** The designated system owner becomes a bottleneck because they're doing all the maintenance. Fix: formally rotate ownership quarterly, or distribute skill-maintenance by domain.

## When to stop the rollout

If after Week 4 the team is struggling with the base methodology — branch naming is slipping, PRs are being merged without manifests, coordination checks aren't being run — *stop and investigate*. The coordination system only works if the inputs are reliable. A team that's skipping the protocol will find it worse than useless, because stale manifests actively mislead.

Step back, remove complexity, rebuild the habit, and only then re-introduce the automation. It's better to have a working base methodology with no agent integration than an elaborate system that nobody follows.
