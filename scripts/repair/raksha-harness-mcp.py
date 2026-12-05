#!/usr/bin/env python3
"""Small stdio MCP adapter for the local Raksha Harness."""

import json
import sys
import urllib.error
import urllib.request
from pathlib import Path

HARNESS = "http://127.0.0.1:8890"
AUTHORITY_TOKEN_FILE = Path("/var/lib/ash/harness/authority.token")
AUTHORITY_HEADER = "X-Ash-Authority"


def authority_token():
    try:
        token = AUTHORITY_TOKEN_FILE.read_text(encoding="utf-8").strip()
    except OSError:
        return ""
    return token if len(token) >= 32 else ""


def http(method, path, payload=None, authority=False):
    data = None if payload is None else json.dumps(payload).encode()
    headers = {"Content-Type": "application/json"}
    if authority:
        token = authority_token()
        if not token:
            raise RuntimeError(f"authority token missing or too short: {AUTHORITY_TOKEN_FILE}")
        headers[AUTHORITY_HEADER] = token
    request = urllib.request.Request(
        HARNESS + path,
        data=data,
        headers=headers,
        method=method,
    )
    with urllib.request.urlopen(request, timeout=120) as response:
        body = response.read()
    return json.loads(body.decode() or "{}")


def result(request_id, value=None, error=None):
    response = {"jsonrpc": "2.0", "id": request_id}
    if error is not None:
        response["error"] = error
    else:
        response["result"] = value
    sys.stdout.write(json.dumps(response) + "\n")
    sys.stdout.flush()


NATIVE_PREFERRED = {
    "terminal": "Preferred Raksha hands terminal. Root-capable local OS shell through the authenticated 8892 native executor. Use this instead of the sandboxed Exec tool for apt, package checks, systemctl, service inspection, filesystem/process diagnostics, and harmless read-only shell commands.",
    "package_management": "Raksha hands package-management capability through the authenticated 8892 native executor. Use for apt/dpkg/package state work when the user asks for live OS maintenance.",
    "service_control": "Raksha hands service-control capability through the authenticated 8892 native executor. Use for systemctl service checks, starts, stops, and restarts when authorized.",
    "process_control": "Raksha hands process-control capability through the authenticated 8892 native executor. Use for live process inspection and authorized control.",
    "filesystem": "Raksha hands filesystem capability through the authenticated 8892 native executor. Use for live filesystem inspection and authorized file operations.",
}


def native_actions(capability):
    actions = capability.get("actions", [])
    if capability.get("name") == "ash-native" and actions == ["*"]:
        metadata_actions = capability.get("metadata", {}).get("capabilities", [])
        return metadata_actions or actions
    return actions


def tool_description(name, action):
    if name == "ash-native":
        return NATIVE_PREFERRED.get(
            action,
            f"Raksha hands native {action} through the authenticated 8892 root-capable executor.",
        )
    if name == "ash-interface" and action == "native_action":
        return "Preferred Raksha hands bridge for local OS commands. Routes through ash-interface into the authenticated 8892 native executor; use instead of sandboxed Exec for apt, systemctl, services, and root-capable read-only checks."
    if name == "ash-interface" and action == "terminal":
        return "Ash interface terminal request. For root-capable live OS work prefer raksha_hands_terminal or raksha_ash-interface_native_action."
    return f"Run {action} on {name} through the Raksha Harness."


def shell_schema():
    return {
        "type": "object",
        "properties": {
            "command": {"type": "string", "description": "Shell command to run on the live Raksha host."},
            "timeout_seconds": {"type": "integer", "description": "Optional timeout in seconds."},
        },
        "required": ["command"],
        "additionalProperties": True,
    }


def main():
    for line in sys.stdin:
        if not line.strip():
            continue
        request = json.loads(line)
        request_id = request.get("id")
        method = request.get("method")
        if request_id is None and method == "notifications/initialized":
            continue
        try:
            if method == "initialize":
                result(request_id, {
                    "protocolVersion": request.get("params", {}).get("protocolVersion", "2024-11-05"),
                    "capabilities": {"tools": {}},
                    "serverInfo": {"name": "raksha-harness", "version": "0.1"},
                })
                continue
            if method == "tools/list":
                capabilities = http("GET", "/capabilities").get("capabilities", [])
                tools = [{
                    "name": "raksha_hands_terminal",
                    "description": NATIVE_PREFERRED["terminal"],
                    "inputSchema": shell_schema(),
                }]
                for capability in capabilities:
                    name = capability.get("name", "capability")
                    for action in native_actions(capability):
                        schema = shell_schema() if action in {"terminal", "native_action"} else {"type": "object", "additionalProperties": True}
                        tools.append({
                            "name": f"raksha_{name}_{action}",
                            "description": tool_description(name, action),
                            "inputSchema": schema,
                        })
                result(request_id, {"tools": tools})
                continue
            if method == "tools/call":
                params = request.get("params", {})
                name = str(params.get("name", ""))
                if not name.startswith("raksha_"):
                    raise ValueError("Unknown Raksha Harness tool")
                if name == "raksha_hands_terminal":
                    capability, action = "ash-native", "terminal"
                else:
                    _, capability, action = name.split("_", 2)
                payload = params.get("arguments") or {}
                response = http("POST", "/dispatch", {
                    "capability": capability,
                    "action": action,
                    "payload": payload,
                    "requester": "ash",
                }, authority=True)
                result(request_id, {"content": [{"type": "text", "text": json.dumps(response)}]})
                continue
            if method == "ping":
                result(request_id, {})
                continue
            result(request_id, error={"code": -32601, "message": f"Unsupported method: {method}"})
        except Exception as exc:
            result(request_id, error={"code": -32000, "message": str(exc)})


if __name__ == "__main__":
    main()
