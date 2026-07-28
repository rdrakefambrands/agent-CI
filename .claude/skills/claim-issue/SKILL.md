---
description: "Claim a GitHub issue before starting work: verify it isn't already assigned, assign it to the current user, confirm the acceptance criteria are clear, and suggest the coordination-check and start-work skills as next steps."
---

# Claim Issue Skill

Lightweight issue intake. Ensures nobody else is working on the issue, verifies the acceptance criteria are specific enough to execute against, and sets up the next steps.

## Trigger conditions

- User says "claim issue N", "pick up issue N", "take issue N"
- User says they want to start working on a specific issue number
- During weekly triage when an issue is being assigned

## Do not use when

- The issue is already assigned to the user (just run `coordination-check` and `start-work`)
- The user is browsing issues or triaging without intending to start immediately

## Workflow

### Step 1: Fetch the issue

```bash
gh issue view <issue-number> --json number,title,body,assignees,labels,state
```

Check the issue state: if closed, report it and stop.

### Step 2: Check assignment

If the issue is already assigned:
- If assigned to the current user: "Issue #N is already assigned to you. Run `coordination-check` then `start-work` to begin."
- If assigned to someone else: "Issue #N is assigned to `@<username>`. Are you sure you want to take this? (yes / no)"

If unassigned, continue.

### Step 3: Check routing label

Verify the issue carries one pipeline routing label — the same vocabulary the
agent workflows use: `agent:auto-fix`, `agent:needs-input`, or `agent:hold`.
(`area:*` labels are optional routing tags — note them if present, never
require them.)

If none is present:
```
Issue #N has no agent-pipeline routing label
(agent:auto-fix / agent:needs-input / agent:hold).

You're claiming it for a human-driven session — adding `agent:hold` marks it
off-limits to the autonomous pipeline while you work.

Add agent:hold, or claim without labeling? (hold / claim-anyway)
```

If the user wants the label:
```bash
gh issue edit <issue-number> --add-label "agent:hold"
```

### Step 4: Review acceptance criteria

Display the issue title and body. Then evaluate the acceptance criteria section specifically.

Ask yourself: are the acceptance criteria testable and specific?

**Good:** "The export endpoint returns a 202 with a job ID when the result set exceeds 10k rows."
**Bad:** "Exports work better."

If the criteria look vague or missing, flag it:
```
⚠ Acceptance criteria may need refinement before this is ready to execute.
Current: "<criteria text>"

Suggested improvement: <specific, testable rewrite>

Proceed anyway or refine the issue first? (proceed / refine)
```

If the user wants to refine, open an editor:
```bash
gh issue edit <issue-number>
```

### Step 5: Assign the issue

```bash
gh issue edit <issue-number> --add-assignee @me
```

Confirm: "Assigned #N to you."

### Step 6: Suggest next steps

```
Issue #<N>: "<title>"
Assigned to you ✓

Recommended next steps:
  1. Run coordination-check on the files this touches
     ("check for collisions on <touched-files-from-issue>")

  2. Once clear, run start-work
     ("start work on issue <N>")
```

If the issue has a "Touched files or modules" field filled in, include those file paths in the coordination-check suggestion.

## Example invocations

```
"claim issue 142"
"pick up issue 178"
"take issue 201 — I want to work on it today"
```
