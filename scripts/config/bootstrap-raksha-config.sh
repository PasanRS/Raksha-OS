#!/usr/bin/env bash
# Install the canonical Raksha OS configuration and, when requested, wire it
# into Ash's live Harness, native executor, interface and defibrillators.

set -euo pipefail

CANONICAL_REL="config/raksha/config.yaml"
VALIDATOR_REL="scripts/config/validate-raksha-config.py"
RENDERER_REL="scripts/config/render-raksha-runtime.py"
HARNESS_REL="src/harness/harness.py"
HARNESS_CLIENT_REL="src/harness/harness_client.py"
NATIVE_EXECUTOR_REL="src/harness/native_executor.py"
INTERFACE_REL="src/interface/server.py"
ASH_DEFIBRILLATOR_REL="src/reflexes/defibrillator.sh"
OOB_DEFIBRILLATOR_REL="src/reflexes/oob-defibrillator.sh"
HARNESS_UNIT_REL="systemd/raksha-harness.service"
NATIVE_EXECUTOR_UNIT_REL="systemd/ash-native-executor.service"
ASH_DEFIBRILLATOR_UNIT_REL="systemd/ash-defibrillator.service"
OOB_DEFIBRILLATOR_UNIT_REL="systemd/raksha-defibrillator.service"

source_base=""
source_dir=""
expected_sha256=""
raksha_user="raksha"
target_root=""
integrate_runtime=false
activate=false

usage() {
    sed -n '1,5p' "$0"
    cat <<'EOF'

Usage:
  sudo ./bootstrap-raksha-config.sh --source-dir PATH [options]
  sudo ./bootstrap-raksha-config.sh --base-url URL [options]

Options:
  --source-dir PATH     Local Raksha-OS source tree.
  --base-url URL        Base URL containing the same source tree layout.
  --sha256 HASH         Require config.yaml to match HASH.
  --user NAME           Raksha owner account (default: raksha).
  --root PATH           Alternate root for a dry run or offline system.
  --integrate-runtime   Deploy Harness, native executor, interface and defibrillator wiring.
  --activate            Enable/restart only the integrated services and verify live dispatch.
  -h, --help            Show this help.

Without --integrate-runtime this performs the original config-only install.
--activate implies --integrate-runtime and is valid only for the live root.
EOF
}

while (($#)); do
    case "$1" in
        --base-url)
            source_base=${2:?missing URL after --base-url}
            shift 2
            ;;
        --source-dir)
            source_dir=${2:?missing path after --source-dir}
            shift 2
            ;;
        --sha256)
            expected_sha256=${2:?missing hash after --sha256}
            shift 2
            ;;
        --user)
            raksha_user=${2:?missing account after --user}
            shift 2
            ;;
        --root)
            target_root=${2:?missing path after --root}
            shift 2
            ;;
        --integrate-runtime)
            integrate_runtime=true
            shift
            ;;
        --activate)
            integrate_runtime=true
            activate=true
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown argument: $1" >&2
            usage >&2
            exit 2
            ;;
    esac
done

if [[ -n "$source_base" && -n "$source_dir" ]]; then
    echo "Choose either --base-url or --source-dir, not both." >&2
    exit 2
fi
if [[ -z "$source_base" && -z "$source_dir" ]]; then
    echo "A --base-url or --source-dir is required." >&2
    exit 2
fi
if [[ -z "$target_root" && ${EUID} -ne 0 ]]; then
    echo "Run as root to install the live configuration." >&2
    exit 1
