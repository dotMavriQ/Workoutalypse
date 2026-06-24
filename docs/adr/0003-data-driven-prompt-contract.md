# ADR 0003: Keep combat prompts data-driven

- **Status:** Accepted

## Context

The combat loop will need frequent tuning long before the full RPG content set exists.

## Decision

Define attack and guard prompts in declarative Lua content and route combat resolution through that shared contract instead of scattering prompt logic across battle code.

## Consequences

- Prompt tuning stays reviewable and low-risk.
- Future content growth can happen without destabilizing core combat flow.
- Schema and fixture coverage must expand whenever prompt data contracts change.
