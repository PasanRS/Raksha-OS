#!/usr/bin/env python3
"""
Ash Heartbeat Reflex — v3 (telemetry + autonomic turn)
======================================================
Collect system telemetry, record it through the Raksha Harness, and run one
canonical Ash turn through ash-interface. Quiet acknowledgements stay local;
meaningful reflections and alerts can be delivered through the native
WhatsApp bridge.
"""

import os
import json
import sys
import re
import urllib.request
import urllib.error
import psutil
from datetime import datetime, timedelta
from pathlib import Path

LOG_FILE    = Path("/var/lib/ash/logs/heartbeat.log")
LATEST_FILE = Path("/var/lib/ash/logs/heartbeat-latest.json")
AUTONOMIC_LOG = Path("/var/lib/ash/logs/autonomic-heartbeat.log")
STATE_FILE  = Path("/var/lib/ash/harness/autonomic-heartbeat.json")
DAILY_NOTES_FILE = Path(
    "/var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex/DAY.md"
)
HEARTBEAT_FILE = Path(
    "/var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex/HEARTBEAT.md"
)
HARNESS_URL = os.environ.get("HARNESS_URL", "http://localhost:8890")
LLAMA_URL   = os.environ.get("LLAMA_URL", "http://localhost:8080")
ASH_INTERFACE_URL = os.environ.get(
    "ASH_INTERFACE_URL", "http://localhost:8891/api/chat-stream"
)
WHATSAPP_BRIDGE_URL = os.environ.get(
    "WHATSAPP_BRIDGE_URL", "http://localhost:3000"
)
WHATSAPP_CHAT_ID = os.environ.get(
    "ASH_HEARTBEAT_WHATSAPP_CHAT_ID", ""
).strip()
AUTONOMIC_TIMEOUT = float(os.environ.get("ASH_HEARTBEAT_TIMEOUT", "600"))
SYNC_INTERVAL = timedelta(hours=12)

# Thresholds
DISK_WARN   = 90.0
DISK_CRIT   = 95.0
RAM_WARN    = 85.0
CPU_WARN    = 90.0
TEMP_WARN   = 75.0
TEMP_CRIT   = 85.0


def _harness_post(path: str, data: dict) -> bool:
    """Fire-and-forget POST to Harness. Non-fatal."""
    try:
        body = json.dumps(data).encode()
        req = urllib.request.Request(
            f"{HARNESS_URL}{path}",
            data=body,
            headers={"Content-Type": "application/json"},
            method="POST",
        )
        with urllib.request.urlopen(req, timeout=3) as r:
            return r.status < 400
    except Exception:
        return False


def _log_autonomic(message: str):
    AUTONOMIC_LOG.parent.mkdir(parents=True, exist_ok=True)
    with open(AUTONOMIC_LOG, "a") as f:
        f.write(f"[{datetime.now().isoformat()}] {message}\n")


def _load_state() -> dict:
    try:
        value = json.loads(STATE_FILE.read_text())
        return value if isinstance(value, dict) else {}
    except (OSError, ValueError):
        return {}


def _save_state(state: dict):
    STATE_FILE.parent.mkdir(parents=True, exist_ok=True)
    temp = STATE_FILE.with_suffix(".tmp")
    temp.write_text(json.dumps(state, indent=2) + "\n")
    os.replace(temp, STATE_FILE)
    parent = STATE_FILE.parent.stat()
    os.chown(STATE_FILE, parent.st_uid, parent.st_gid)
    os.chmod(STATE_FILE, 0o664)


def _append_daily_note(text: str, now: datetime):
    """Keep real autonomic reflections in the canonical Cortex."""
    new_file = not DAILY_NOTES_FILE.exists()
    with open(DAILY_NOTES_FILE, "a") as f:
        f.write(
            f"\n\n## Autonomic heartbeat — {now.isoformat()}\n\n{text.strip()}\n"
        )
    if new_file:
        parent = DAILY_NOTES_FILE.parent.stat()
        os.chown(DAILY_NOTES_FILE, parent.st_uid, parent.st_gid)
        os.chmod(DAILY_NOTES_FILE, 0o664)


