#!/usr/bin/env python3
"""External Ring-Con bridge process for Workoutalypse.

This process discovers the right Joy-Con over HID, switches it into Ring-Con
mode, then appends newline-delimited JSON bridge messages to the output file
consumed by the LÖVE shell.
"""

from __future__ import annotations

import argparse
import json
import os
import sys
import time

try:
    import hid  # type: ignore
except ImportError:  # pragma: no cover - exercised by runtime checks, not unit tests
    hid = None


NINTENDO_VID = 0x057E
JOYCON_R_PID = 0x2007
PROTOCOL_VERSION = 1
OUTPUT_LEN = 49
STRAIN_MAX = 0x14


class RingConInitError(RuntimeError):
    """Raised when the Joy-Con cannot be switched into Ring-Con mode."""


class TransportReadError(RuntimeError):
    """Raised when HID transport breaks during polling."""


def now_ms() -> int:
    return int(time.time() * 1000)


def crc8(data: bytes) -> int:
    crc = 0
    for byte in data:
        crc ^= byte
        for _ in range(8):
            if crc & 0x80:
                crc = ((crc << 1) ^ 0x07) & 0xFF
            else:
                crc = (crc << 1) & 0xFF
    return crc


def normalize_strain(raw: int) -> float:
    return max(0.0, min(1.0, raw / STRAIN_MAX))


def encode_message(message: dict) -> str:
    return json.dumps(message, separators=(",", ":"), sort_keys=True) + "\n"


def device_status(state: str, reason: str) -> dict:
    return {
        "device": "ringcon",
        "kind": "device_status",
        "protocol_version": PROTOCOL_VERSION,
        "reason": reason,
        "state": state,
        "timestamp_ms": now_ms(),
    }


def sample(sequence: int, raw_strain: int) -> dict:
    return {
        "device": "ringcon",
        "kind": "sample",
        "protocol_version": PROTOCOL_VERSION,
        "raw_strain": raw_strain,
        "sequence": sequence,
        "tension": normalize_strain(raw_strain),
        "timestamp_ms": now_ms(),
    }


def bridge_error(code: str, message: str, fatal: bool) -> dict:
    return {
        "code": code,
        "fatal": fatal,
        "kind": "bridge_error",
        "message": message,
        "protocol_version": PROTOCOL_VERSION,
        "timestamp_ms": now_ms(),
    }


class NdjsonWriter:
    def __init__(self, path: str):
        self.path = path
        self.handle = None

    def open(self) -> None:
        os.makedirs(os.path.dirname(self.path) or ".", exist_ok=True)
        self.handle = open(self.path, "w", encoding="utf-8", buffering=1)

    def write(self, message: dict) -> None:
        assert self.handle is not None, "writer must be opened before use"
        self.handle.write(encode_message(message))
        self.handle.flush()

    def close(self) -> None:
        if self.handle is not None:
            self.handle.close()
            self.handle = None


class JoyConDevice:
    def __init__(self, path: bytes):
        self.dev = hid.device()
        self.dev.open_path(path)
        self.packet_counter = 0

    def close(self) -> None:
        self.dev.close()

    def _next_counter(self) -> int:
        counter = self.packet_counter & 0x0F
        self.packet_counter += 1
        return counter

    def _write(self, payload: bytes) -> None:
        packet = list(payload.ljust(OUTPUT_LEN, b"\x00"))
        self.dev.write(packet)

    def read(self, timeout_ms: int) -> bytes:
        try:
            data = self.dev.read(362, timeout_ms)
        except OSError as exc:
            raise TransportReadError(str(exc)) from exc
        return bytes(data) if data else b""

    def send_subcommand(self, sub_id: int, data: bytes = b"") -> None:
        packet = bytearray(OUTPUT_LEN)
        packet[0] = 0x01
        packet[1] = self._next_counter()
        packet[2:10] = b"\x00\x01\x40\x40\x00\x01\x40\x40"
        packet[10] = sub_id
        packet[11 : 11 + len(data)] = data
        self._write(bytes(packet))

    def _send_and_wait(self, sub_id: int, data: bytes, check, timeout_s: float = 1.5, retries: int = 8) -> bytes:
        for _ in range(retries):
            self.send_subcommand(sub_id, data)
            deadline = time.time() + timeout_s
            while time.time() < deadline:
                report = self.read(timeout_ms=200)
                if not report:
                    continue
                if report[0] == 0x21 and check(report):
                    return report
        raise RingConInitError(f"subcommand 0x{sub_id:02x} did not confirm")

    def set_input_mode_standard(self) -> None:
        self._send_and_wait(0x03, bytes([0x30]), lambda report: len(report) > 14 and report[14] == 0x03)

    def enable_imu(self, value: int) -> None:
        self._send_and_wait(0x40, bytes([value]), lambda report: len(report) > 14 and report[14] == 0x40)

    def enable_mcu(self) -> None:
        self._send_and_wait(
            0x22,
            bytes([0x01]),
            lambda report: len(report) > 14 and report[13] == 0x80 and report[14] == 0x22,
        )

    def set_mcu_config(self, command: int, subcommand: int, mode: int, check, label: str) -> None:
        data = bytearray(38)
        data[0] = command
        data[1] = subcommand
        data[2] = mode
        data[37] = crc8(bytes(data[1:37]))
        try:
            self._send_and_wait(0x21, bytes(data), check)
        except RingConInitError as exc:
            raise RingConInitError(f"{label} failed") from exc

    def set_mcu_mode_ringcon(self) -> None:
        self.set_mcu_config(
            0x21,
            0x00,
            0x03,
            lambda report: len(report) > 22 and report[15] == 0x01 and report[22] == 0x03,
            "MCU mode Ring-Con",
        )

    def set_mcu_external_ready(self) -> None:
        self.set_mcu_config(
            0x21,
            0x01,
            0x01,
            lambda report: len(report) > 17 and report[15] == 0x09 and report[17] == 0x01,
            "MCU external-ready",
        )

    def probe_ringcon(self) -> None:
        self._send_and_wait(
            0x59,
            b"",
            lambda report: len(report) > 16 and report[14] == 0x59 and report[16] == 0x20,
            retries=10,
        )

    def set_ringcon_format_config(self) -> None:
        payload = bytearray(37)
        values = {
            11: 0x06,
            12: 0x03,
            13: 0x25,
            14: 0x06,
            19: 0x1C,
            20: 0x16,
            21: 237,
            22: 52,
            23: 54,
            27: 10,
            28: 100,
            29: 11,
            30: 230,
            31: 169,
            32: 34,
            35: 0x04,
            43: 0x90,
            44: 0xA8,
            45: 225,
            46: 52,
            47: 54,
        }
        for offset, value in values.items():
            payload[offset - 11] = value
        self._send_and_wait(0x5C, bytes(payload), lambda report: len(report) > 14 and report[14] == 0x5C)

    def enable_ringcon_polling(self) -> None:
        self._send_and_wait(
            0x5A,
            bytes([0x04, 0x01, 0x01, 0x02]),
            lambda report: len(report) > 14 and report[14] == 0x5A,
        )

    def set_ext_config(self) -> None:
        self._send_and_wait(
            0x58,
            bytes([0x04, 0x04, 0x12, 0x02]),
            lambda report: len(report) > 14 and report[14] == 0x58,
        )

    def init_ringcon(self) -> None:
        self.set_input_mode_standard()
        self.enable_mcu()
        self.set_mcu_mode_ringcon()
        self.set_mcu_external_ready()
        self.probe_ringcon()
        self.enable_imu(0x03)
        self.enable_imu(0x02)
        self.enable_imu(0x01)
        self.set_ringcon_format_config()
        self.enable_ringcon_polling()
        self.set_ext_config()


