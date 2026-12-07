#!/usr/bin/env bash
# Install Raksha OS terminal identity (braille sigil + fastfetch + rakshafetch + Bash/Zsh hook).
# Works system-wide (as root), in an offline root (--root), or user-only (without root).

set -Eeuo pipefail

source_dir=""
target_root=""
target_user="${SUDO_USER:-${USER:-}}"
install_pkg=true
user_only=false
show_after=false

usage() {
    cat <<'EOF'
Usage:
  sudo ./install-raksha-fetch.sh [options]
  ./install-raksha-fetch.sh --user-only [options]

Options:
  --source-dir PATH   Path to Raksha-OS repository checkout.
  --user USER         Target desktop user account (default: SUDO_USER or current user).
  --root PATH         Install into an offline/alternate root filesystem.
  --no-pkg-install    Skip installing the fastfetch package automatically.
  --user-only         Install into $HOME only (no root required).
  --show              Run rakshafetch after installation completes.
  -h, --help          Show this help.
EOF
}

log() {
    printf '[raksha-fetch] %s\n' "$*"
}

warn() {
    printf '[raksha-fetch] WARN: %s\n' "$*" >&2
}

fail() {
    printf '[raksha-fetch] ERROR: %s\n' "$*" >&2
    exit 1
}

while (($#)); do
    case "$1" in
        --source-dir) source_dir=${2:?missing path after --source-dir}; shift 2 ;;
        --user) target_user=${2:?missing user after --user}; shift 2 ;;
        --root) target_root=${2:?missing path after --root}; shift 2 ;;
        --no-pkg-install) install_pkg=false; shift ;;
        --user-only) user_only=true; shift ;;
        --show) show_after=true; shift ;;
        -h|--help) usage; exit 0 ;;
        *) fail "Unknown option: $1" ;;
    esac
done