fi
if [[ -n "$target_root" && "$target_root" != /* ]]; then
    echo "--root must be an absolute path." >&2
    exit 2
fi
if [[ "$activate" == true && -n "$target_root" ]]; then
    echo "--activate cannot be used with --root." >&2
    exit 2
fi
if [[ ! "$raksha_user" =~ ^[a-z_][a-z0-9_-]*$ ]]; then
    echo "Invalid --user value." >&2
    exit 2
fi

work_dir=$(mktemp -d -t raksha-config-bootstrap.XXXXXXXX)
cleanup() {
    rm -rf -- "$work_dir"
}
trap cleanup EXIT

fetch_file() {
    local relative=$1
    local destination=$2
    if [[ -n "$source_dir" ]]; then
        cp -- "${source_dir%/}/$relative" "$destination"
    else
        curl --fail --show-error --silent --location \
            --connect-timeout 15 --max-time 120 \
            "${source_base%/}/$relative" -o "$destination"
    fi
}

candidate_config="$work_dir/config.yaml"
candidate_validator="$work_dir/validate-raksha-config.py"
candidate_renderer="$work_dir/render-raksha-runtime.py"
fetch_file "$CANONICAL_REL" "$candidate_config"
fetch_file "$VALIDATOR_REL" "$candidate_validator"

actual_sha256=$(sha256sum "$candidate_config" | awk '{print $1}')
if [[ -n "$expected_sha256" && "$actual_sha256" != "$expected_sha256" ]]; then
    echo "Configuration hash mismatch." >&2
    echo "Expected: $expected_sha256" >&2
    echo "Received: $actual_sha256" >&2
    exit 1
fi
if ! python3 -c 'import yaml' >/dev/null 2>&1; then
    echo "Python module 'yaml' is required for validation." >&2
    exit 1
fi
python3 "$candidate_validator" "$candidate_config"

runtime_render="$work_dir/runtime"
candidate_runtime="$work_dir/runtime-source"
if [[ "$integrate_runtime" == true ]]; then
    mkdir -p "$runtime_render" "$candidate_runtime"
    fetch_file "$RENDERER_REL" "$candidate_renderer"
    fetch_file "$HARNESS_REL" "$candidate_runtime/harness.py"
    fetch_file "$HARNESS_CLIENT_REL" "$candidate_runtime/harness_client.py"
    fetch_file "$NATIVE_EXECUTOR_REL" "$candidate_runtime/native_executor.py"
    fetch_file "$INTERFACE_REL" "$candidate_runtime/interface-server.py"
    fetch_file "$ASH_DEFIBRILLATOR_REL" "$candidate_runtime/ash-defibrillator.sh"
    fetch_file "$OOB_DEFIBRILLATOR_REL" "$candidate_runtime/oob-defibrillator.sh"
    fetch_file "$HARNESS_UNIT_REL" "$candidate_runtime/raksha-harness.service"
    fetch_file "$NATIVE_EXECUTOR_UNIT_REL" "$candidate_runtime/ash-native-executor.service"
    fetch_file "$ASH_DEFIBRILLATOR_UNIT_REL" "$candidate_runtime/ash-defibrillator.service"
    fetch_file "$OOB_DEFIBRILLATOR_UNIT_REL" "$candidate_runtime/raksha-defibrillator.service"

    python3 "$candidate_renderer" "$candidate_config" "$runtime_render"
    python3 -c 'import pathlib; [compile(pathlib.Path(p).read_text(), p, "exec") for p in __import__("sys").argv[1:]]' \
        "$candidate_runtime/harness.py" \
        "$candidate_runtime/harness_client.py" \
        "$candidate_runtime/native_executor.py" \
        "$candidate_runtime/interface-server.py"
    bash -n "$candidate_runtime/ash-defibrillator.sh"
    bash -n "$candidate_runtime/oob-defibrillator.sh"
fi

etc_dir="$target_root/etc/raksha"
machine_config="$etc_dir/config.yaml"
user_home="$target_root/home/$raksha_user"
user_config_dir="$user_home/.raksha"
user_config="$user_config_dir/config.yaml"
validator_dir="$target_root/usr/local/lib/raksha"
backup_parent="$target_root/var/backups/raksha-config"
timestamp=$(date -u +%Y%m%dT%H%M%SZ)
backup_dir="$backup_parent/$timestamp"

install -d -m 0755 "$etc_dir" "$validator_dir"
install -d -m 0700 "$backup_dir"

backup_one() {
    local path=$1
    local label=$2
    if [[ -e "$path" || -L "$path" ]]; then
        cp -a --no-dereference -- "$path" "$backup_dir/$label"
    fi
}

backup_one "$machine_config" "etc-config.yaml"
backup_one "$user_config" "user-config.yaml"

if [[ -z "$target_root" ]]; then
    install -o root -g root -m 0644 "$candidate_config" "$machine_config.new"
    install -o root -g root -m 0755 "$candidate_validator" "$validator_dir/validate-raksha-config.py"
else
    install -m 0644 "$candidate_config" "$machine_config.new"
    install -m 0755 "$candidate_validator" "$validator_dir/validate-raksha-config.py"
fi
mv -f -- "$machine_config.new" "$machine_config"

install -d -m 0755 "$user_config_dir"
if [[ -z "$target_root" ]]; then
    chown "$raksha_user:$raksha_user" "$user_config_dir"
fi
if [[ -e "$user_config" || -L "$user_config" ]]; then
    mv -f -- "$user_config" "$backup_dir/user-config.replaced"
fi
ln -s /etc/raksha/config.yaml "$user_config"
if [[ -z "$target_root" ]]; then
    chown -h "$raksha_user:$raksha_user" "$user_config"
fi

if [[ "$integrate_runtime" == true ]]; then
    harness_state_dir="$target_root/var/lib/ash/harness"
    ash_logs_dir="$target_root/var/lib/ash/logs"
    deployed_harness_dir="$target_root/opt/ash-core/harness"
    deployed_reflex_dir="$target_root/opt/ash-core/reflexes"
    live_interface_dir="$target_root/home/$raksha_user/ash-interface"
    unit_dir="$target_root/etc/systemd/system"
    authority_token="$harness_state_dir/authority.token"

    install -d -m 0755 "$harness_state_dir" "$ash_logs_dir" "$deployed_harness_dir" \
        "$deployed_reflex_dir" "$live_interface_dir" "$unit_dir" "$target_root/usr/local/bin"

    backup_one "$harness_state_dir/permissions.json" "permissions.json"
    backup_one "$etc_dir/native-capabilities.json" "native-capabilities.json"
    backup_one "$etc_dir/defibrillator.env" "defibrillator.env"
    backup_one "$deployed_harness_dir/harness.py" "harness.py"
    backup_one "$deployed_harness_dir/harness_client.py" "harness_client.py"
    backup_one "$deployed_harness_dir/native_executor.py" "native_executor.py"
    backup_one "$live_interface_dir/server.py" "interface-server.py"
    backup_one "$deployed_reflex_dir/defibrillator.sh" "ash-defibrillator.sh"
    backup_one "$target_root/usr/local/bin/raksha-defibrillator.sh" "oob-defibrillator.sh"
    backup_one "$unit_dir/raksha-harness.service" "raksha-harness.service"
    backup_one "$unit_dir/ash-native-executor.service" "ash-native-executor.service"
    backup_one "$unit_dir/ash-defibrillator.service" "ash-defibrillator.service"
    backup_one "$unit_dir/raksha-defibrillator.service" "raksha-defibrillator.service"

    if [[ -e "$authority_token" ]]; then
        token_value=$(tr -d '\r\n' < "$authority_token")
        if [[ ! "$token_value" =~ ^[0-9a-fA-F]{64}$ ]]; then
            echo "Existing Ash authority token is invalid; refusing to replace it automatically: $authority_token" >&2
            exit 1
        fi
    else
        python3 -c 'import secrets,sys; open(sys.argv[1], "w", encoding="utf-8").write(secrets.token_hex(32) + "\n")' \
            "$work_dir/authority.token"
        if [[ -z "$target_root" ]]; then
            install -o root -g "$raksha_user" -m 0640 "$work_dir/authority.token" "$authority_token"
        else
            install -m 0640 "$work_dir/authority.token" "$authority_token"
        fi
    fi

    if [[ -z "$target_root" ]]; then
        install -o "$raksha_user" -g "$raksha_user" -m 0644 "$runtime_render/permissions.json" "$harness_state_dir/permissions.json"
        install -o root -g root -m 0644 "$runtime_render/native-capabilities.json" "$etc_dir/native-capabilities.json"
        install -o root -g root -m 0644 "$runtime_render/defibrillator.env" "$etc_dir/defibrillator.env"
        install -o root -g root -m 0755 "$candidate_runtime/harness.py" "$deployed_harness_dir/harness.py"
        install -o root -g root -m 0644 "$candidate_runtime/harness_client.py" "$deployed_harness_dir/harness_client.py"
        install -o root -g root -m 0755 "$candidate_runtime/native_executor.py" "$deployed_harness_dir/native_executor.py"
        install -o "$raksha_user" -g "$raksha_user" -m 0755 "$candidate_runtime/interface-server.py" "$live_interface_dir/server.py"
        install -o root -g root -m 0755 "$candidate_runtime/ash-defibrillator.sh" "$deployed_reflex_dir/defibrillator.sh"
        install -o root -g root -m 0755 "$candidate_runtime/oob-defibrillator.sh" "$target_root/usr/local/bin/raksha-defibrillator.sh"
        for unit in raksha-harness ash-native-executor ash-defibrillator raksha-defibrillator; do
            install -o root -g root -m 0644 "$candidate_runtime/$unit.service" "$unit_dir/$unit.service"
        done
    else
        install -m 0644 "$runtime_render/permissions.json" "$harness_state_dir/permissions.json"
        install -m 0644 "$runtime_render/native-capabilities.json" "$etc_dir/native-capabilities.json"
        install -m 0644 "$runtime_render/defibrillator.env" "$etc_dir/defibrillator.env"
        install -m 0755 "$candidate_runtime/harness.py" "$deployed_harness_dir/harness.py"
        install -m 0644 "$candidate_runtime/harness_client.py" "$deployed_harness_dir/harness_client.py"
        install -m 0755 "$candidate_runtime/native_executor.py" "$deployed_harness_dir/native_executor.py"
        install -m 0755 "$candidate_runtime/interface-server.py" "$live_interface_dir/server.py"
        install -m 0755 "$candidate_runtime/ash-defibrillator.sh" "$deployed_reflex_dir/defibrillator.sh"
        install -m 0755 "$candidate_runtime/oob-defibrillator.sh" "$target_root/usr/local/bin/raksha-defibrillator.sh"
        for unit in raksha-harness ash-native-executor ash-defibrillator raksha-defibrillator; do
            install -m 0644 "$candidate_runtime/$unit.service" "$unit_dir/$unit.service"
        done
    fi
fi

python3 "$validator_dir/validate-raksha-config.py" "$machine_config"

if [[ "$activate" == true ]]; then
    if [[ ! -x /opt/ash-core/harness/venv/bin/python ]]; then
        echo "Harness venv is missing at /opt/ash-core/harness/venv; installation is complete but activation stopped." >&2
        exit 1
    fi
    systemctl daemon-reload
    systemctl enable raksha-harness.service ash-native-executor.service \
        ash-defibrillator.service raksha-defibrillator.service ash-interface.service
    systemctl restart raksha-harness.service
    systemctl restart ash-native-executor.service
    systemctl restart ash-interface.service
    systemctl restart ash-defibrillator.service
    systemctl restart raksha-defibrillator.service

    # The evolved interface loads the local Whisper model before opening 8891;
    # allow that real startup path to finish rather than declaring a false failure.
    for _attempt in {1..180}; do
        if curl --fail --silent http://127.0.0.1:8890/health >/dev/null \
            && curl --fail --silent http://127.0.0.1:8892/health >/dev/null \
            && curl --fail --silent http://127.0.0.1:8891/api/status >/dev/null; then
            break
        fi
        sleep 1
    done
    curl --fail --silent http://127.0.0.1:8890/health >/dev/null
    curl --fail --silent http://127.0.0.1:8892/health >/dev/null
    curl --fail --silent http://127.0.0.1:8891/api/status >/dev/null

    # The executor can open its health socket just before its asynchronous
    # Harness registration completes.  Wait for that registration explicitly
    # so the verification dispatch cannot lose this startup race.
    for _attempt in {1..30}; do
        if curl --fail --silent http://127.0.0.1:8890/capabilities/ash-native >/dev/null; then
            break
        fi
        sleep 1
    done
    curl --fail --silent http://127.0.0.1:8890/capabilities/ash-native >/dev/null

    dispatch_payload='{"capability":"ash-native","action":"terminal","payload":{"argv":["/usr/bin/id","-u"],"timeout_seconds":10},"requester":"ash"}'
    dispatch_result=$(curl --fail --silent \
        -H "Content-Type: application/json" \
        -H "X-Ash-Authority: $(tr -d '\r\n' < /var/lib/ash/harness/authority.token)" \
        --data "$dispatch_payload" \
        http://127.0.0.1:8890/dispatch)
    python3 -c 'import json,sys; d=json.load(sys.stdin); r=d["result"]; assert d["status"]=="ok" and r["ok"] and r["stdout"].strip()=="0", d; print("VERIFIED: Ash native executor returned euid 0")' \
        <<< "$dispatch_result"
fi

cat > "$backup_dir/INSTALLATION.txt" <<EOF
Raksha OS canonical configuration installation
Installed UTC: $timestamp
Source SHA-256: $actual_sha256
Machine target: /etc/raksha/config.yaml
User target: /home/$raksha_user/.raksha/config.yaml -> /etc/raksha/config.yaml
Runtime integrated: $integrate_runtime
Integrated services activated: $activate
EOF
chmod 0600 "$backup_dir/INSTALLATION.txt"

echo
echo "Raksha OS canonical configuration installed and validated."
echo "SHA-256: $actual_sha256"
echo "Backup: ${backup_dir#$target_root}"
echo "Machine: /etc/raksha/config.yaml"
echo "User: /home/$raksha_user/.raksha/config.yaml -> /etc/raksha/config.yaml"
if [[ "$integrate_runtime" == true ]]; then
    echo "Ash authority, native executor and defibrillator runtime files: installed"
fi
if [[ "$activate" == true ]]; then
    echo "Ash native root dispatch: verified"
else
    echo "Services restarted: none"
fi
