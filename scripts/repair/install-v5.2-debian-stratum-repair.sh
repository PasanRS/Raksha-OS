#!/usr/bin/env bash
# Install a verified, credential-free Raksha/Ash runtime on native Debian.
set -Eeuo pipefail

target_user="${SUDO_USER:-raksha}"
start_services=true
verify_manifest=true

usage() {
    cat <<'EOF'
Usage: sudo ./INSTALL.sh [--user USER] [--no-start] [--skip-verify]

The payload contains no API keys, WhatsApp session or private target state.
WhatsApp remains disabled until the desktop onboarding is completed.
EOF
}

while (($#)); do
    case "$1" in
        --user) target_user=${2:?missing user}; shift 2 ;;
        --no-start) start_services=false; shift ;;
        --skip-verify) verify_manifest=false; shift ;;
        -h|--help) usage; exit 0 ;;
        *) printf 'Unknown option: %s\n' "$1" >&2; exit 2 ;;
    esac
done

[[ $EUID -eq 0 ]] || { echo 'Run as root.' >&2; exit 1; }
[[ "$target_user" =~ ^[a-z_][a-z0-9_-]*$ ]] || { echo 'Invalid --user.' >&2; exit 2; }
id "$target_user" >/dev/null 2>&1 || { echo "Target user does not exist: $target_user" >&2; exit 1; }
command -v rsync >/dev/null || { echo 'rsync is required.' >&2; exit 1; }

bundle_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
payload="$bundle_dir/payload"
manifest="$bundle_dir/manifest.sha256"
metadata="$bundle_dir/metadata.env"
[[ -d "$payload" && -f "$metadata" ]] || { echo 'Incomplete Raksha runtime bundle.' >&2; exit 1; }

bundle_user=$(awk -F= '$1=="TARGET_USER" {print $2}' "$metadata")
model_name=$(awk -F= '$1=="MODEL_NAME" {print $2}' "$metadata")
model_size=$(awk -F= '$1=="MODEL_SIZE" {print $2}' "$metadata")
model_sha=$(awk -F= '$1=="MODEL_SHA256" {print $2}' "$metadata")
[[ "$bundle_user" =~ ^[a-z_][a-z0-9_-]*$ ]] || { echo 'Invalid bundle user metadata.' >&2; exit 1; }
[[ "$model_sha" =~ ^[0-9a-f]{64}$ ]] || { echo 'Invalid model metadata.' >&2; exit 1; }

log() { printf '[raksha-runtime] %s\n' "$*"; }
if [[ "$verify_manifest" == true ]]; then
    [[ -f "$manifest" ]] || { echo 'Missing manifest.sha256.' >&2; exit 1; }
    log 'Verifying every runtime payload file'
    (cd "$bundle_dir" && sha256sum -c "$manifest")
fi

stamp=$(date -u +%Y%m%dT%H%M%SZ)
backup=/var/backups/raksha-runtime/$stamp
install -d -m 0700 "$backup"

sync_tree() {
    local source_relative=$1 target_relative=${2:-$1}
    local source="$payload/$source_relative" target="/$target_relative"
    [[ -d "$source" ]] || return 0
    install -d -m 0755 "$target"
    log "Installing /$target_relative"
    rsync -aHAX --checksum --backup --backup-dir="$backup/$target_relative" "$source/" "$target/"
}

for relative in opt/ash-core opt/raksha-dashboard usr/local/lib/ash var/lib/ash/skills \
    var/lib/ash/knowledge var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex \
    usr/local/bin etc/systemd/system; do
    sync_tree "$relative"
done
sync_tree "home/$bundle_user/ash-interface" "home/$target_user/ash-interface"
sync_tree "home/$bundle_user/raksha-vocie" "home/$target_user/raksha-vocie"
sync_tree "home/$bundle_user/.raksha/node" "home/$target_user/.raksha/node"
sync_tree "home/$bundle_user/llama.cpp" "home/$target_user/llama.cpp"