def find_right_joycon():
    if hid is None:
        raise RuntimeError("hidapi is not installed. Install dependencies from scripts/requirements-ringcon-bridge.txt.")

    devices = hid.enumerate(NINTENDO_VID, 0)
    for device in devices:
        if device.get("product_id") == JOYCON_R_PID:
            return device
    return None


def parse_ringcon_strain(report: bytes) -> int | None:
    if not report or report[0] not in (0x30, 0x31, 0x32):
        return None
    if len(report) <= 40:
        return None
    return report[40]


def run_bridge(args: argparse.Namespace) -> int:
    writer = NdjsonWriter(args.output)
    writer.open()

    if hid is None:
        writer.write(device_status("error", "hidapi is not installed for the hardware bridge process."))
        writer.close()
        return 1

    writer.write(device_status("searching", "Searching for paired right Joy-Con."))
    sequence = 0

    try:
        while True:
            info = find_right_joycon()

            if info is None:
                writer.write(device_status("searching", "Searching for paired right Joy-Con."))
                time.sleep(args.search_interval)
                continue

            device = None

            try:
                device = JoyConDevice(info["path"])
                writer.write(device_status("searching", "Right Joy-Con found; initializing Ring-Con mode."))
                device.init_ringcon()
                writer.write(device_status("ready", "Ring-Con stream healthy."))

                while True:
                    report = device.read(timeout_ms=args.read_timeout_ms)
                    if not report:
                        continue

                    raw_strain = parse_ringcon_strain(report)
                    if raw_strain is None:
                        continue

                    sequence += 1
                    writer.write(sample(sequence, raw_strain))
            except RingConInitError as exc:
                writer.write(device_status("error", f"Ring-Con init failed: {exc}"))
            except TransportReadError as exc:
                writer.write(bridge_error("HID_READ_FAILED", str(exc), True))
                writer.write(device_status("error", "Joy-Con HID transport failed; reconnecting."))
            except OSError as exc:
                writer.write(bridge_error("HID_OS_ERROR", str(exc), True))
                writer.write(device_status("error", "Joy-Con HID transport failed; reconnecting."))
            finally:
                if device is not None:
                    device.close()

            time.sleep(args.search_interval)
            writer.write(device_status("searching", "Retrying right Joy-Con discovery."))
    except KeyboardInterrupt:
        writer.write(device_status("disconnected", "Ring-Con bridge stopped by user."))
        return 0
    finally:
        writer.close()


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Workoutalypse Ring-Con HID bridge")
    parser.add_argument(
        "--output",
        default=os.getenv("WORKOUTALYPSE_BRIDGE_SOURCE", ".bridge-source.ndjson"),
        help="NDJSON output path consumed by the game shell.",
    )
    parser.add_argument(
        "--read-timeout-ms",
        type=int,
        default=50,
        help="HID read timeout in milliseconds.",
    )
    parser.add_argument(
        "--search-interval",
        type=float,
        default=1.0,
        help="Seconds to wait before retrying device discovery or init.",
    )
    return parser.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    return run_bridge(parse_args(argv or sys.argv[1:]))


if __name__ == "__main__":
    raise SystemExit(main())
