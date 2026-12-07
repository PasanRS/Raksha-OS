#!/usr/bin/env bash
# Convert a native Debian 13 installation into the Raksha OS foundation.
# Dry-run is the default. Use --apply to make changes.

set -Eeuo pipefail

DEFAULT_REPO_URL="https://github.com/PasanRS/Raksha-OS.git"
DEFAULT_REPO_REF="main"

apply=false
source_dir=""
repo_url="$DEFAULT_REPO_URL"
repo_ref="$DEFAULT_REPO_REF"
expected_commit=""
target_root=""
target_user="${SUDO_USER:-raksha}"
skip_packages=false
refresh_boot=true
runtime_bundle=""
skip_runtime=false
start_runtime=false
work_dir=""
runtime_work_dir=""
backup_dir=""
source_commit="unknown"
source_dirty=false
source_repository="$repo_url"

usage() {
    cat <<'EOF'
Usage:
  sudo ./convert-debian-to-raksha.sh [options]

The default mode is a non-mutating dry run. With no --source-dir, the script
clones Raksha-OS from GitHub into a temporary directory.

Options:
  --apply                 Perform the conversion (default: dry-run only).
  --source-dir PATH       Use an existing Raksha-OS checkout.
  --repo-url URL          Repository to clone when --source-dir is omitted.
  --ref REF               Git branch, tag, or commit (default: main).
  --expected-commit SHA   Require the source tree to be this full commit SHA.
  --user USER             Desktop owner account (default: SUDO_USER or raksha).
  --root PATH             Convert an offline/alternate Debian root.
  --skip-packages         Do not install the required Debian packages.
  --no-boot-refresh       Do not select Plymouth or regenerate boot files.
  --runtime-bundle PATH   Override the repository-owned Raksha runtime bundle.
  --skip-runtime          Install branding/config only; omit Ash and Gemma 4.
  --start-runtime         Start bundle services after installation.
  -h, --help              Show this help.

The default conversion installs the repository-owned, checksum-verified Ash
runtime and Gemma 4 payload. Private memory, credentials and device sessions
are deliberately excluded and are created or paired on the target machine.
EOF
}

log() {
    printf '[raksha-convert] %s\n' "$*"
}

fail() {
    printf '[raksha-convert] ERROR: %s\n' "$*" >&2
    exit 1
}

cleanup() {
    if [[ -n "$work_dir" && -d "$work_dir" ]]; then
        rm -rf -- "$work_dir"
    fi
    if [[ -n "$runtime_work_dir" && -d "$runtime_work_dir" ]]; then
        rm -rf -- "$runtime_work_dir"
    fi
}
trap cleanup EXIT

while (($#)); do
    case "$1" in
        --apply) apply=true; shift ;;
        --source-dir) source_dir=${2:?missing path after --source-dir}; shift 2 ;;
        --repo-url) repo_url=${2:?missing URL after --repo-url}; shift 2 ;;
        --ref) repo_ref=${2:?missing ref after --ref}; shift 2 ;;
        --expected-commit) expected_commit=${2:?missing SHA after --expected-commit}; shift 2 ;;
        --user) target_user=${2:?missing user after --user}; shift 2 ;;
        --root) target_root=${2:?missing path after --root}; shift 2 ;;
        --skip-packages) skip_packages=true; shift ;;
        --no-boot-refresh) refresh_boot=false; shift ;;
        --runtime-bundle) runtime_bundle=${2:?missing path after --runtime-bundle}; shift 2 ;;
        --skip-runtime) skip_runtime=true; shift ;;
        --start-runtime) start_runtime=true; shift ;;
        -h|--help) usage; exit 0 ;;
        *) fail "Unknown option: $1" ;;
    esac
done

