# Hardware Certification Matrix

Use this matrix before calling a hardware-facing change ready for the slice.

## Baseline environment

| Surface | Expected baseline |
| --- | --- |
| OS | Linux desktop |
| Controller | Paired right Joy-Con seated in Ring-Con |
| Bridge | `python scripts/ringcon_bridge.py --output /tmp/workoutalypse-bridge.ndjson` |
| Game | `WORKOUTALYPSE_BRIDGE_SOURCE=/tmp/workoutalypse-bridge.ndjson love .` |

## Required certification pass

| Area | Check | Expected result |
| --- | --- | --- |
| Discovery | Start the bridge with the Joy-Con unavailable | Bridge stays in `searching` without crashing |
| Initialization | Attach the paired right Joy-Con and Ring-Con | Bridge emits `ready` after init |
| Calibration | Complete neutral, compress, expand, hold | Calibration completes with a usable profile |
| Combat input | Resolve one attack and one guard prompt with live hardware | Battle consumes live samples and resolves prompts correctly |
| Disconnect handling | Interrupt the Joy-Con connection during bridge or gameplay | Error state is surfaced clearly and the bridge retries discovery |
| Replay | Save the resulting session JSONL and replay it | Replay summary matches the observed run outcome |

## Sign-off notes

- Record the date, Linux distribution, Bluetooth stack, and Joy-Con firmware if known.
- If a hardware bug is found, capture the replay file path and the bridge status sequence in the issue or PR notes.