if [[ -n "$target_root" ]]; then
    [[ "$target_root" == /* ]] || fail "--root must be an absolute path"
    target_root=${target_root%/}
    install_pkg=false
fi

if [[ -z "$source_dir" ]]; then
    script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
    source_dir=$(cd -- "$script_dir/../.." && pwd)
fi

sigil_src="$source_dir/overlay/usr/share/raksha/raksha_sigil.txt"
config_src="$source_dir/overlay/etc/raksha/fastfetch.jsonc"
bin_src="$source_dir/overlay/usr/local/bin/rakshafetch"
profile_src="$source_dir/overlay/etc/profile.d/raksha-fetch.sh"

for f in "$sigil_src" "$config_src" "$bin_src" "$profile_src"; do
    [[ -f "$f" ]] || fail "Missing required Raksha fetch asset: $f"
done

if [[ "$user_only" == false && -z "$target_root" && ${EUID} -ne 0 ]]; then
    user_only=true
    install_pkg=false
    log "Not running as root; switching to --user-only mode."
fi

arch=$(uname -m 2>/dev/null || echo "x86_64")

install_fastfetch_pkg() {
    if command -v fastfetch >/dev/null 2>&1; then
        log "fastfetch already installed ($(fastfetch --version 2>/dev/null | head -n 1 || echo ok))"
        return 0
    fi
    if [[ "$install_pkg" != true ]]; then
        return 0
    fi

    log "Installing fastfetch..."
    if command -v apt-get >/dev/null 2>&1; then
        if apt-cache show fastfetch >/dev/null 2>&1; then
            DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends fastfetch >/dev/null 2>&1 && return 0
        fi
        # Try refreshing apt index once
        apt-get update -qq >/dev/null 2>&1 || true
        if apt-cache show fastfetch >/dev/null 2>&1; then
            DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends fastfetch >/dev/null 2>&1 && return 0
        fi
        # Fallback for Debian 12 / Ubuntu 22.04 / 24.04: official GitHub release .deb
        local deb_arch=""
        case "$arch" in
            x86_64|amd64) deb_arch="amd64" ;;
            aarch64|arm64) deb_arch="aarch64" ;;
        esac
        if [[ -n "$deb_arch" ]] && command -v curl >/dev/null 2>&1 && command -v dpkg >/dev/null 2>&1; then
            local tmp_deb
            tmp_deb=$(mktemp -t fastfetch.XXXXXX.deb)
            local url="https://github.com/fastfetch-cli/fastfetch/releases/latest/download/fastfetch-linux-${deb_arch}.deb"
            log "fastfetch not in apt repo; fetching official release package ($deb_arch)..."
            if curl -fsSL --connect-timeout 15 --max-time 60 "$url" -o "$tmp_deb"; then
                if dpkg -i "$tmp_deb" >/dev/null 2>&1 || apt-get install -f -y >/dev/null 2>&1; then
                    rm -f -- "$tmp_deb"
                    return 0
                fi
            fi
            rm -f -- "$tmp_deb"
        fi
    elif command -v pacman >/dev/null 2>&1; then
        pacman -Sy --noconfirm --needed fastfetch >/dev/null 2>&1 && return 0
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y fastfetch >/dev/null 2>&1 && return 0
    elif command -v zypper >/dev/null 2>&1; then
        zypper --non-interactive install fastfetch >/dev/null 2>&1 && return 0
    elif command -v apk >/dev/null 2>&1; then
        apk add --no-cache fastfetch >/dev/null 2>&1 && return 0
    fi

    warn "Could not install fastfetch automatically; rakshafetch will use its built-in sigil fallback until fastfetch is installed."
    return 0
}

render_config() {
    local sigil_path=$1
    local dest=$2
    install -d -m 0755 "$(dirname -- "$dest")"
    if [[ -f "$dest" ]] && ! grep -Fq "raksha_sigil.txt" "$dest" 2>/dev/null; then
        cp -a -- "$dest" "${dest}.pre-raksha.bak"
    fi
    sed \
        -e "s|/usr/share/raksha/raksha_sigil.txt|${sigil_path}|g" \
        -e "s|x86_64|${arch}|g" \
        "$config_src" > "$dest"
    chmod 0644 "$dest"
}

inject_rc_hook() {
    local rc_file=$1
    local extra_path_line=${2:-}
    local start_marker="# >>> Raksha OS Identity Fetch >>>"
    local end_marker="# <<< Raksha OS Identity Fetch <<<"

    if [[ -f "$rc_file" ]] && grep -Fq "$start_marker" "$rc_file"; then
        return 0
    fi

    install -d -m 0755 "$(dirname -- "$rc_file")"
    touch "$rc_file"
    {
        printf '\n%s\n' "$start_marker"
        if [[ -n "$extra_path_line" ]]; then
            printf '%s\n' "$extra_path_line"
        fi
        cat <<'EOF'
if [[ $- == *i* ]] && [[ -t 1 ]] && [[ -z "${RAKSHA_FETCH_SHOWN:-}" ]] && [[ -z "${RAKSHA_NO_FETCH:-}" ]]; then
    if command -v rakshafetch >/dev/null 2>&1; then
        export RAKSHA_FETCH_SHOWN=1
        rakshafetch
    fi
fi
EOF
        printf '%s\n' "$end_marker"
    } >> "$rc_file"
}

resolve_user_home() {
    local user=$1
    if [[ -n "$target_root" ]]; then
        printf '%s/home/%s\n' "$target_root" "$user"
        return 0
    fi
    local entry
    entry=$(getent passwd "$user" 2>/dev/null | cut -d: -f6 || true)
    if [[ -n "$entry" && -d "$entry" ]]; then
        printf '%s\n' "$entry"
    elif [[ "$user" == "root" ]]; then
        printf '/root\n'
    else
        printf '/home/%s\n' "$user"
    fi
}

install_fastfetch_pkg

if [[ "$user_only" == true ]]; then
    user_home="${HOME:?HOME is not set}"
    install -d -m 0755 "$user_home/.local/bin" "$user_home/.config/fastfetch"
    install -m 0644 "$sigil_src" "$user_home/.config/raksha_sigil.txt"
    install -m 0755 "$bin_src" "$user_home/.local/bin/rakshafetch"
    render_config "$user_home/.config/raksha_sigil.txt" "$user_home/.config/fastfetch/config.jsonc"

    path_line='export PATH="$HOME/.local/bin:$PATH"'
    inject_rc_hook "$user_home/.bashrc" "$path_line"
    if [[ -f "$user_home/.zshrc" ]]; then
        inject_rc_hook "$user_home/.zshrc" "$path_line"
    fi

    log "Installed Raksha terminal identity for current user ($user_home)."
    if [[ "$show_after" == true ]]; then
        "$user_home/.local/bin/rakshafetch" || true
    fi
    exit 0
fi

# System-wide installation (live or --root)
install -d -m 0755 \
    "$target_root/usr/share/raksha" \
    "$target_root/usr/local/bin" \
    "$target_root/etc/raksha" \
    "$target_root/etc/profile.d" \
    "$target_root/etc/skel/.config/fastfetch"

install -m 0644 "$sigil_src" "$target_root/usr/share/raksha/raksha_sigil.txt"
install -m 0755 "$bin_src" "$target_root/usr/local/bin/rakshafetch"
install -m 0644 "$profile_src" "$target_root/etc/profile.d/raksha-fetch.sh"
render_config "/usr/share/raksha/raksha_sigil.txt" "$target_root/etc/raksha/fastfetch.jsonc"

# Populate /etc/skel for future users
install -m 0644 "$sigil_src" "$target_root/etc/skel/.config/raksha_sigil.txt"
render_config "/usr/share/raksha/raksha_sigil.txt" "$target_root/etc/skel/.config/fastfetch/config.jsonc"
if [[ -f "$target_root/etc/skel/.bashrc" ]]; then
    inject_rc_hook "$target_root/etc/skel/.bashrc"
fi

# Populate target user's home and Bash/Zsh rc files
if [[ -n "$target_user" && "$target_user" != "root" ]]; then
    user_home=$(resolve_user_home "$target_user")
    if [[ -d "$user_home" || -n "$target_root" ]]; then
        install -d -m 0755 "$user_home/.config/fastfetch"
        install -m 0644 "$sigil_src" "$user_home/.config/raksha_sigil.txt"
        render_config "/usr/share/raksha/raksha_sigil.txt" "$user_home/.config/fastfetch/config.jsonc"
        inject_rc_hook "$user_home/.bashrc"
        if [[ -f "$user_home/.zshrc" ]]; then
            inject_rc_hook "$user_home/.zshrc"
        fi
        if [[ -z "$target_root" ]] && id "$target_user" >/dev/null 2>&1; then
            chown "$target_user:$target_user" "$user_home/.config" 2>/dev/null || true
            chown -R "$target_user:$target_user" \
                "$user_home/.config/fastfetch" \
                "$user_home/.config/raksha_sigil.txt" \
                "$user_home/.bashrc" 2>/dev/null || true
            [[ -f "$user_home/.zshrc" ]] && chown "$target_user:$target_user" "$user_home/.zshrc" 2>/dev/null || true
        fi
        log "Configured Bash/Zsh fastfetch sigil for user '$target_user' ($user_home)"
    fi
fi

# Also configure /root/.bashrc on live systems if root is the primary user
if [[ -z "$target_root" && ( -z "$target_user" || "$target_user" == "root" ) ]]; then
    install -d -m 0755 /root/.config/fastfetch
    install -m 0644 "$sigil_src" /root/.config/raksha_sigil.txt
    render_config "/usr/share/raksha/raksha_sigil.txt" /root/.config/fastfetch/config.jsonc
    inject_rc_hook /root/.bashrc
fi

log "Raksha terminal identity installed (command: rakshafetch)."
if [[ "$show_after" == true && -z "$target_root" ]]; then
    /usr/local/bin/rakshafetch || true
fi
