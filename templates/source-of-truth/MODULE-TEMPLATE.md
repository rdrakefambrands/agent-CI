# [DOMAIN_TITLE]

> **Verification pending — populate from code.** Replace this marker with a one-line `Verified against <source> on YYYY-MM-DD.` note once the doc has been reconciled against the live codebase.

[One- or two-paragraph summary: what this subsystem does, where its main code lives, why it exists. Cite entry-point files with `file_path:line_number` references.]

---

## Overview

[A few sentences on the high-level shape: what flows through this subsystem, who calls it, what it produces. Avoid restating what's in the intro.]

**Entry points:**
- [`<file>`](../../<file>) — [one-line purpose]
- [`<file>`](../../<file>) — [one-line purpose]

---

## Implementation

> **Guidance:** Tables work best for reference material. Pick the categories that fit — the list below is suggestive, not prescriptive.

### [Concept / object / state]

| [Column 1] | [Column 2] | [Notes] |
|---|---|---|
| [item] | [...] | [...] |
| [item] | [...] | [...] |

### [Another concept]

| [...] | [...] | [...] |
|---|---|---|

---

## Conventions

> **Guidance:** List the rules that callers / contributors must follow. Each entry should be specific enough to be verifiable.

- [Convention 1 — where it's enforced + why]
- [Convention 2 — where it's enforced + why]

---

## Gotchas

> **Guidance:** Subtle behaviors, hidden invariants, things that have bitten developers before. Add to this section whenever something surprises you.

- **[Gotcha title]** — [what happens, why, how to avoid]
- **[Gotcha title]** — [what happens, why, how to avoid]

---

## References

- Coordination module name(s) in [`.coordination/modules.yaml`](../../.coordination/modules.yaml): `[module-name]`
- Related source-of-truth docs:
  - [`[OTHER-DOC].md`](OTHER-DOC.md) — [why related]
- Code entry points: listed in [Overview](#overview)
