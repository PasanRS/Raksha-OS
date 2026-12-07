#!/usr/bin/env bash
# ═════════════════════════════════════════════════════════════════════════════
# Raksha OS — Seamless Online Installer (curl | bash)
#
# Quick install (auto-detects your Linux system):
#   curl -fsSL https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/install.sh | sudo bash
#
# Terminal identity only (Raksha braille sigil + fastfetch on Bash/Zsh):
#   curl -fsSL https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/install.sh | bash -s -- --identity-only
#
# Download & verify the v5.2.0 bootable Live + Calamares ISO:
#   curl -fsSL https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/install.sh | bash -s -- --download-iso
#
# Repository: https://github.com/PasanRS/Raksha-OS
# License:    Apache-2.0
# ═════════════════════════════════════════════════════════════════════════════

main() {
    set -Eeuo pipefail

    local REPO_SLUG="PasanRS/Raksha-OS"
    local REPO_URL="https://github.com/${REPO_SLUG}.git"
    local REPO_REF="main"
    local ISO_RELEASE_TAG="v5.2.0"

    local mode="auto"
    local source_dir=""
    local target_user="${SUDO_USER:-${USER:-}}"
    local dry_run=false
    local assume_yes=false
    local skip_packages=false
    local skip_ai=false
    local start_services=false
    local runtime_bundle=""
    local out_dir="./raksha-os-iso"
    local uninstall_mode=false
    local orig_args=("$@")

    local work_dir=""
    cleanup() {
        if [[ -n "${work_dir:-}" && -d "${work_dir:-}" ]]; then
            rm -rf -- "$work_dir"
        fi
    }
    trap cleanup EXIT

    # ANSI colors (disabled automatically when not a TTY)
    local C_RESET="" C_CYAN="" C_AMBER="" C_GREEN="" C_RED="" C_DIM="" C_BOLD=""
    if [[ -t 1 ]]; then
        C_RESET=$'\033[0m'
        C_CYAN=$'\033[1;36m'
        C_AMBER=$'\033[1;33m'
        C_GREEN=$'\033[1;32m'
        C_RED=$'\033[1;31m'
        C_DIM=$'\033[2m'
        C_BOLD=$'\033[1m'
    fi

    banner() {
        printf '\n%s' "$C_CYAN"
        cat <<'EOF'
  ██████╗  █████╗ ██╗  ██╗███████╗██╗  ██╗ █████╗      ██████╗ ███████╗
  ██╔══██╗██╔══██╗██║ ██╔╝██╔════╝██║  ██║██╔══██╗    ██╔═══██╗██╔════╝
  ██████╔╝███████║█████╔╝ ███████╗███████║███████║    ██║   ██║███████╗
  ██╔══██╗██╔══██║██╔═██╗ ╚════██║██╔══██║██╔══██║    ██║   ██║╚════██║
  ██║  ██║██║  ██║██║  ██╗███████║██║  ██║██║  ██║    ╚██████╔╝███████║
  ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝  ╚═╝╚══════╝╚═╝  ╚═╝╚═╝  ╚═╝     ╚═════╝ ╚══════╝
EOF
        printf '%s  🜂 AWARENESS, NOT PERMISSION.  %s(Online Installer • v5.2)%s\n\n' \
            "$C_AMBER" "$C_DIM" "$C_RESET"
    }

    info() { printf '%s[raksha]%s %s\n' "$C_CYAN" "$C_RESET" "$*"; }
    ok()   { printf '%s[  ok  ]%s %s\n' "$C_GREEN" "$C_RESET" "$*"; }
    warn() { printf '%s[ warn ]%s %s\n' "$C_AMBER" "$C_RESET" "$*" >&2; }
    fail() { printf '%s[error ]%s %s\n' "$C_RED" "$C_RESET" "$*" >&2; exit 1; }

    usage() {
        cat <<'EOF'
Raksha OS Online Installer

Usage:
  curl -fsSL https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/install.sh | sudo bash
  curl -fsSL https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/install.sh | sudo bash -s -- [options]

Modes:
  --mode auto           Auto-select best mode (default):
                          • Native Debian 13  → full OS conversion + Ash + Sentry + rakshafetch
                          • Other Linux       → universal Raksha cognitive layer + Sentry + rakshafetch
  --mode full, --full   Full Debian 13 → Raksha OS conversion (KDE, GRUB, Plymouth, SDDM, Ash, Sentry, fetch)
  --mode layer, --layer Universal Linux Raksha layer (Ash core, Harness, Dashboard, Sentry, wallpapers, fetch)
  --identity-only       Install ONLY Raksha braille sigil + fastfetch + rakshafetch on Bash/Zsh
  --download-iso        Download, SHA-256 verify, and reassemble the v5.2.0 Live + Calamares ISO
  --uninstall           Remove Raksha fetch shell hooks and disable Raksha services (keeps user data)

Options:
  --user USER           Target desktop username (default: SUDO_USER or current user)
  --source-dir PATH     Use an existing local Raksha-OS checkout instead of downloading
  --ref REF             Git branch or tag to install from (default: main)
  --runtime-bundle PATH Verified offline Raksha/Gemma 4 runtime bundle (for --mode full)
  --skip-packages       Skip system package installation
  --skip-ai             Skip Ash cognitive services (install branding/config/fetch/Sentry only)
  --start               Start Ash Harness, Dashboard, and Sentry services immediately
  --out DIR             Output directory for --download-iso (default: ./raksha-os-iso)
  --dry-run             Inspect detected environment and planned actions without making changes
  -y, --yes             Skip confirmation countdown
  -h, --help            Show this help
EOF
    }

    while (($#)); do
        case "$1" in
            --mode) mode=${2:?missing value after --mode}; shift 2 ;;
            --full|--convert) mode="full"; shift ;;
            --layer|--cognitive) mode="layer"; shift ;;
            --identity-only|--fetch-only) mode="identity"; shift ;;
            --download-iso|--iso) mode="iso"; shift ;;
            --uninstall) uninstall_mode=true; shift ;;
            --user) target_user=${2:?missing user after --user}; shift 2 ;;
            --source-dir) source_dir=${2:?missing path after --source-dir}; shift 2 ;;
            --ref) REPO_REF=${2:?missing ref after --ref}; shift 2 ;;
            --runtime-bundle) runtime_bundle=${2:?missing path after --runtime-bundle}; shift 2 ;;
            --skip-packages) skip_packages=true; shift ;;
            --skip-ai|--skip-runtime) skip_ai=true; shift ;;
            --start|--start-runtime) start_services=true; shift ;;
            --out) out_dir=${2:?missing path after --out}; shift 2 ;;
            --dry-run) dry_run=true; shift ;;
            -y|--yes) assume_yes=true; shift ;;
            -h|--help) usage; exit 0 ;;
            *) fail "Unknown option: $1 (try --help)" ;;
        esac
    done

    banner

    # ── Uninstall flow ───────────────────────────────────────────────────────
    if [[ "$uninstall_mode" == true ]]; then
        info "Removing Raksha terminal fetch hooks..."
        local rc_home="${HOME:-/root}"
        if [[ -n "$target_user" && "$target_user" != "root" ]]; then
            local ent
            ent=$(getent passwd "$target_user" 2>/dev/null | cut -d: -f6 || true)
            [[ -n "$ent" ]] && rc_home="$ent"
        fi
        for rc in "$rc_home/.bashrc" "$rc_home/.zshrc" /root/.bashrc; do
            if [[ -f "$rc" ]] && grep -Fq "# >>> Raksha OS Identity Fetch >>>" "$rc"; then
                sed -i '/# >>> Raksha OS Identity Fetch >>>/,/# <<< Raksha OS Identity Fetch <<</d' "$rc"
                ok "Removed fetch hook from $rc"
            fi
        done
        if [[ ${EUID} -eq 0 ]]; then
            rm -f /etc/profile.d/raksha-fetch.sh /usr/local/bin/rakshafetch
            if command -v systemctl >/dev/null 2>&1; then
                for svc in raksha-harness.service raksha-dashboard.service ash-interface.service \
                           ash-defibrillator.service raksha-defibrillator.service sentry-watchdog.service \
                           ash-heartbeat.timer ash-dreaming.timer ash-memory.timer; do
                    systemctl disable --now "$svc" 2>/dev/null || true
                done
            fi
            ok "System hooks removed and Raksha services disabled (data in /var/lib/ash preserved)."
        else
            rm -f "$rc_home/.local/bin/rakshafetch"
            ok "User fetch hooks removed."
        fi
        exit 0
    fi

    # ── ISO Download & Verify flow ───────────────────────────────────────────
    if [[ "$mode" == "iso" ]]; then
        command -v curl >/dev/null 2>&1 || fail "curl is required to download the ISO."
        command -v sha256sum >/dev/null 2>&1 || fail "sha256sum is required to verify the ISO."

        local base_url="https://github.com/${REPO_SLUG}/releases/download/${ISO_RELEASE_TAG}"
        info "Preparing Raksha OS ${ISO_RELEASE_TAG} Live + Calamares ISO download"
        info "Destination: ${out_dir}"
        if [[ "$dry_run" == true ]]; then
            info "[dry-run] Would download SHA256SUMS + 9 split parts (~5.64 GiB) from ${base_url}"
            info "[dry-run] Would verify every part, reassemble raksha-os-5.2.0-amd64.iso, and verify final SHA-256."
            exit 0
        fi

        mkdir -p "$out_dir"
        cd "$out_dir"
        info "Downloading SHA256SUMS..."
        curl -fL --retry 3 --progress-bar "${base_url}/SHA256SUMS" -o SHA256SUMS

        local i part
        for i in 00 01 02 03 04 05 06 07 08; do
            part="raksha-os-5.2.0-amd64.iso.part-${i}"
            info "Downloading ${part} ($(printf '%d' $((10#$i + 1)))/9)..."
            curl -fL -C - --retry 5 --progress-bar "${base_url}/${part}" -o "${part}"
        done

        info "Verifying split part checksums..."
        grep 'iso\.part-' SHA256SUMS | sha256sum -c -
        ok "All 9 ISO parts verified."

        info "Reassembling raksha-os-5.2.0-amd64.iso..."
        cat raksha-os-5.2.0-amd64.iso.part-* > raksha-os-5.2.0-amd64.iso

        info "Verifying final ISO SHA-256..."
        grep '  raksha-os-5.2.0-amd64.iso$' SHA256SUMS | sha256sum -c -
        ok "Verified ISO ready at: $(pwd)/raksha-os-5.2.0-amd64.iso"
        printf '\n  Write to USB (replace /dev/sdX carefully):\n'
        printf '    sudo dd if="%s/raksha-os-5.2.0-amd64.iso" of=/dev/sdX bs=4M status=progress oflag=sync\n\n' "$(pwd)"
        exit 0
    fi

    # ── Detect Host Environment ──────────────────────────────────────────────
    [[ "$(uname -s)" == "Linux" ]] || fail "Raksha OS installer supports Linux hosts only."

    local os_id="unknown" os_version="" os_codename="" os_pretty="Linux"
    if [[ -r /etc/os-release ]]; then
        os_id=$(awk -F= '$1=="ID" {gsub(/^"|"$/, "", $2); print $2}' /etc/os-release)
        os_version=$(awk -F= '$1=="VERSION_ID" {gsub(/^"|"$/, "", $2); print $2}' /etc/os-release)
        os_codename=$(awk -F= '$1=="VERSION_CODENAME" {gsub(/^"|"$/, "", $2); print $2}' /etc/os-release)
        os_pretty=$(awk -F= '$1=="PRETTY_NAME" {gsub(/^"|"$/, "", $2); print $2}' /etc/os-release)
    fi

    local is_bedrock=false
    [[ -d /bedrock/strata ]] && is_bedrock=true

    local is_debian13=false
    if [[ "$os_id" == "debian" && ( "$os_version" == "13" || "$os_codename" == "trixie" ) && "$is_bedrock" == false ]]; then
        is_debian13=true
    fi

    local pkg_mgr="none"
    if command -v apt-get >/dev/null 2>&1; then pkg_mgr="apt"
    elif command -v pacman >/dev/null 2>&1; then pkg_mgr="pacman"
    elif command -v dnf >/dev/null 2>&1; then pkg_mgr="dnf"
    elif command -v zypper >/dev/null 2>&1; then pkg_mgr="zypper"
    elif command -v apk >/dev/null 2>&1; then pkg_mgr="apk"
    fi

    local resolved_mode="$mode"
    if [[ "$mode" == "auto" ]]; then
        if [[ "$is_debian13" == true ]]; then
            resolved_mode="full"
        else
            resolved_mode="layer"
        fi
    fi

    case "$resolved_mode" in
        full|layer|identity) ;;
        *) fail "Invalid mode '$resolved_mode'. Choose: auto, full, layer, identity, or iso." ;;
    esac

    if [[ "$resolved_mode" == "full" && "$is_debian13" != true ]]; then
        warn "Full OS conversion (--mode full) requires native Debian 13 (trixie); detected: ${os_pretty}."
        warn "Switching safely to universal Raksha Cognitive & Identity Layer mode (--mode layer)."
        resolved_mode="layer"
    fi

    [[ -n "$target_user" ]] || target_user=$(id -un 2>/dev/null || echo "root")

    info "Detected host   : ${os_pretty} ($(uname -m))"
    info "Package manager : ${pkg_mgr}"
    info "Target user     : ${target_user}"
    info "Selected mode   : ${C_BOLD}${resolved_mode}${C_RESET}"

    if [[ "$dry_run" == true ]]; then
        printf '\n'
        info "Dry-run summary (no changes will be made):"
        case "$resolved_mode" in
            full)
                info "  • Acquire Raksha-OS (${REPO_REF}) from GitHub"
                info "  • Run native Debian 13 → Raksha OS converter (KDE, GRUB, Plymouth, SDDM, Discover, OS identity)"
                info "  • Install Raksha canonical config (/etc/raksha/config.yaml)"
                info "  • Install Raksha braille sigil + fastfetch + rakshafetch on Bash/Zsh"
                [[ "$skip_ai" == true ]] \
                    && info "  • Ash cognitive runtime: skipped (--skip-ai)" \
                    || info "  • Install Ash cognitive stack (core, Harness, Dashboard, Reflexes)"
                info "  • Install native Sentry watchdog (sentry-watchdog.service)"
                ;;
            layer)
                info "  • Acquire Raksha-OS (${REPO_REF}) from GitHub"
                info "  • Install Raksha braille sigil + fastfetch + rakshafetch on Bash/Zsh"
                info "  • Install Raksha wallpapers (/usr/share/backgrounds/raksha)"
                info "  • Install canonical Raksha config (/etc/raksha/config.yaml)"
                [[ "$skip_ai" == true ]] \
                    && info "  • Ash cognitive stack: skipped (--skip-ai)" \
                    || info "  • Install Ash core CLI, Harness (:8890), Dashboard (:8889), Reflexes, fresh /var/lib/ash"
                info "  • Install native Sentry watchdog (if systemd + ss + iptables-save are available)"
                ;;
            identity)
                info "  • Acquire Raksha-OS (${REPO_REF}) from GitHub"
                info "  • Install fastfetch + Raksha braille sigil + rakshafetch command + Bash/Zsh startup hook"
                ;;
        esac
        printf '\n'
        ok "Dry-run complete. Re-run without --dry-run to install."
        exit 0
    fi

    # ── Acquire Raksha-OS Source (works with git OR curl+tar!) ───────────────
    acquire_source() {
        if [[ -n "$source_dir" ]]; then
            [[ -d "$source_dir" ]] || fail "--source-dir does not exist: $source_dir"
            source_dir=$(cd -- "$source_dir" && pwd)
            ok "Using local source: $source_dir"
            return 0
        fi

        work_dir=$(mktemp -d -t raksha-online.XXXXXXXX)
        source_dir="$work_dir/Raksha-OS"

        if command -v git >/dev/null 2>&1; then
            info "Cloning ${REPO_SLUG} (${REPO_REF})..."
            if GIT_LFS_SKIP_SMUDGE=1 git clone --quiet --depth 1 --branch "$REPO_REF" "$REPO_URL" "$source_dir" 2>/dev/null; then
                ok "Repository cloned cleanly."
                return 0
            fi
            rm -rf -- "$source_dir"
        fi

        command -v curl >/dev/null 2>&1 || fail "Neither git nor curl is available to download Raksha-OS."
        command -v tar >/dev/null 2>&1 || fail "tar is required to unpack Raksha-OS archive."

        local tar_url="https://github.com/${REPO_SLUG}/archive/refs/heads/${REPO_REF}.tar.gz"
        local tar_file="$work_dir/raksha.tar.gz"
        info "Downloading Raksha-OS archive (${REPO_REF})..."
        if ! curl -fsSL --connect-timeout 15 --max-time 180 "$tar_url" -o "$tar_file"; then
            tar_url="https://github.com/${REPO_SLUG}/archive/refs/tags/${REPO_REF}.tar.gz"
            curl -fsSL --connect-timeout 15 --max-time 180 "$tar_url" -o "$tar_file" \
                || fail "Failed to download Raksha-OS ref '${REPO_REF}' from GitHub."
        fi

        mkdir -p "$work_dir/extract"
        tar -xzf "$tar_file" -C "$work_dir/extract"
        local extracted
        extracted=$(find "$work_dir/extract" -mindepth 1 -maxdepth 1 -type d | head -n 1)
        [[ -n "$extracted" ]] || fail "Downloaded archive was empty."
        mv "$extracted" "$source_dir"
        ok "Archive unpacked cleanly."
    }

    acquire_source

    # ── Auto-elevate with sudo if root is needed for full/layer ──────────────
    if [[ "$resolved_mode" != "identity" && ${EUID} -ne 0 ]]; then
        command -v sudo >/dev/null 2>&1 || fail "Root privileges are required for --mode ${resolved_mode}. Run as root or use --identity-only."
        info "Requesting sudo privileges for system installation..."
        local reexec_args=(--source-dir "$source_dir" --user "$target_user" --mode "$resolved_mode" --ref "$REPO_REF")
        [[ "$assume_yes" == true ]] && reexec_args+=(--yes)
        [[ "$skip_packages" == true ]] && reexec_args+=(--skip-packages)
        [[ "$skip_ai" == true ]] && reexec_args+=(--skip-ai)
        [[ "$start_services" == true ]] && reexec_args+=(--start)
        [[ -n "$runtime_bundle" ]] && reexec_args+=(--runtime-bundle "$runtime_bundle")
        sudo bash "$source_dir/install.sh" "${reexec_args[@]}"
        exit $?
    fi

    # ── Mode 1: Identity Only (Fastfetch + Braille Sigil + Bash/Zsh) ─────────
    if [[ "$resolved_mode" == "identity" ]]; then
        info "Installing Raksha OS terminal identity (braille sigil + fastfetch + Bash/Zsh hook)..."
        local fetch_args=(--source-dir "$source_dir" --user "$target_user" --show)
        [[ ${EUID} -ne 0 ]] && fetch_args+=(--user-only)
        [[ "$skip_packages" == true ]] && fetch_args+=(--no-pkg-install)
        bash "$source_dir/scripts/setup/install-raksha-fetch.sh" "${fetch_args[@]}"
        ok "Raksha terminal identity installed! Open a new Bash/Zsh terminal or run: rakshafetch"
        exit 0
    fi

    # ── Mode 2: Full Debian 13 OS Conversion ─────────────────────────────────
    if [[ "$resolved_mode" == "full" ]]; then
        if [[ "$assume_yes" != true ]]; then
            warn "Native Debian 13 detected — starting FULL Raksha OS conversion in 5 seconds (Ctrl+C to cancel, or use --mode layer)."
            sleep 5
        fi
        local conv_args=(--apply --source-dir "$source_dir" --user "$target_user")
        [[ "$skip_packages" == true ]] && conv_args+=(--skip-packages)
        [[ "$skip_ai" == true ]] && conv_args+=(--skip-runtime)
        [[ "$start_services" == true ]] && conv_args+=(--start-runtime)
        [[ -n "$runtime_bundle" ]] && conv_args+=(--runtime-bundle "$runtime_bundle")

        bash "$source_dir/scripts/setup/convert-debian-to-raksha.sh" "${conv_args[@]}"

        printf '\n'
        ok "Raksha OS full conversion complete!"
        if command -v rakshafetch >/dev/null 2>&1; then
            rakshafetch || true
        fi
        printf '\n  Next steps:\n'
        printf '    1. Reboot to enter the Raksha GRUB → 27-frame Plymouth → SDDM → KDE desktop.\n'
        printf '    2. Open any terminal to see rakshafetch, or run: ash-status\n'
        printf '    3. Dashboard: http://127.0.0.1:8889  |  Harness: http://127.0.0.1:8890\n\n'
        exit 0
    fi

    # ── Mode 3: Universal Linux Raksha Cognitive & Identity Layer ────────────
    info "Installing Raksha OS Universal Layer (Terminal Identity + Ash Core + Harness + Dashboard + Sentry)..."

    # Step 1: Base dependencies
    if [[ "$skip_packages" == false ]]; then
        info "[1/6] Ensuring base dependencies (curl, rsync, python3, yaml, venv, sqlite3)..."
        case "$pkg_mgr" in
            apt)
                apt-get update -qq || true
                DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
                    ca-certificates curl rsync sqlite3 python3 python3-venv python3-pip python3-yaml >/dev/null 2>&1 || true
                ;;
            pacman)
                pacman -Sy --noconfirm --needed ca-certificates curl rsync sqlite python python-pip python-yaml >/dev/null 2>&1 || true
                ;;
            dnf)
                dnf install -y ca-certificates curl rsync sqlite python3 python3-pip python3-pyyaml >/dev/null 2>&1 || true
                ;;
            zypper)
                zypper --non-interactive install ca-certificates curl rsync sqlite3 python3 python3-pip python3-PyYAML >/dev/null 2>&1 || true
                ;;
            apk)
                apk add --no-cache ca-certificates curl rsync sqlite python3 py3-pip py3-yaml bash >/dev/null 2>&1 || true
                ;;
        esac
        ok "Base dependencies checked."
    fi

    # Step 2: Raksha Terminal Identity (Sigil + Fastfetch + Bash/Zsh hook)
    info "[2/6] Installing Raksha braille sigil + fastfetch + Bash/Zsh startup hook..."
    local fetch_args=(--source-dir "$source_dir" --user "$target_user")
    [[ "$skip_packages" == true ]] && fetch_args+=(--no-pkg-install)
    bash "$source_dir/scripts/setup/install-raksha-fetch.sh" "${fetch_args[@]}"
    ok "Terminal identity installed."

    # Step 3: Raksha Wallpapers & Branding Assets
    info "[3/6] Installing Raksha OS wallpapers and branding assets..."
    if [[ -d "$source_dir/overlay/usr/share/backgrounds/raksha" ]]; then
        install -d -m 0755 /usr/share/backgrounds/raksha
        cp -a "$source_dir/overlay/usr/share/backgrounds/raksha/." /usr/share/backgrounds/raksha/
        ok "Wallpapers installed to /usr/share/backgrounds/raksha"
    fi

    # Step 4: Canonical Raksha Configuration
    info "[4/6] Installing canonical Raksha configuration (/etc/raksha/config.yaml)..."
    if python3 -c 'import yaml' >/dev/null 2>&1 && id "$target_user" >/dev/null 2>&1; then
        bash "$source_dir/scripts/config/bootstrap-raksha-config.sh" \
            --source-dir "$source_dir" --user "$target_user" --integrate-runtime >/dev/null
        ok "Canonical config validated and installed."
    else
        install -d -m 0755 /etc/raksha
        install -m 0644 "$source_dir/config/raksha/config.yaml" /etc/raksha/config.yaml
        warn "python3-yaml unavailable or user missing; installed /etc/raksha/config.yaml without runtime wiring."
    fi

    # Step 5: Ash Cognitive Stack (Core CLI, Harness, Dashboard, Reflexes)
    if [[ "$skip_ai" == false ]]; then
        info "[5/6] Installing Ash cognitive stack (CLI, Harness :8890, Dashboard :8889, Reflexes)..."
        if REPO_DIR="$source_dir" ASH_USER="$target_user" bash "$source_dir/scripts/install-ash-runtime.sh" >/dev/null 2>&1; then
            # Adapt systemd units from default User=raksha to actual desktop user
            for unit in /etc/systemd/system/ash-*.service /etc/systemd/system/raksha-*.service; do
                [[ -f "$unit" ]] || continue
                sed -i \
                    -e "s|^User=raksha$|User=${target_user}|g" \
                    -e "s|^Group=raksha$|Group=${target_user}|g" \
                    -e "s|/home/raksha|/home/${target_user}|g" "$unit"
            done
            if command -v systemctl >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
                systemctl daemon-reload 2>/dev/null || true
                if [[ "$start_services" == true ]]; then
                    systemctl restart raksha-harness.service raksha-dashboard.service 2>/dev/null || true
                fi
            fi
            ok "Ash cognitive stack installed (commands: raksha-ash, raksha-chat, ash-status)."
        else
            warn "Ash runtime setup encountered a non-fatal warning (see /var/log/raksha-install.log)."
        fi
    else
        info "[5/6] Skipping Ash cognitive stack (--skip-ai)."
    fi

    # Step 6: Native Sentry Watchdog
    info "[6/6] Installing native Raksha Sentry watchdog..."
    if command -v systemctl >/dev/null 2>&1 && command -v ss >/dev/null 2>&1 && command -v iptables-save >/dev/null 2>&1 && [[ -d /run/systemd/system ]]; then
        bash "$source_dir/scripts/setup/install-raksha-sentry.sh" >/dev/null
        if [[ "$start_services" == true ]]; then
            systemctl start sentry-watchdog.service 2>/dev/null || true
        fi
        ok "Sentry watchdog installed (sentry-watchdog.service)."
    else
        warn "Skipping sentry-watchdog.service (requires systemd, ss, and iptables-save)."
    fi

    # Record installation state
    install -d -m 0755 /var/lib/raksha
    cat > /var/lib/raksha/online-install-state <<EOF