[[ "$target_user" =~ ^[a-z_][a-z0-9_-]*$ ]] || fail "Invalid --user value: $target_user"
if [[ -n "$target_root" ]]; then
    [[ "$target_root" == /* ]] || fail "--root must be an absolute path"
    target_root=${target_root%/}
fi
if [[ -n "$expected_commit" ]]; then
    [[ "$expected_commit" =~ ^[0-9a-fA-F]{40}$ ]] || fail "--expected-commit requires a full 40-character SHA"
fi
if [[ "$skip_runtime" == true && -n "$runtime_bundle" ]]; then
    fail "Choose either --skip-runtime or --runtime-bundle"
fi
if [[ "$skip_runtime" == true && "$start_runtime" == true ]]; then
    fail "--start-runtime cannot be used with --skip-runtime"
fi
if [[ -n "$target_root" && "$skip_runtime" != true ]]; then
    fail "--root is for isolated foundation tests; add --skip-runtime"
fi
if [[ "$apply" == true && -z "$target_root" && ${EUID} -ne 0 ]]; then
    fail "Run as root when using --apply on the live system"
fi

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
candidate_root=$(cd -- "$script_dir/../.." 2>/dev/null && pwd || true)
if [[ -z "$source_dir" && -f "$candidate_root/config/raksha/config.yaml" ]]; then
    source_dir=$candidate_root
fi

if [[ -z "$source_dir" ]]; then
    command -v git >/dev/null 2>&1 || fail "git is required to acquire Raksha-OS"
    work_dir=$(mktemp -d -t raksha-convert.XXXXXXXX)
    source_dir="$work_dir/Raksha-OS"
    log "Acquiring source from $repo_url (ref: $repo_ref)"
    if [[ -n "$expected_commit" ]]; then
        GIT_LFS_SKIP_SMUDGE=1 git clone --filter=blob:none --no-checkout "$repo_url" "$source_dir"
        git -C "$source_dir" fetch --depth 1 origin "$expected_commit"
        git -C "$source_dir" checkout --detach "$expected_commit"
    else
        GIT_LFS_SKIP_SMUDGE=1 git clone --depth 1 --branch "$repo_ref" "$repo_url" "$source_dir"
    fi
else
    source_dir=$(cd -- "$source_dir" && pwd)
fi

required_source=(
    config/raksha/config.yaml
    scripts/config/bootstrap-raksha-config.sh
    scripts/config/validate-raksha-config.py
    config/install/debian13-packages.txt
    overlay/etc/os-release
    overlay/etc/raksha-release
    overlay/etc/xdg/kdeglobals
    overlay/etc/xdg/kcm-about-distrorc
    overlay/usr/share/plasma/look-and-feel/org.raksha.desktop/metadata.json
    scripts/raksha-firstboot.sh
    scripts/raksha-whatsapp-setup.sh
    scripts/onboarding/raksha-welcome.sh
    config/onboarding/raksha-welcome.desktop
    systemd/raksha-firstboot.service
    scripts/setup/install-raksha-sentry.sh
    scripts/setup/install-raksha-fetch.sh
    overlay/usr/share/raksha/raksha_sigil.txt
    overlay/etc/raksha/fastfetch.jsonc
    overlay/usr/local/bin/rakshafetch
    overlay/etc/profile.d/raksha-fetch.sh
    systemd/sentry-watchdog.service
    src/sentry/watchdog.sh
    src/sentry/notify.sh
)
for relative in "${required_source[@]}"; do
    [[ -e "$source_dir/$relative" ]] || fail "Source tree is missing $relative"
done

if git -C "$source_dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    source_commit=$(git -C "$source_dir" rev-parse HEAD^{commit})
    source_origin=$(git -C "$source_dir" remote get-url origin 2>/dev/null || true)
    [[ -z "$source_origin" ]] || source_repository=$source_origin
    [[ -z "$(git -C "$source_dir" status --porcelain)" ]] || source_dirty=true
    if [[ -n "$expected_commit" && "${source_commit,,}" != "${expected_commit,,}" ]]; then
        fail "Source commit $source_commit does not match $expected_commit"
    fi
    if [[ -n "$expected_commit" && "$source_dirty" == true ]]; then
        fail "Pinned source tree has uncommitted changes"
    fi
else
    [[ -z "$expected_commit" ]] || fail "Cannot verify --expected-commit outside a Git checkout"
    source_repository=$source_dir
fi

os_release="$target_root/etc/os-release"
[[ -r "$os_release" ]] || os_release="$target_root/usr/lib/os-release"
[[ -r "$os_release" ]] || fail "Target has no readable os-release file"
target_id=$(awk -F= '$1 == "ID" {gsub(/^"|"$/, "", $2); print $2}' "$os_release")
target_version=$(awk -F= '$1 == "VERSION_ID" {gsub(/^"|"$/, "", $2); print $2}' "$os_release")
target_codename=$(awk -F= '$1 == "VERSION_CODENAME" {gsub(/^"|"$/, "", $2); print $2}' "$os_release")
if [[ "$target_id" != "debian" || ( "$target_version" != "13" && "$target_codename" != "trixie" ) ]]; then
    fail "This converter requires Debian 13 (trixie); found ID=$target_id VERSION_ID=$target_version CODENAME=$target_codename"
fi
if [[ -z "$target_root" && -d /bedrock/strata/debian ]]; then
    fail "This host is already Bedrock/Raksha. Use the Raksha repair workflow instead of the native-Debian converter."
fi

if [[ "$apply" == false ]]; then
    log "Dry-run preflight passed"
    log "Source: $source_dir"
    log "Source repository: $source_repository"
    log "Source commit: $source_commit"
    log "Source has uncommitted changes: $source_dirty"
    log "Target: ${target_root:-/} (Debian 13)"
    log "Would install Raksha identity, KDE, Discover, GRUB, Plymouth, SDDM, Fastfetch sigil, Sentry, and canonical configuration"
    if [[ "$skip_runtime" == true ]]; then
        log "Runtime explicitly skipped; Ash and Gemma 4 would not be installed"
    elif [[ -n "$runtime_bundle" ]]; then
        log "Would install verified runtime override: $runtime_bundle"
    elif [[ -f "$source_dir/artifacts/raksha-runtime/parts.sha256" ]]; then
        log "Would pull and install the repository-owned Ash runtime and Gemma 4 artifact"
    else
        log "Would install the Ash cognitive stack (core, Harness, Dashboard, Reflexes) from repository source"
    fi
    log "No files or packages were changed. Re-run with --apply when ready."
    exit 0
fi

package_manifest="$source_dir/config/install/debian13-packages.txt"
mapfile -t packages < <(sed -e 's/[[:space:]]*#.*$//' -e '/^[[:space:]]*$/d' "$package_manifest")
(( ${#packages[@]} > 0 )) || fail "Package manifest is empty: $package_manifest"
if [[ "$skip_packages" == false ]]; then
    [[ -z "$target_root" ]] || fail "Package installation into --root is not supported; use --skip-packages after provisioning it"
    command -v apt-get >/dev/null 2>&1 || fail "apt-get is required"
    log "Refreshing Debian package metadata"
    apt-get update
    log "Checking ${#packages[@]} Raksha desktop, application, and tool packages"
    DEBIAN_FRONTEND=noninteractive apt-get install -s --no-install-recommends "${packages[@]}" >/dev/null
    log "Installing Raksha desktop, application, and tool packages"
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${packages[@]}"
    if ! command -v npm >/dev/null 2>&1; then
        log "Installing Debian's separate npm package"
        DEBIAN_FRONTEND=noninteractive apt-get install -s --no-install-recommends npm >/dev/null
        DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends npm
    fi
fi

command -v rsync >/dev/null 2>&1 || fail "rsync is required (install it or omit --skip-packages)"
python3 -c 'import yaml' >/dev/null 2>&1 || fail "python3-yaml is required"
python3 "$source_dir/scripts/config/validate-raksha-config.py" "$source_dir/config/raksha/config.yaml"

timestamp=$(date -u +%Y%m%dT%H%M%SZ)
backup_dir="$target_root/var/backups/raksha-conversion/$timestamp"
install -d -m 0700 "$backup_dir"
declare -A backed_up=()

backup_path() {
    local destination=$1 relative
    [[ -e "$destination" || -L "$destination" ]] || return 0
    [[ -z "${backed_up[$destination]:-}" ]] || return 0
    relative=${destination#"$target_root"/}
    install -d -m 0700 "$backup_dir/$(dirname -- "$relative")"
    cp -a --no-dereference -- "$destination" "$backup_dir/$relative"
    backed_up[$destination]=1
}

divert_owned_file() {
    local path=$1
    local diverted="${path}.debian"
    [[ -z "$target_root" ]] || return 0
    dpkg-query -S "$path" >/dev/null 2>&1 || return 0
    backup_path "$path"
    if ! dpkg-divert --list "$path" | grep -Fq -- "$path"; then
        log "Protecting package-owned file with dpkg-divert: $path"
        dpkg-divert --local --rename --add --divert "$diverted" "$path"
    fi
}

install_file() {
    local relative=$1 destination=$2 mode=${3:-0644}
    local source="$source_dir/overlay/$relative" target="$target_root$destination"
    [[ -f "$source" ]] || fail "Missing overlay file: $relative"
    backup_path "$target"
    install -d -m 0755 "$(dirname -- "$target")"
    install -m "$mode" "$source" "$target"
}

install_tree() {
    local relative=$1 destination=$2
    local source="$source_dir/overlay/$relative" target="$target_root$destination"
    [[ -d "$source" ]] || fail "Missing overlay directory: $relative"
    backup_path "$target"
    install -d -m 0755 "$target"
    rsync -a -- "$source/" "$target/"
}

install_repo_file() {
    local relative=$1 destination=$2 mode=${3:-0644}
    local source="$source_dir/$relative" target="$target_root$destination"
    [[ -f "$source" ]] || fail "Missing repository file: $relative"
    backup_path "$target"
    install -d -m 0755 "$(dirname -- "$target")"
    install -m "$mode" "$source" "$target"
}

log "Backing up replaced paths under $backup_dir"
divert_owned_file /usr/lib/os-release
divert_owned_file /usr/share/applications/org.kde.discover.desktop
divert_owned_file /usr/share/applications/org.kde.systemsettings.desktop
divert_owned_file /usr/share/applications/systemsettings.desktop

install_file etc/os-release /usr/lib/os-release
backup_path "$target_root/etc/os-release"
rm -f -- "$target_root/etc/os-release"
ln -s ../usr/lib/os-release "$target_root/etc/os-release"

for name in issue issue.net lsb-release raksha-release legal motd; do
    install_file "etc/$name" "/etc/$name"
done
install_file etc/xdg/kdeglobals /etc/xdg/kdeglobals
install_file etc/xdg/kcm-about-distrorc /etc/xdg/kcm-about-distrorc
install_file etc/xdg/kickoffrc /etc/xdg/kickoffrc
install_file etc/sddm.conf.d/10-raksha.conf /etc/sddm.conf.d/10-raksha.conf
install_file etc/default/grub.d/10-raksha-branding.cfg /etc/default/grub.d/10-raksha-branding.cfg
install_file etc/profile.d/raksha.sh /etc/profile.d/raksha.sh 0755

install_tree boot/grub/themes/raksha /boot/grub/themes/raksha
install_tree usr/share/backgrounds/raksha /usr/share/backgrounds/raksha
install_tree usr/share/plasma/look-and-feel/org.raksha.desktop /usr/share/plasma/look-and-feel/org.raksha.desktop
install_tree usr/share/plymouth/themes/raksha /usr/share/plymouth/themes/raksha
install_tree usr/share/sddm/themes/raksha /usr/share/sddm/themes/raksha

install_file usr/share/fonts/FontPathiraarachchiAncientHelaScriptBold-E4YWg.otf \
    /usr/share/fonts/FontPathiraarachchiAncientHelaScriptBold-E4YWg.otf
install_file usr/share/applications/org.kde.discover.desktop \
    /usr/share/applications/org.kde.discover.desktop
install_file usr/share/applications/org.kde.systemsettings.desktop \
    /usr/share/applications/org.kde.systemsettings.desktop
install_file usr/share/applications/systemsettings.desktop \
    /usr/share/applications/systemsettings.desktop
install_file usr/share/xsessions/raksha.desktop /usr/share/xsessions/raksha.desktop

bootstrap_args=(--source-dir "$source_dir" --user "$target_user" --integrate-runtime)
[[ -z "$target_root" ]] || bootstrap_args+=(--root "$target_root")
log "Installing canonical Raksha configuration"
bash "$source_dir/scripts/config/bootstrap-raksha-config.sh" "${bootstrap_args[@]}"

log "Installing Raksha first-boot and desktop onboarding"
install_repo_file scripts/raksha-firstboot.sh /usr/local/bin/raksha-firstboot 0755
install_repo_file scripts/raksha-whatsapp-setup.sh /usr/local/bin/raksha-whatsapp-setup 0755
install_repo_file scripts/onboarding/raksha-welcome.sh /usr/local/bin/raksha-welcome 0755
install_repo_file systemd/raksha-firstboot.service /etc/systemd/system/raksha-firstboot.service
install_repo_file config/gateway/gateway.json "/home/$target_user/.raksha/gateway.json"

autostart_dir="$target_root/home/$target_user/.config/autostart"
install -d -m 0755 "$autostart_dir"
install -m 0644 "$source_dir/config/onboarding/raksha-welcome.desktop" \
    "$autostart_dir/raksha-welcome.desktop"
if [[ -z "$target_root" ]] && id "$target_user" >/dev/null 2>&1; then
    chown -R "$target_user:$target_user" \
        "/home/$target_user/.raksha" \
        "/home/$target_user/.config"
fi

if [[ -z "$target_root" ]]; then
    systemctl enable NetworkManager.service sddm.service >/dev/null 2>&1 || true
    systemctl set-default graphical.target >/dev/null
fi

if [[ "$refresh_boot" == true ]]; then
    if [[ -n "$target_root" ]]; then
        log "Skipping boot refresh for alternate root; run it after booting or from a prepared chroot"
    else
        command -v plymouth-set-default-theme >/dev/null 2>&1 && plymouth-set-default-theme raksha
        command -v update-initramfs >/dev/null 2>&1 && update-initramfs -u -k all
        command -v update-grub >/dev/null 2>&1 && update-grub
    fi
fi

log "Installing Raksha terminal identity (fastfetch + braille sigil + Bash/Zsh hook)"
fetch_args=(--source-dir "$source_dir" --user "$target_user")
[[ -z "$target_root" ]] || fetch_args+=(--root "$target_root")
[[ "$skip_packages" == true ]] && fetch_args+=(--no-pkg-install)
bash "$source_dir/scripts/setup/install-raksha-fetch.sh" "${fetch_args[@]}"

runtime_mode="skipped"
if [[ "$skip_runtime" != true && -z "$runtime_bundle" ]]; then
    artifact_dir="$source_dir/artifacts/raksha-runtime"
    if [[ -f "$artifact_dir/parts.sha256" && -f "$artifact_dir/bundle.sha256" ]]; then
        command -v zstd >/dev/null 2>&1 || fail "zstd is required to unpack the Raksha runtime"

        if git -C "$source_dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
            command -v git-lfs >/dev/null 2>&1 || command -v git >/dev/null 2>&1 || \
                fail "git-lfs is required to acquire the repository runtime"
            log "Acquiring repository-owned Ash and Gemma 4 payload through Git LFS"
            git -C "$source_dir" lfs pull --include='artifacts/raksha-runtime/*.part-*' --exclude=''
        fi

        log "Verifying every repository runtime part"
        (cd "$artifact_dir" && sha256sum -c parts.sha256)
        mapfile -t runtime_parts < <(find "$artifact_dir" -maxdepth 1 -type f \
            -name 'raksha-runtime.tar.zst.part-*' -print | sort)
        (( ${#runtime_parts[@]} > 0 )) || fail "Repository runtime has no payload parts"

        runtime_work_dir=$(mktemp -d -t raksha-runtime.XXXXXXXX)
        runtime_archive="$runtime_work_dir/raksha-runtime.tar.zst"
        for part in "${runtime_parts[@]}"; do
            cat -- "$part" >> "$runtime_archive"
        done
        (cd "$runtime_work_dir" && sha256sum -c "$artifact_dir/bundle.sha256")

        install -d -m 0700 "$runtime_work_dir/extracted"
        tar --zstd -xf "$runtime_archive" -C "$runtime_work_dir/extracted"
        runtime_bundle=$(find "$runtime_work_dir/extracted" -mindepth 1 -maxdepth 1 \
            -type d -exec test -x '{}/INSTALL.sh' \; -print -quit)
        [[ -n "$runtime_bundle" ]] || fail "Verified runtime archive contains no executable INSTALL.sh"
        runtime_mode="bundle"
    else
        runtime_mode="source"
    fi
elif [[ "$skip_runtime" != true && -n "$runtime_bundle" ]]; then
    runtime_mode="bundle"
fi

if [[ "$runtime_mode" == "bundle" ]]; then
    runtime_bundle=$(cd -- "$runtime_bundle" && pwd)
    [[ -x "$runtime_bundle/INSTALL.sh" ]] || fail "Runtime bundle has no executable INSTALL.sh"
    [[ -f "$runtime_bundle/manifest.sha256" ]] || fail "Runtime bundle has no manifest.sha256"
    runtime_args=(--user "$target_user")
    [[ "$start_runtime" == true ]] || runtime_args+=(--no-start)
    log "Installing checksum-verified Raksha/Ash runtime bundle"
    "$runtime_bundle/INSTALL.sh" "${runtime_args[@]}"
    install -d -m 0755 "$target_root/var/lib/raksha"
    touch "$target_root/var/lib/raksha/installed"
    if [[ -z "$target_root" ]]; then
        systemctl enable raksha-firstboot.service >/dev/null
    fi
elif [[ "$runtime_mode" == "source" ]]; then
    log "No local Git LFS runtime archive present; installing Ash cognitive stack directly from repository source"
    REPO_DIR="$source_dir" ASH_USER="$target_user" bash "$source_dir/scripts/install-ash-runtime.sh"
    for unit in /etc/systemd/system/ash-*.service /etc/systemd/system/raksha-*.service; do
        [[ -f "$unit" ]] || continue
        sed -i \
            -e "s|^User=raksha$|User=$target_user|g" \
            -e "s|^Group=raksha$|Group=$target_user|g" \
            -e "s|/home/raksha|/home/$target_user|g" "$unit"
    done
    if [[ -z "$target_root" ]]; then
        systemctl daemon-reload
        if [[ "$start_runtime" == true ]]; then
            systemctl restart raksha-harness.service raksha-dashboard.service 2>/dev/null || true
        fi
    fi
    install -d -m 0755 "$target_root/var/lib/raksha"
    touch "$target_root/var/lib/raksha/installed"
fi

log "Installing the native Raksha Sentry watchdog"
sentry_args=()
[[ -z "$target_root" ]] || sentry_args+=(--root "$target_root")
bash "$source_dir/scripts/setup/install-raksha-sentry.sh" "${sentry_args[@]}"
if [[ "$start_runtime" == true ]]; then
    systemctl start sentry-watchdog.service
fi

state_dir="$target_root/var/lib/raksha"
install -d -m 0755 "$state_dir"
cat > "$state_dir/conversion-state" <<EOF
format=1
installed_at=$(date --iso-8601=seconds)
source_commit=$source_commit
source_dirty=$source_dirty
source_repository=$source_repository
target_user=$target_user
backup_dir=${backup_dir#"$target_root"}
runtime_mode=$runtime_mode
runtime_bundle_installed=$([[ "$runtime_mode" == "bundle" ]] && echo true || echo false)
EOF
chmod 0644 "$state_dir/conversion-state"

grep -Fqx 'PRETTY_NAME="Raksha OS 5.2.0"' "$target_root/usr/lib/os-release" || fail "Raksha identity verification failed"
[[ -f "$target_root/usr/share/plasma/look-and-feel/org.raksha.desktop/metadata.json" ]] || fail "Plasma branding verification failed"
[[ -f "$target_root/usr/share/applications/org.kde.discover.desktop" ]] || fail "Discover launcher verification failed"
[[ -f "$target_root/usr/share/raksha/raksha_sigil.txt" ]] || fail "Raksha sigil verification failed"
[[ -x "$target_root/usr/local/bin/rakshafetch" ]] || fail "rakshafetch verification failed"
python3 "$source_dir/scripts/config/validate-raksha-config.py" "$target_root/etc/raksha/config.yaml"

if [[ "$runtime_mode" == "bundle" ]]; then
    model="$target_root/home/$target_user/llama.cpp/models/gemma-4-E2B_q4_0-it.gguf"
    [[ -f "$model" ]] || fail "Gemma 4 verification failed: model is missing"
    [[ $(stat -c %s "$model") == 3349516256 ]] || fail "Gemma 4 verification failed: unexpected size"
    [[ $(sha256sum "$model" | awk '{print $1}') == fa401b55b07ee70a54c6dae3903c783a6e65064312529ea57175cb5f8dec6634 ]] || \
        fail "Gemma 4 verification failed: SHA-256 mismatch"
    [[ -x "$target_root/home/$target_user/llama.cpp/runtime/cpu/llama-server" ]] || \
        fail "CPU inference fallback verification failed"
fi

log "Raksha conversion foundation installed successfully"
log "Backup: ${backup_dir#"$target_root"}"
log "A reboot is required to enter the Raksha-branded desktop and boot path"
if [[ "$runtime_mode" == "skipped" ]]; then
    log "Ash runtime was explicitly skipped"
elif [[ "$runtime_mode" == "source" ]]; then
    log "Ash core, Harness, Dashboard, Reflexes, Sentry, and rakshafetch installed from source"
else
    log "Ash, Harness and the verified Gemma 4 model are installed; WhatsApp pairing is offered at first KDE login"
fi
