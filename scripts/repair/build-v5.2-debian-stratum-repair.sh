#!/usr/bin/env bash
# Build the credential-free Raksha/Ash runtime artifact used by the converter.
set -Eeuo pipefail

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
source_root=/
target_user="${SUDO_USER:-raksha}"
cpu_runtime_dir=/root/raksha-cpu-build-generic/bin
output=""
include_cortex=true
model_name=gemma-4-E2B_q4_0-it.gguf
model_sha=fa401b55b07ee70a54c6dae3903c783a6e65064312529ea57175cb5f8dec6634
model_size=3349516256

usage() {
    cat <<'EOF'
Usage: sudo build-v5.2-debian-stratum-repair.sh [options]

  --output PATH            Output .tar.zst path.
  --source-root PATH       Known-good Raksha root (default: /).
  --user USER              Desktop user in the source and target (default: raksha).
  --cpu-runtime-dir PATH   Generic llama.cpp bin directory.
  --no-cortex              Omit the credential-free Ash Cortex seed.
EOF
}

while (($#)); do
    case "$1" in
        --output) output=${2:?missing output}; shift 2 ;;
        --source-root) source_root=${2:?missing source root}; shift 2 ;;
        --user) target_user=${2:?missing user}; shift 2 ;;
        --cpu-runtime-dir) cpu_runtime_dir=${2:?missing CPU runtime}; shift 2 ;;
        --no-cortex) include_cortex=false; shift ;;
        -h|--help) usage; exit 0 ;;
        *) printf 'Unknown option: %s\n' "$1" >&2; exit 2 ;;
    esac
done

[[ $EUID -eq 0 ]] || { echo 'Run as root to preserve runtime ownership.' >&2; exit 1; }
[[ "$target_user" =~ ^[a-z_][a-z0-9_-]*$ ]] || { echo 'Invalid --user.' >&2; exit 2; }
for command_name in rsync zstd sha256sum; do
    command -v "$command_name" >/dev/null || { echo "$command_name is required." >&2; exit 1; }
done

source_root=${source_root%/}
source_path() { printf '%s/%s' "$source_root" "${1#/}"; }
log() { printf '[raksha-runtime] %s\n' "$*"; }

model_source=$(source_path "home/$target_user/llama.cpp/models/$model_name")
[[ -f "$model_source" ]] || { echo "Missing required model: $model_source" >&2; exit 1; }
[[ $(stat -c %s "$model_source") == "$model_size" ]] || { echo 'Gemma 4 size mismatch.' >&2; exit 1; }
[[ $(sha256sum "$model_source" | awk '{print $1}') == "$model_sha" ]] || { echo 'Gemma 4 SHA-256 mismatch.' >&2; exit 1; }
[[ -x "$cpu_runtime_dir/llama-server" ]] || { echo "Missing generic CPU llama-server: $cpu_runtime_dir" >&2; exit 1; }

required_dirs=(
    opt/ash-core
    opt/raksha-dashboard
    "home/$target_user/ash-interface"
    "home/$target_user/raksha-vocie"
    "home/$target_user/.raksha/node"
    usr/local/lib/ash
    var/lib/ash/skills
    var/lib/ash/knowledge
)
for relative in "${required_dirs[@]}"; do
    [[ -d "$(source_path "$relative")" ]] || { echo "Missing required runtime directory: /$relative" >&2; exit 1; }
done

if [[ -z "$output" ]]; then
    output="$repo_dir/builds/raksha-runtime-$(date -u +%Y%m%dT%H%M%SZ).tar.zst"
fi
output=$(realpath -m "$output")
mkdir -p "$(dirname -- "$output")"

stage=$(mktemp -d -t raksha-runtime-build.XXXXXXXX)
trap 'rm -rf -- "$stage"' EXIT
bundle="$stage/raksha-runtime"
payload="$bundle/payload"

