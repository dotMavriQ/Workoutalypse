# Hardware Bridge Contract

## Goal

The hardware bridge isolates device-facing volatility from the deterministic LÖVE game runtime.

## Framing

- Transport is a local newline-delimited UTF-8 stream.
- Each line is a single JSON object.
- Every message includes `protocol_version` and `timestamp_ms`.

## Compatibility policy

- Additive fields may ship inside the current protocol version if existing consumers remain valid.
- Breaking field, meaning, or lifecycle changes must bump `protocol_version`.
- Bridge producers, game-side validation, docs, and replay fixtures should move together in the same pull request.

## Message kinds

### Device status

```json
{
  "kind": "device_status",
  "protocol_version": 1,
  "timestamp_ms": 1000,
  "device": "ringcon",
  "state": "ready",
  "reason": "Ring-Con stream healthy."
}
```

Valid states:

- `disconnected`
- `searching`
- `ready`
- `error`

### Sample

```json
{
  "kind": "sample",
  "protocol_version": 1,
  "timestamp_ms": 1016,
  "device": "ringcon",
  "sequence": 12,
  "tension": 0.83
}
```

Rules:

- `sequence` is an integer and increases monotonically.
- `tension` is normalized to the `0.0` to `1.0` range before the game consumes it.

### Bridge error

```json
{
  "kind": "bridge_error",
  "protocol_version": 1,
  "timestamp_ms": 1500,
  "code": "BRIDGE_TIMEOUT",
  "message": "Bridge heartbeat timed out.",
  "fatal": false
}
```

## Lifecycle

1. Emit `device_status` as the bridge starts and searches for hardware.
2. Emit `device_status` with `ready` once the Ring-Con stream is healthy.
3. Emit ordered `sample` messages while input is live.
4. Emit `bridge_error` when the stream is degraded or invalid.
5. Emit `device_status` with `error` only when the device state itself is no longer trustworthy.

## Game-side expectations

- Validate every incoming message.
- Surface bridge state and recent failure context in the shell.
- Log bridge messages as gameplay events so sessions stay replay-friendly.

## Linux hardware producer

The first hardware producer is a Python HID bridge at `scripts/ringcon_bridge.py`.

### What it targets

- the **right Joy-Con**
- paired over **Bluetooth HID**
- seated in the **Ring-Con**

The Ring-Con is passive. The bridge talks to the Joy-Con, switches its MCU into Ring-Con mode, then reads the strain byte from input reports.

### Output behavior

- writes append-only NDJSON to the configured output file
- emits `device_status` while searching, initializing, ready, or disconnected
- emits `bridge_error` on transport failures
- emits normalized `sample` messages where `tension = raw_strain / 0x14`

### Setup

```bash
python -m venv .venv-bridge
source .venv-bridge/bin/activate
pip install -r scripts/requirements-ringcon-bridge.txt
python scripts/ringcon_bridge.py --output /tmp/workoutalypse-bridge.ndjson
```

Then run the game against the same file:

```bash
WORKOUTALYPSE_BRIDGE_SOURCE=/tmp/workoutalypse-bridge.ndjson love .
```

### Notes

- If no paired right Joy-Con is found, the bridge stays in `searching`.
- If Ring-Con init fails, the bridge emits `error` and retries discovery.
- The current bridge is Linux-desktop focused and intentionally minimal: right Joy-Con strain first, leg-strap support later.

## Certification

Use `docs/hardware-certification.md` to sign off hardware-facing changes before treating them as slice-ready.