installed_at=$(date --iso-8601=seconds)
mode=${resolved_mode}
repo=${REPO_SLUG}
ref=${REPO_REF}
target_user=${target_user}
host_os=${os_pretty}
EOF
    chmod 0644 /var/lib/raksha/online-install-state

    printf '\n'
    ok "Raksha OS Universal Layer installed seamlessly!"
    printf '\n'

    # Immediately project the Raksha sigil + live telemetry
    if command -v rakshafetch >/dev/null 2>&1; then
        rakshafetch || true
    fi

    printf '\n  %sQuick Commands:%s\n' "$C_BOLD" "$C_RESET"
    printf '    • %srakshafetch%s                        — Display Raksha sigil & telemetry (auto-runs on new Bash/Zsh)\n' "$C_CYAN" "$C_RESET"
    printf '    • %sash-status%s                         — Inspect Ash cognitive services & memory\n' "$C_CYAN" "$C_RESET"
    printf '    • %ssudo systemctl start raksha-harness raksha-dashboard%s — Start Harness (:8890) & Dashboard (:8889)\n' "$C_CYAN" "$C_RESET"
    printf '    • %s/var/lib/ash/identity/.env%s         — Configure local LLM or optional API keys\n\n' "$C_CYAN" "$C_RESET"
}

main "$@"
