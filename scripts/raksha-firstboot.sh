#!/usr/bin/env bash
# Initialize a converted Raksha installation once, before the first desktop login.
set -Eeuo pipefail

log_file=/var/log/raksha-firstboot.log
installed=/var/lib/raksha/installed
done_marker=/var/lib/raksha/.first-boot-done
ash_home=/var/lib/ash

log() {
    printf '[%s] %s\n' "$(date --iso-8601=seconds)" "$*" | tee -a "$log_file"
}

[[ -f "$installed" || "${1:-}" == "--force" ]] || exit 0
[[ ! -f "$done_marker" || "${1:-}" == "--force" ]] || exit 0

install -d -m 0755 /var/lib/raksha "$ash_home"/{identity,memory,logs,tasks,harness,gateway,creations,screenshots}
touch "$ash_home/logs/"{ash,harness,interface,heartbeat,dashboard}.log

log 'Raksha first boot: enabling local Ash services'
systemctl daemon-reload

units=(
    raksha-cognitive.service
    raksha-harness.service
    raksha-dashboard.service
    raksha-gateway.service
    ash-interface.service
    ash-native-executor.service
    ash-task-worker.service
    ash-defibrillator.service
    raksha-defibrillator.service
    ash-core.timer
    ash-heartbeat.timer
    ash-memory.timer
    ash-dreaming.timer
)

for unit in "${units[@]}"; do
    systemctl cat "$unit" >/dev/null 2>&1 && systemctl enable "$unit" || true
done

# WhatsApp stays disabled until the user explicitly pairs it in the desktop welcome.
systemctl disable --now ash-whatsapp.service ash-whatsapp-bridge.service \
    ash-whatsapp-poller.service 2>/dev/null || true

for unit in raksha-cognitive.service raksha-harness.service raksha-dashboard.service \
    raksha-gateway.service ash-interface.service ash-native-executor.service \
    ash-task-worker.service ash-defibrillator.service raksha-defibrillator.service; do
    systemctl cat "$unit" >/dev/null 2>&1 && systemctl restart "$unit" || true
done
for unit in ash-core.timer ash-heartbeat.timer ash-memory.timer ash-dreaming.timer; do
    systemctl cat "$unit" >/dev/null 2>&1 && systemctl start "$unit" || true
done

wait_for() {
    local name=$1 url=$2 attempt
    for attempt in $(seq 1 180); do
        if curl --fail --silent --max-time 2 "$url" >/dev/null 2>&1; then
            log "$name is ready at $url"
            return 0
        fi
        sleep 1
    done
    log "$name did not become ready: $url"
    return 1
}

ready=true
wait_for 'Gemma 4' 'http://127.0.0.1:8080/health' || ready=false
wait_for 'Raksha Harness' 'http://127.0.0.1:8890/health' || ready=false
wait_for 'Raksha Dashboard' 'http://127.0.0.1:8889/' || ready=false
wait_for 'Ash Interface' 'http://127.0.0.1:8891/api/status' || ready=false

if [[ "$ready" != true ]]; then
    log 'First boot remains incomplete and will retry on the next boot.'
    exit 1
fi

touch "$done_marker"
log 'Raksha first boot completed. WhatsApp pairing will be offered at KDE login.'
