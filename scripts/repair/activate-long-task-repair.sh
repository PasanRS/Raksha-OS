#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
unit_src="$repo_root/systemd/ash-task-worker.service"
unit_dst="/etc/systemd/system/ash-task-worker.service"

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Run once as root: sudo $0" >&2
  exit 1
fi

install -m 0644 "$unit_src" "$unit_dst"
systemctl daemon-reload

# Keep the established WhatsApp Web session as the sole responder.
systemctl disable --now ash-whatsapp-bridge.service ash-whatsapp-poller.service
systemctl enable --now ash-whatsapp.service
systemctl enable --now ash-task-worker.service
systemctl restart ash-whatsapp.service raksha-gateway.service

systemctl is-active ash-whatsapp.service ash-task-worker.service raksha-gateway.service
printf '\nListeners:\n'
ss -ltnup | grep -E ':3000|:8888|:8890|:8891' || true