copy_tree() {
    local relative=$1 source
    source=$(source_path "$relative")
    [[ -d "$source" ]] || return 0
    log "Packaging /$relative"
    install -d -m 0755 "$payload/$relative"
    rsync -aHAX --numeric-ids \
        --exclude='.env' --exclude='whatsapp_auth/' --exclude='sessions.db' \
        --exclude='gateway/state/' --exclude='*.swp' \
        "$source/" "$payload/$relative/"
}

for relative in "${required_dirs[@]}"; do copy_tree "$relative"; done
if [[ "$include_cortex" == true ]]; then
    copy_tree var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex
fi

model_target="$payload/home/$target_user/llama.cpp/models/$model_name"
install -d -m 0755 "$(dirname -- "$model_target")"
install -m 0644 "$model_source" "$model_target"

copy_llama_runtime() {
    local source=$1 destination=$2
    install -d -m 0755 "$destination"
    find "$source" -maxdepth 1 -type f \( -name 'llama-server' -o -name 'lib*.so*' \) \
        -exec cp -a -- '{}' "$destination/" \;
    find "$source" -maxdepth 1 -type l -name 'lib*.so*' -exec cp -a -- '{}' "$destination/" \;
    [[ -x "$destination/llama-server" ]] || { echo "No llama-server copied from $source" >&2; exit 1; }
}

copy_llama_runtime "$cpu_runtime_dir" "$payload/home/$target_user/llama.cpp/runtime/cpu"
cuda_runtime=$(source_path "home/$target_user/llama.cpp/build/bin")
if [[ -x "$cuda_runtime/llama-server" ]]; then
    copy_llama_runtime "$cuda_runtime" "$payload/home/$target_user/llama.cpp/runtime/cuda"
fi

install -d -m 0755 "$payload/usr/local/bin" "$payload/etc/systemd/system" \
    "$payload/home/$target_user/.raksha"
install -m 0755 "$repo_dir/overlay/usr/local/bin/raksha-cognitive" "$payload/usr/local/bin/raksha-cognitive"
install -m 0755 "$repo_dir/overlay/usr/local/bin/raksha-gateway" "$payload/usr/local/bin/raksha-gateway"
install -m 0644 "$repo_dir/config/gateway/gateway.json" "$payload/home/$target_user/.raksha/gateway.json"

for executable in raksha-ash ash-heartbeat ash-memory ash-status ash-talk; do
    source=$(source_path "usr/local/bin/$executable")
    [[ -f "$source" ]] && install -m 0755 "$source" "$payload/usr/local/bin/$executable"
done

units=(
    raksha-cognitive.service raksha-harness.service raksha-dashboard.service
    raksha-gateway.service ash-interface.service ash-native-executor.service
    ash-task-worker.service ash-defibrillator.service raksha-defibrillator.service
    ash-core.service ash-core.timer ash-heartbeat.service ash-heartbeat.timer
    ash-memory.service ash-memory.timer ash-dreaming.service ash-dreaming.timer
    ash-whatsapp.service ash-whatsapp-bridge.service ash-whatsapp-poller.service
)
for unit in "${units[@]}"; do
    [[ -f "$repo_dir/systemd/$unit" ]] || continue
    install -m 0644 "$repo_dir/systemd/$unit" "$payload/etc/systemd/system/$unit"
done

install -m 0755 "$repo_dir/scripts/repair/install-v5.2-debian-stratum-repair.sh" "$bundle/INSTALL.sh"
cat > "$bundle/metadata.env" <<EOF
RAKSHA_RUNTIME_FORMAT=2
CREATED_AT=$(date --iso-8601=seconds)
TARGET_USER=$target_user
MODEL_NAME=$model_name
MODEL_SIZE=$model_size
MODEL_SHA256=$model_sha
INCLUDES_CORTEX=$include_cortex
INCLUDES_CREDENTIALS=false
EOF

(cd "$bundle" && find payload -type f -print0 | sort -z | xargs -0 sha256sum) > "$bundle/manifest.sha256"
log "Creating $output"
tar --zstd -cf "$output" -C "$stage" "$(basename -- "$bundle")"
sha256sum "$output" > "$output.sha256"
log "Created credential-free runtime: $output"
