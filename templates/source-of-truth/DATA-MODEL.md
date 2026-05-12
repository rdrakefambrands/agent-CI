# Data Model

> **Verification pending — populate from code.** Replace this marker with a one-line `Verified against <source> on YYYY-MM-DD.` note once the doc has been reconciled against the live codebase (or live DB, where applicable).

[1-paragraph summary: which database, which ORM (if any), how many tables, where the schema source-of-truth lives in code. Note the schema name and any DB-specific quirks (pooler requirements, naming conventions).]

**Schema source of truth in code:** [`<file>`](../../<file>)
**Migration directory:** [`<dir>`](../../<dir>)

---

## Enums

> **Guidance:** List each enum, its allowed values, and where it's defined. Cite file:line.

| Enum | Values | Defined in |
|---|---|---|
| `[enum_name]` | `[value1]` \| `[value2]` \| `[value3]` | [`<file>:<line>`](../../<file>) |
| `[enum_name]` | `[value1]` \| `[value2]` | [`<file>:<line>`](../../<file>) |

---

## Core Tables

> **Guidance:** One section per significant table. Include: purpose, key columns, FKs, unique constraints, JSONB shape if applicable, and any quirks. Lift the column list directly from the schema file — don't paraphrase.

### `[table_name]`

[1–2 sentences on what this table holds and how it's used.]

| Column | Type | Notes |
|---|---|---|
| `id` | uuid | PK |
| `[col]` | [type] | [FK / unique / default / quirks] |
| `[col]` | [type] | |

**Relationships:**
- FK `[col]` → `[other_table].id` ([cascade / set null])

**Quirks / gotchas:**
- [e.g., `is_active` filter must be applied on reads — soft-delete pattern]

---

### `[table_name]`

[Repeat the section per table.]

---

## Indexes

| Table | Index | Purpose |
|---|---|---|
| `[table]` | `[index_name]` on `[cols]` | [why] |

---

## Migration History

> **Guidance:** Brief chronological notes on major schema changes. Reference the migration file. Useful when debugging schema drift between branches.

| Migration | Date | What changed |
|---|---|---|
| `[0001_xxx.sql]` | [YYYY-MM-DD] | [initial schema] |
| `[0002_xxx.sql]` | [YYYY-MM-DD] | [added X column / created Y table] |

---

## Schema Drift (code vs live DB)

> **Guidance:** Only fill in if you've reconciled the local schema against a live database. Document anything in code that hasn't been applied yet, or anything in the live DB that isn't in code. Mark `Verification pending` if you haven't checked.

- [e.g., Table `request_events` is declared in `schema.ts:200` but not yet applied to production — migration `0019` pending.]

---

## Security Posture

> **Guidance:** Document RLS / row policies / access control at the DB layer if applicable. Otherwise note "No DB-level security policies — access controlled at the application layer."

[summary]
