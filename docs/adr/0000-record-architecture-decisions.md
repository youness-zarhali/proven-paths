# 0000: Record architecture decisions

- **Status:** accepted
- **Date:** 2026-12-29

## Context

Proven Paths grows one decision at a time, and many of those decisions are hard to reverse: CIDR plans, module interfaces, the account model. Months later, the code shows *what* was chosen but not *why*, which options were rejected, or what evidence supported the choice.

## Decision

Record every significant decision as an Architecture Decision Record in `docs/adr/`:

- One numbered sequence for the whole platform (`NNNN-short-title.md`), never one per article.
- Each record has: status, date, context, options, decision, consequences, and **what would change my mind**.
- Each record links the experiment that justified it, when there is one.
- Records are superseded, never rewritten. A new record points to the one it replaces, and the old one gets `Status: superseded by NNNN`.

## Consequences

- A one-way door needs an ADR before the code (see `CONTRIBUTING.md`).
- The history of the platform is readable in one folder, including the decisions that turned out wrong.
- "What would change my mind" gives each decision an explicit trigger to revisit it.