def _post_json(url: str, payload: dict, timeout: float = 15.0):
    request = urllib.request.Request(
        url,
        data=json.dumps(payload).encode(),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    return urllib.request.urlopen(request, timeout=timeout)


def _read_ash_stream(prompt: str) -> str:
    """Run the heartbeat through the same Ash interface used by WhatsApp."""
    response = _post_json(
        ASH_INTERFACE_URL,
        {"message": prompt, "mute": True, "source": "heartbeat"},
        timeout=AUTONOMIC_TIMEOUT,
    )
    chunks = []
    try:
        for raw_line in response:
            line = raw_line.decode("utf-8", errors="replace").strip()
            if not line.startswith("data: "):
                continue
            payload = line[6:].strip()
            if payload == "[DONE]":
                break
            try:
                event = json.loads(payload)
            except ValueError:
                continue
            token = event.get("token") or event.get("text")
            if isinstance(token, str):
                chunks.append(token)
    finally:
        response.close()
    return "".join(chunks).strip()


def _is_quiet_ack(text: str) -> bool:
    compact = re.sub(r"\s+", " ", text).strip()
    return compact.strip("`'\". ") == "HEARTBEAT_OK"


def _send_whatsapp(text: str):
    if not WHATSAPP_CHAT_ID:
        _log_autonomic("Skipping WhatsApp delivery (ASH_HEARTBEAT_WHATSAPP_CHAT_ID not configured)")
        return
    with _post_json(
        f"{WHATSAPP_BRIDGE_URL}/send",
        {"chatId": WHATSAPP_CHAT_ID, "message": text},
        timeout=20.0,
    ) as response:
        if response.status >= 400:
            raise RuntimeError(f"WhatsApp bridge returned HTTP {response.status}")


def build_autonomic_prompt(metrics: dict, sync_due: bool) -> str:
    try:
        protocol = HEARTBEAT_FILE.read_text(errors="replace")
    except OSError as exc:
        protocol = f"HEARTBEAT.md unavailable: {exc}"

    return (
        "This is Ash's scheduled autonomic heartbeat. Follow the canonical "
        "HEARTBEAT.md below through your actual SOUL, IDENTITY, MEMORY, USER, "
        "Cortex context, recent sessions, and available live tools. Do not "
        "claim that you checked, created, researched, saved, or sent anything "
        "unless the runtime evidence proves it. Complete every available check "
        "within this turn. Do not say 'stand by', promise to run a tool later, "
        "or describe an action as underway when it is not present in the "
        "evidence. Treat the evidence supplied in this turn as the completed "
        "scope of this pulse; state any remaining uncertainty plainly. Do not "
        "send a generic greeting. "
        "If a 12-hour sync is due, reflect on and consolidate what genuinely "
        "matters; do not manufacture memories. If system alerts are present, "
        "do not answer HEARTBEAT_OK. If no sync is due, the system is stable, "
        "and you have nothing meaningful to share with Pasan, reply exactly "
        "HEARTBEAT_OK.\n\n"
        f"12-hour sync due: {'yes' if sync_due else 'no'}\n"
        "Current raw system pulse:\n"
        f"{json.dumps(metrics, indent=2, ensure_ascii=False)}\n\n"
        "Canonical HEARTBEAT.md:\n"
        f"{protocol}"
    )


def run_autonomic_turn(metrics: dict, dry_run: bool = False) -> dict:
    state = _load_state()
    now = datetime.now()
    last_sync = None
    try:
        last_sync = datetime.fromisoformat(state.get("last_sync", ""))
    except (TypeError, ValueError):
        pass
    sync_due = last_sync is None or now - last_sync >= SYNC_INTERVAL

    result = {
        "attempted": True,
        "sync_due": sync_due,
        "delivered": False,
        "quiet": False,
    }
    try:
        reply = _read_ash_stream(build_autonomic_prompt(metrics, sync_due))
        result["reply_chars"] = len(reply)
        result["quiet"] = _is_quiet_ack(reply)

        if not dry_run:
            state["last_run"] = now.isoformat()
            state["last_result"] = "quiet" if result["quiet"] else "reflection"
            if sync_due and reply:
                state["last_sync"] = now.isoformat()
                if not result["quiet"]:
                    _append_daily_note(reply, now)

        if reply and not result["quiet"] and not dry_run:
            _send_whatsapp(reply)
            result["delivered"] = True
            state["last_delivery"] = now.isoformat()

        if not dry_run:
            _save_state(state)
        _log_autonomic(
            "quiet acknowledgement"
            if result["quiet"]
            else f"reflection chars={len(reply)} delivered={result['delivered']}"
        )
    except Exception as exc:
        result["error"] = f"{type(exc).__name__}: {exc}"
        _log_autonomic(f"ERROR {result['error']}")
    return result


def register_with_harness():
    """Register heartbeat capability with the Harness."""
    _harness_post("/capabilities/register", {
        "name": "heartbeat",
        "description": "System health telemetry — CPU, RAM, disk, temperature",
        "endpoint": "http://localhost:0",  # oneshot — no HTTP endpoint
        "actions": ["collect_metrics", "report_health"],
        "requires_approval": False,
        "metadata": {"type": "oneshot", "schedule": "every 30 minutes"},
    })


def get_llama_status() -> str:
    """Check llama.cpp inference server health at :8080."""
    try:
        req = urllib.request.Request(f"{LLAMA_URL}/health", method="GET")
        with urllib.request.urlopen(req, timeout=3) as r:
            if r.status == 200:
                return "ok"
    except Exception:
        pass
    return "unreachable"


def get_ash_services_status() -> dict:
    """Quick check of critical Ash systemd services."""
    import subprocess
    services = [
        "ash-interface", "ash-whatsapp-bridge", "ash-whatsapp-poller",
        "ash-defibrillator", "raksha-harness", "raksha-dashboard",
    ]
    status = {}
    for svc in services:
        try:
            r = subprocess.run(
                ["systemctl", "is-active", svc],
                capture_output=True, text=True, timeout=3
            )
            status[svc] = r.stdout.strip()
        except Exception:
            status[svc] = "unknown"
    return status


def get_metrics() -> dict:
    disk   = psutil.disk_usage("/")
    mem    = psutil.virtual_memory()
    cpu    = psutil.cpu_percent(interval=1)
    temp_c = 0.0

    try:
        temps = psutil.sensors_temperatures()
        if "coretemp" in temps:
            temp_c = temps["coretemp"][0].current
        elif "k10temp" in temps:
            temp_c = temps["k10temp"][0].current
    except Exception:
        pass

    alerts = []
    if disk.percent >= DISK_CRIT:
        alerts.append(f"CRITICAL: Disk {disk.percent:.1f}%")
    elif disk.percent >= DISK_WARN:
        alerts.append(f"WARN: Disk {disk.percent:.1f}%")
    if mem.percent >= RAM_WARN:
        alerts.append(f"WARN: RAM {mem.percent:.1f}%")
    if cpu >= CPU_WARN:
        alerts.append(f"WARN: CPU {cpu:.1f}%")
    if temp_c >= TEMP_CRIT:
        alerts.append(f"CRITICAL: Temp {temp_c:.1f}°C")
    elif temp_c >= TEMP_WARN:
        alerts.append(f"WARN: Temp {temp_c:.1f}°C")

    return {
        "timestamp":    datetime.now().isoformat(),
        "cpu_percent":  cpu,
        "ram_percent":  mem.percent,
        "ram_used_mb":  mem.used // (1024 * 1024),
        "disk_percent": disk.percent,
        "disk_free_gb": round(disk.free / (1024 ** 3), 1),
        "temp_c":       temp_c,
        "llama_status": get_llama_status(),
        "alerts":       alerts,
    }


def main():
    dry_run = "--dry-run" in sys.argv

    # Self-register with Harness (non-fatal)
    register_with_harness()

    metrics = get_metrics()
    services = get_ash_services_status()
    metrics["services"] = services
    metrics["autonomic"] = run_autonomic_turn(metrics, dry_run=dry_run)

    # Write latest JSON
    LATEST_FILE.parent.mkdir(parents=True, exist_ok=True)
    with open(LATEST_FILE, "w") as f:
        json.dump(metrics, f, indent=2)

    # Append to log
    alert_str = " | " + ", ".join(metrics["alerts"]) if metrics["alerts"] else ""
    log_line = (
        f"[{metrics['timestamp']}] "
        f"CPU: {metrics['cpu_percent']}% | "
        f"RAM: {metrics['ram_percent']}% ({metrics['ram_used_mb']}MB) | "
        f"Disk: {metrics['disk_percent']}% (Free: {metrics['disk_free_gb']}GB) | "
        f"Temp: {metrics['temp_c']}C | "
        f"llama.cpp: {metrics['llama_status']}"
        f"{alert_str}"
    )
    with open(LOG_FILE, "a") as f:
        f.write(log_line + "\n")

    # Emit audit record to Harness
    _harness_post("/audit", {
        "service":     "heartbeat",
        "request":     "collect_metrics",
        "action":      "heartbeat_tick",
        "result":      "error" if metrics["alerts"] else "ok",
        "approved_by": "auto",
        "metadata":    {
            "cpu": metrics["cpu_percent"],
            "ram": metrics["ram_percent"],
            "disk": metrics["disk_percent"],
            "temp": metrics["temp_c"],
            "llama": metrics["llama_status"],
            "alerts": metrics["alerts"],
        },
    })

    if metrics["alerts"]:
        print(f"[HEARTBEAT] ALERTS: {'; '.join(metrics['alerts'])}", file=sys.stderr)
    else:
        print(f"[HEARTBEAT] OK — CPU:{metrics['cpu_percent']}% RAM:{metrics['ram_percent']}% Disk:{metrics['disk_percent']}% Temp:{metrics['temp_c']}C llama:{metrics['llama_status']}")


if __name__ == "__main__":
    main()
