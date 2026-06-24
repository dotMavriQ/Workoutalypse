# ADR 0002: Treat replayable raw events as the source of truth

- **Status:** Accepted

## Context

Workoutalypse needs tuning, analytics, and debugging evidence that survives hardware noise and runtime refactors.

## Decision

Record append-only JSONL session events and derive summaries from replay instead of trusting live runtime aggregates as the primary source.

## Consequences

- Deterministic regressions can be caught with a golden replay corpus.
- Player-facing summaries and offline analysis stay aligned.
- Breaking event or summary changes must update fixtures and docs together.
