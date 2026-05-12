# Backlog

> **Last reviewed:** YYYY-MM-DD

Lightweight running list of known work, grouped by intent. **This is not a replacement for GitHub Issues** — issues are the source of truth for tracked work with assignees, labels, and discussions. The backlog captures the broader picture: things we *want* to do but haven't yet ticketed, and things we've deliberately deferred.

Update this doc when you discover new work, finish work, or change the priority of existing work. Stale backlogs are worse than no backlog.

---

## Now

> Work the team is actively pursuing this week / sprint. If an item is here, there should be a corresponding GitHub Issue.

- [ ] [Item] — [one-line context, link to issue]
- [ ] [Item] — [...]

## Next

> Up next once Now items land. Generally still scoped enough to start, but not committed to.

- [ ] [Item] — [one-line context]
- [ ] [Item] — [...]

## Later

> Known want-to-haves, recurring tech debt, longer-running themes. May not be scoped yet.

- [ ] [Theme or item] — [why it matters]
- [ ] [...]

## Deferred / Not doing

> Decisions made *not* to pursue something. Record briefly so the question doesn't get re-litigated every quarter.

- [Item] — [date] — [reason]

## Recently shipped

> The last few significant landings, kept here for context. Older items can be cleared as they age out.

- [YYYY-MM-DD] [What shipped] — [link to PR or release]
- [...]

---

## Maintenance

- Review during sprint planning / monthly retro — move items between sections, prune `Deferred` entries older than 12 months
- When an item ships, move it to `Recently shipped` rather than deleting (provides historical context for ~3 months)
- If you're unsure whether something belongs in `Later` vs an ADR, ask: *"Is this a decision we're putting off, or work we're putting off?"* Decisions → ADR. Work → Backlog.
