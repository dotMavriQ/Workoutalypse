# ADR 0001: Separate the game runtime from hardware I/O

- **Status:** Accepted

## Context

Ring-Con access is volatile, platform-specific, and likely to change faster than combat or UI logic.

## Decision

Keep the LÖVE application responsible for simulation, UI, content, analytics, and replay. Keep hardware access in a separate local bridge process that emits normalized NDJSON messages into the game.

## Consequences

- Device instability stays outside deterministic combat code.
- Hardware producers can evolve without rewriting battle state.
- Replay and test coverage can stay meaningful without live hardware attached.
