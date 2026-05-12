# 0001. Record architectural decisions

**Status:** Accepted
**Date:** [YYYY-MM-DD]
**Deciders:** [team or initial author]

## Context

We need a lightweight way to record significant architectural decisions so that future contributors (human or Claude) can understand *why* the code looks the way it does, not just *what* it does. Reading commit messages and PR descriptions doesn't surface design rationale efficiently, and decisions made in chat or meetings tend to evaporate.

## Decision

We will record architectural decisions in Architecture Decision Records (ADRs), one Markdown file per decision, stored in `docs/adr/`. Format: a small subset of [Michael Nygard's ADR template](https://cognitect.com/blog/2011/11/15/documenting-architecture-decisions) — `Status`, `Context`, `Decision`, `Consequences`.

### What counts as "architectural"

- A choice that's expensive to reverse later (data model, auth boundaries, third-party dependencies)
- A choice that shapes how future features will be built (state management pattern, API style, deployment topology)
- A choice that overrides an obvious default (and the reason matters six months from now)

Not every PR needs an ADR. Most don't. Reach for an ADR when you find yourself writing "the reason we did it this way" in a PR description for the third time.

### Process

1. Copy `_TEMPLATE.md` to a new file named `NNNN-short-slug.md` where `NNNN` is the next sequential number.
2. Fill in the four sections. Keep it short — most ADRs are under 200 lines.
3. Open it as a PR; team reviews and approves like any other change.
4. Once merged, the ADR is **immutable** in spirit — if a decision changes, write a new ADR that supersedes the old one rather than editing in place.

### Status values

- **Proposed** — drafted but not yet accepted
- **Accepted** — agreed upon, in effect
- **Deprecated** — no longer applies but kept for historical context
- **Superseded by [NNNN]** — a later ADR replaces this one

## Consequences

**Positive:**
- Decision rationale lives in the repo, where it can be read alongside the code it explains
- New contributors (and Claude in new sessions) have a place to reconstruct the "why" without bothering the original deciders
- Forces a moment of reflection before committing to expensive choices

**Negative:**
- Adds friction to making decisions — small but real
- ADRs can drift from current reality if not maintained (mitigated by the "supersede, don't edit" rule)
- Requires discipline to actually write them when warranted

**Neutral:**
- Format is intentionally minimal — anyone can write one in 15 minutes

## References

- [Documenting Architecture Decisions](https://cognitect.com/blog/2011/11/15/documenting-architecture-decisions) — Michael Nygard, 2011
- The template lives at [`_TEMPLATE.md`](_TEMPLATE.md)
