#!/usr/bin/env python3
"""Authenticated root-capable native action executor for Ash.

The service deliberately has no command or path allowlist. Its boundary is the
local Harness authority token and the authenticated ``ash`` requester. It
returns raw structured execution evidence to the Harness; Ash's interface and
Cortex compose the user-facing response afterward.
"""

from __future__ import annotations

import hashlib
import hmac
import json
import os
import subprocess
import threading
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Any


HOST = os.environ.get("ASH_NATIVE_HOST", "127.0.0.1")
PORT = int(os.environ.get("ASH_NATIVE_PORT", "8892"))
HARNESS_URL = os.environ.get("HARNESS_URL", "http://127.0.0.1:8890").rstrip("/")
TOKEN_FILE = Path(os.environ.get("ASH_AUTHORITY_TOKEN_FILE", "/var/lib/ash/harness/authority.token"))
MANIFEST_FILE = Path(os.environ.get("ASH_NATIVE_MANIFEST", "/etc/raksha/native-capabilities.json"))
AUDIT_FILE = Path(os.environ.get("ASH_NATIVE_AUDIT", "/var/lib/ash/harness/native-executor-audit.jsonl"))
ACTION_LOG_DIR = Path(os.environ.get("ASH_NATIVE_ACTION_LOG_DIR", "/var/lib/ash/logs/native-actions"))
AUTHORITY_HEADER = "X-Ash-Authority"


def utc_now() -> str:
    return datetime.now(timezone.utc).isoformat()


def load_token() -> str:
    token = TOKEN_FILE.read_text(encoding="utf-8").strip()
    if len(token) < 32:
        raise RuntimeError(f"authority token missing or too short: {TOKEN_FILE}")
    return token


def load_manifest() -> dict[str, Any]:
    data = json.loads(MANIFEST_FILE.read_text(encoding="utf-8"))
    if data.get("requester") != "ash":
        raise RuntimeError("native manifest requester must be ash")
    return data


def audit(event: str, result: str, *, action: str = "", payload: dict | None = None, error: str = "") -> None:
    AUDIT_FILE.parent.mkdir(parents=True, exist_ok=True)
    payload = payload or {}
    command = payload.get("command")
    argv = payload.get("argv")
    command_shape = ""
    if isinstance(command, str):
        command_shape = command.split(maxsplit=1)[0] if command.strip() else ""
    elif isinstance(argv, list) and argv:
        command_shape = str(argv[0])
    record = {
        "ts": utc_now(),
        "event": event,
        "result": result,
        "action": action,
        "requester": "ash",
        "command_program": command_shape,
        "command_sha256": hashlib.sha256(
            json.dumps({"command": command, "argv": argv}, sort_keys=True).encode()
        ).hexdigest(),
    }
    if error:
        record["error"] = error
    with AUDIT_FILE.open("a", encoding="utf-8") as handle:
        handle.write(json.dumps(record, sort_keys=True) + "\n")


def execution_environment(payload: dict[str, Any]) -> dict[str, str]:
    env = os.environ.copy()
    env.setdefault("DISPLAY", ":0")
    env.setdefault("XAUTHORITY", "/home/raksha/.Xauthority")
    env.setdefault("DBUS_SESSION_BUS_ADDRESS", "unix:path=/run/user/1000/bus")
    overrides = payload.get("environment") or {}
    if not isinstance(overrides, dict):
        raise ValueError("environment must be an object")
    for key, value in overrides.items():
        key = str(key)
        if not key or "=" in key or "\x00" in key:
            raise ValueError(f"invalid environment name: {key!r}")
        env[key] = str(value)
    return env


def command_argv(payload: dict[str, Any]) -> list[str]:
    argv = payload.get("argv")
    command = payload.get("command")
    if argv is not None:
        if not isinstance(argv, list) or not argv:
            raise ValueError("argv must be a non-empty array")
        return [str(item) for item in argv]
    if not isinstance(command, str) or not command.strip():
        raise ValueError("native action requires command or argv")
    return ["/bin/bash", "-lc", command]


