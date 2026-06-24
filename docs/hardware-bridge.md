# Hardware Bridge Contract

## Goal

The hardware bridge isolates device-facing volatility from the deterministic LÖVE game runtime.

## Framing

- Transport is a local newline-delimited UTF-8 stream.
- Each line is a single JSON object.
- Every message includes `protocol_version` and `timestamp_ms`.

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
