# [Runbook Title]

> **Status:** [draft / current / deprecated] · **Last verified:** YYYY-MM-DD · **Owner:** [team or person]

[1–3 sentence summary: what this runbook covers and when to consult it. If there's a happy-path automation that usually handles this, mention it here.]

## TL;DR

```bash
# The fast path — copy-paste-ready
[command]
```

[Optional: one-line confirmation of what success looks like.]

---

## When to consult this runbook

- [Trigger 1 — concrete situation that brings someone here]
- [Trigger 2]
- [Trigger 3]

## Prerequisites

- [Tool / access / credential needed]
- [Permission level required]
- [Environment expectations]

## Happy path

> **Guidance:** Numbered steps. Each step should be a single, atomic action with verifiable output. Cite file paths or command outputs where it helps.

1. **[Step]** — [what to do]
   ```bash
   [command]
   ```
   Expected: `[output indicator]`

2. **[Step]** — [what to do]

3. **[Verification]** — [how to confirm the operation worked]

## Failure modes

> **Guidance:** What can go wrong, how to tell, and what to do. One subsection per common failure.

### [Failure mode 1]

**Symptom:** [What you see / what's broken]
**Likely cause:** [...]
**Fix:**
```bash
[command]
```

### [Failure mode 2]

**Symptom:** [...]
**Likely cause:** [...]
**Fix:** [...]

## Rollback

[How to undo this operation if something went wrong partway through. If rollback is destructive or has side effects, note them prominently.]

## Reference

- Related runbooks: [link]
- Source-of-truth docs: [link to `docs/source-of-truth/...`]
- External docs: [vendor links if applicable]

---

> **Maintenance note:** Update the "Last verified" date and `Status` field at the top whenever you successfully run this procedure. If a step changes, update the runbook in the same PR as the code change — see the SELF-HEALING RULES section of [`CLAUDE.md`](../../CLAUDE.md).