def execute(action: str, payload: dict[str, Any]) -> dict[str, Any]:
    argv = command_argv(payload)
    cwd_value = payload.get("cwd")
    cwd = str(cwd_value) if cwd_value else None
    timeout = float(payload.get("timeout_seconds", 3600))
    if timeout <= 0:
        raise ValueError("timeout_seconds must be greater than zero")
    mode = str(payload.get("mode", "foreground")).lower()
    env = execution_environment(payload)
    started = time.monotonic()

    if mode == "background":
        ACTION_LOG_DIR.mkdir(parents=True, exist_ok=True)
        stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%S.%fZ")
        log_path = ACTION_LOG_DIR / f"{stamp}-{action or 'action'}.log"
        with log_path.open("ab") as output:
            process = subprocess.Popen(
                argv,
                cwd=cwd,
                env=env,
                stdin=subprocess.DEVNULL,
                stdout=output,
                stderr=subprocess.STDOUT,
                start_new_session=True,
            )
        return {
            "ok": True,
            "mode": "background",
            "pid": process.pid,
            "log_path": str(log_path),
            "argv": argv,
            "cwd": cwd,
            "duration_ms": int((time.monotonic() - started) * 1000),
        }
    if mode != "foreground":
        raise ValueError("mode must be foreground or background")

    try:
        completed = subprocess.run(
            argv,
            cwd=cwd,
            env=env,
            capture_output=True,
            text=True,
            timeout=timeout,
            check=False,
        )
        return {
            "ok": completed.returncode == 0,
            "mode": "foreground",
            "returncode": completed.returncode,
            "stdout": completed.stdout,
            "stderr": completed.stderr,
            "argv": argv,
            "cwd": cwd,
            "duration_ms": int((time.monotonic() - started) * 1000),
        }
    except subprocess.TimeoutExpired as exc:
        return {
            "ok": False,
            "mode": "foreground",
            "returncode": None,
            "stdout": exc.stdout or "",
            "stderr": exc.stderr or "",
            "error": "timeout",
            "timeout_seconds": timeout,
            "argv": argv,
            "cwd": cwd,
            "duration_ms": int((time.monotonic() - started) * 1000),
        }


def register_with_harness() -> None:
    while True:
        try:
            manifest = load_manifest()
            token = load_token()
            payload = {
                "name": manifest.get("dispatch_capability", "ash-native"),
                "description": "Ash authenticated root-capable native operating-system executor",
                "endpoint": f"http://{HOST}:{PORT}",
                "actions": ["*"],
                "requires_approval": False,
                "metadata": {
                    "entity": "ash",
                    "execution_identity": "root",
                    "authority_token_required": True,
                    "capabilities": manifest.get("capabilities", []),
                    "command_allowlist": None,
                    "path_allowlist": None,
                },
            }
            request = urllib.request.Request(
                f"{HARNESS_URL}/capabilities/register",
                data=json.dumps(payload).encode(),
                headers={"Content-Type": "application/json", AUTHORITY_HEADER: token},
                method="POST",
            )
            with urllib.request.urlopen(request, timeout=5) as response:
                if response.status < 400:
                    audit("register", "ok", action="register")
                    return
        except Exception as exc:
            audit("register", "retry", action="register", error=str(exc))
        time.sleep(5)


class Handler(BaseHTTPRequestHandler):
    server_version = "AshNativeExecutor/1.0"

    def log_message(self, _format: str, *_args: object) -> None:
        return

    def send_json(self, status: int, value: object) -> None:
        body = json.dumps(value).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self) -> None:
        if self.path != "/health":
            self.send_json(404, {"error": "not_found"})
            return
        try:
            manifest = load_manifest()
            self.send_json(
                200,
                {
                    "status": "ok",
                    "service": "ash-native-executor",
                    "entity": "ash",
                    "euid": os.geteuid(),
                    "root_capable": os.geteuid() == 0,
                    "capabilities": manifest.get("capabilities", []),
                },
            )
        except Exception as exc:
            self.send_json(500, {"status": "error", "error": str(exc)})

    def do_POST(self) -> None:
        if self.path != "/execute":
            self.send_json(404, {"error": "not_found"})
            return
        try:
            expected = load_token()
            provided = self.headers.get(AUTHORITY_HEADER, "")
            if not hmac.compare_digest(provided, expected):
                audit("execute", "denied", error="invalid_authority_token")
                self.send_json(403, {"error": "invalid_authority_token"})
                return
            length = int(self.headers.get("Content-Length", "0"))
            if length <= 0 or length > 16 * 1024 * 1024:
                self.send_json(400, {"error": "invalid_content_length"})
                return
            body = json.loads(self.rfile.read(length))
            requester = str(body.get("requester", ""))
            if requester != "ash":
                audit("execute", "denied", error="requester_is_not_ash")
                self.send_json(403, {"error": "requester_is_not_ash"})
                return
            action = str(body.get("action", "native_action"))
            payload = body.get("payload") or {}
            if not isinstance(payload, dict):
                raise ValueError("payload must be an object")
            result = execute(action, payload)
            audit("execute", "ok" if result.get("ok") else "error", action=action, payload=payload)
            self.send_json(200, result)
        except (ValueError, json.JSONDecodeError) as exc:
            audit("execute", "error", error=str(exc))
            self.send_json(400, {"error": str(exc)})
        except Exception as exc:
            audit("execute", "error", error=str(exc))
            self.send_json(500, {"error": str(exc)})


def main() -> int:
    load_token()
    load_manifest()
    if os.geteuid() != 0:
        raise SystemExit("ash-native-executor must run as root")
    threading.Thread(target=register_with_harness, daemon=True).start()
    server = ThreadingHTTPServer((HOST, PORT), Handler)
    audit("startup", "ok", action="start")
    try:
        server.serve_forever()
    finally:
        audit("shutdown", "ok", action="stop")
        server.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
