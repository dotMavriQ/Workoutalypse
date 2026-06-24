# Architecture

## Runtime boundary

Workoutalypse is split into two runtime concerns:

1. the **LÖVE game application**
2. a separate **local hardware bridge**

The game application owns simulation, UI, content, analytics, and replay behavior. The bridge owns volatile device-facing work and emits normalized samples into the game.

The bridge contract is newline-delimited JSON with explicit device status, sample, and error messages. The game should treat transport as a stream of framed lines rather than binding itself to one specific local transport implementation too early.

Breaking bridge contract changes should bump the protocol version and update replay fixtures, bridge docs, and bridge producers in the same change.

## Deterministic combat

Combat logic should be reproducible from logged events alone. Hardware noise, timing jitter, and device-specific quirks should be normalized before they reach combat state.

## Deterministic shell flow

The shell should move through explicit scenes in a stable order:

1. `title`
2. `calibration`
3. `battle`
4. `summary`

Transitions should be explicit, replay-friendly, and resettable to a known baseline.

The calibration scene is a guided one-pass capture of neutral, compress, expand, and hold readings. The game should only promote those readings into the active profile when the full relationship validates cleanly.

## Content model

Game content should stay declarative wherever practical:

- encounters
- prompts
- move definitions
- UI text

That keeps tuning work low-risk and reviewable.

Prompt grading should be content-driven: the battle model resolves commands through prompt definitions that specify motion, copy, and outcome deltas for Fail / Good / Perfect.

## Logging

Session events are append-only and exportable as JSONL. Derived metrics should be produced from raw events rather than replacing them.

Replay and summary analysis should rebuild from raw JSONL events rather than depending on live runtime objects. That keeps recorded sessions inspectable, portable, and deterministic.

The post-battle summary scene should consume replay-derived totals so the player-facing result screen and offline analytics are reading from the same event source.

## Decision records

Stable architectural decisions live under `docs/adr/`. Update the relevant record when changing a durable contract instead of relying on branch lore.
