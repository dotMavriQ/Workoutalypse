# Workoutalypse

Workoutalypse is a DIY workout survival RPG in **Lua + LÖVE**. The target feel is an Earthbound-style RPG flow with short motion microgames deciding attack and guard outcomes.

## Vertical slice focus

The first playable slice is deliberately narrow:

- one overworld handoff into battle
- one enemy encounter
- one attack prompt
- one guard prompt
- lightweight calibration before combat
- graded results: **Fail / Good / Perfect**
- deterministic event logging for replay and tuning

## Design guardrails

- **Motion clarity and safety come first.**
- **Combat stays deterministic and replayable.**
- **Game logic and hardware I/O stay separated.**
- **UI scales cleanly at native desktop resolutions.**
- **Content stays data-driven in plain Lua tables.**

## Project layout

| Path | Purpose |
| --- | --- |
| `main.lua` | LÖVE entry point |
| `src/app.lua` | App shell and preview loop |
| `src/combat/` | Deterministic combat state |
| `src/content/` | Declarative encounter and prompt tuning data |
| `src/input/` | Calibration and motion classification |
| `src/analytics/` | Event logging and JSONL export |
| `src/hardware/` | Hardware bridge protocol contract |
| `src/shell/` | Deterministic scene flow shell |
| `src/ui/` | Layout tokens and battle composition helpers |
| `assets/` | Bundled presentation assets such as fonts |
| `tests/` | Deterministic simulation tests |
| `docs/` | Public architecture and UI notes |
| `.github/` | CI, templates, and PR workflow |

## Running locally

1. Install [LÖVE 11.x](https://love2d.org/).
2. Launch the prototype shell:

   ```bash
   love .
   ```

3. Run deterministic checks:

   ```bash
   lua tests/run.lua
   ```

## Local quality checks

```bash
make check
```

That runs formatting checks, static linting, deterministic replay-aware tests, Lua syntax checks, the Python bridge smoke gate, and public-surface sanity checks.

## Current prototype controls

- `Enter` advances the shell from **Title -> Calibration -> Battle** and from **Summary -> Title**
- `Enter` also captures the current calibration step while the calibration scene is active
- `Backspace` returns from **Calibration -> Title**
- `A` selects **Attack** during battle
- `G` selects **Guard** during battle
- `1`, `2`, `3` resolve the active prompt as **Fail**, **Good**, **Perfect** during battle
- `C` cycles the bridge connection state preview
- `V` injects a preview bridge sample line
- `X` injects a preview bridge error line
- `R` resets the full shell session

## Bridge contract preview

The local bridge contract is newline-delimited JSON. A stub emitter is included:

```bash
lua scripts/bridge_stub.lua
```

Replay a raw session log into a deterministic summary:

```bash
lua scripts/replay_session.lua path/to/session.jsonl
```

Feed demo bridge traffic into a live source file:

```bash
lua scripts/bridge_write_demo.lua /tmp/workoutalypse-bridge.ndjson
```

Run the shell against an external bridge source:

```bash
WORKOUTALYPSE_BRIDGE_SOURCE=/tmp/workoutalypse-bridge.ndjson love .
```

Run the experimental hardware bridge against a paired right Joy-Con:

```bash
python -m venv .venv-bridge
source .venv-bridge/bin/activate
pip install -r scripts/requirements-ringcon-bridge.txt
python scripts/ringcon_bridge.py --output /tmp/workoutalypse-bridge.ndjson
```

See `docs/hardware-certification.md` for the manual certification matrix before calling a hardware change slice-ready.

## Prompt grading contract

Attack and Guard prompts are defined as declarative Lua content. Each prompt specifies:

- command binding
- motion verb
- prompt text
- Fail / Good / Perfect outcomes

That keeps combat grading deterministic while letting prompt tuning live in data instead of being scattered through battle logic.

## Battle UI goals

The battle shell keeps enemy read space, player vitals, command state, and prompt focus visible at the same time. Prompt motion, outcome tiers, recent combat results, and a live tension read stay readable without collapsing the rest of the battle context.

## Typography and windowing

The current shell uses the bundled **VT323** font under the SIL Open Font License (`assets/fonts/VT323-OFL.txt`) as an original retro-inspired text direction. The goal is classic RPG readability and personality without directly copying Earthbound or any other game's proprietary UI assets.

## Summary screen goals

The post-battle summary should show:

- encounter outcome
- grade breakdown
- calibration success
- next-step status
- replay-backed session totals