gateway_source="$payload/home/$bundle_user/.raksha/gateway.json"
gateway_target="/home/$target_user/.raksha/gateway.json"
if [[ -f "$gateway_source" ]]; then
    install -d -m 0755 "$(dirname -- "$gateway_target")"
    rsync -a --checksum --backup --backup-dir="$backup/home/$target_user/.raksha" \
        "$gateway_source" "$gateway_target"
fi

# Units and wrappers are templates. Adapt the source account to the target account.
for path in /etc/systemd/system/{ash-*,raksha-*}.{service,timer} \
    /usr/local/bin/raksha-cognitive /usr/local/bin/raksha-gateway "$gateway_target"; do
    [[ -f "$path" ]] || continue
    sed -i \
        -e "s|/home/$bundle_user|/home/$target_user|g" \
        -e "s|User=$bundle_user|User=$target_user|g" \
        -e "s|Group=$bundle_user|Group=$target_user|g" "$path"
done

install -d -o "$target_user" -g "$target_user" \
    /var/lib/ash/{identity,memory,logs,tasks,harness,gateway,creations,screenshots} \
    /var/lib/raksha
chown -R "$target_user:$target_user" \
    "/home/$target_user/ash-interface" "/home/$target_user/raksha-vocie" \
    "/home/$target_user/.raksha" "/home/$target_user/llama.cpp"

cortex=/var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex
if [[ -d "$cortex" ]]; then
    for name in SOUL IDENTITY USER MEMORY TOOLS; do
        [[ -f "$cortex/$name.md" ]] || continue
        ln -sfn "$cortex/$name.md" "/var/lib/ash/identity/$name.md"
    done
    for name in SOUL USER MEMORY DREAMS; do
        [[ -f "$cortex/$name.md" ]] || continue
        ln -sfn "$cortex/$name.md" "/var/lib/ash/memory/$name.md"
    done
fi

model="/home/$target_user/llama.cpp/models/$model_name"
[[ -f "$model" ]] || { echo "Model was not installed: $model" >&2; exit 1; }
[[ $(stat -c %s "$model") == "$model_size" ]] || { echo 'Installed model size mismatch.' >&2; exit 1; }
[[ $(sha256sum "$model" | awk '{print $1}') == "$model_sha" ]] || { echo 'Installed model SHA-256 mismatch.' >&2; exit 1; }
[[ -x "/home/$target_user/llama.cpp/runtime/cpu/llama-server" ]] || { echo 'CPU llama-server missing.' >&2; exit 1; }

systemctl daemon-reload
units=(
    raksha-cognitive.service raksha-harness.service raksha-dashboard.service
    raksha-gateway.service ash-interface.service ash-native-executor.service
    ash-task-worker.service ash-defibrillator.service raksha-defibrillator.service
    ash-core.timer ash-heartbeat.timer ash-memory.timer ash-dreaming.timer
)
for unit in "${units[@]}"; do
    systemctl cat "$unit" >/dev/null 2>&1 && systemctl enable "$unit" || true
done
systemctl disable --now ash-whatsapp.service ash-whatsapp-bridge.service \
    ash-whatsapp-poller.service 2>/dev/null || true

if [[ "$start_services" == true ]]; then
    for unit in raksha-cognitive.service raksha-harness.service raksha-dashboard.service \
        raksha-gateway.service ash-interface.service ash-native-executor.service \
        ash-task-worker.service ash-defibrillator.service raksha-defibrillator.service; do
        systemctl cat "$unit" >/dev/null 2>&1 && systemctl restart "$unit" || true
    done
fi

cat > /var/lib/raksha/runtime-state <<EOF
format=2
installed_at=$(date --iso-8601=seconds)
target_user=$target_user
model_name=$model_name
model_size=$model_size
model_sha256=$model_sha
credentials_included=false
backup=$backup
EOF
chmod 0644 /var/lib/raksha/runtime-state
log "Runtime installed; backup is $backup"
log 'WhatsApp is unpaired and disabled until the user completes onboarding.'
