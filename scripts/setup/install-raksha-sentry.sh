#!/usr/bin/env bash
# Install Raksha's native Sentry watchdog into the host or an offline root.
set -euo pipefail

source_dir=$(cd -- "$(dirname -- "$0")/../.." && pwd)
target_root=

if [[ $# -eq 2 && $1 == --root && $2 == /* && -d $2 ]]; then
    target_root=$(realpath -- "$2")
    if [[ $target_root == / ]]; then
        printf '%s\n' 'Pass no arguments for a live installation.' >&2
        exit 2
    fi
elif [[ $# -ne 0 ]]; then
    printf 'Usage: %s [--root /path/to/target]\n' "$0" >&2
    exit 2
fi

if [[ -z $target_root ]]; then
    for tool in ss iptables-save; do
        command -v "$tool" >/dev/null || {
            printf 'Sentry requires %s\n' "$tool" >&2
            exit 1
        }
    done
fi

unit=sentry-watchdog.service
unit_dir="$target_root/etc/systemd/system"
payload_dir="$target_root/usr/lib/raksha/sentry"
mkdir -p -- "$unit_dir" "$payload_dir" "$target_root/opt/sentry/.baseline"

if [[ -f "$unit_dir/$unit" ]] && ! cmp -s "$source_dir/systemd/$unit" "$unit_dir/$unit"; then
    mkdir -p -- "$target_root/var/backups"
    backup_dir=$(mktemp -d "$target_root/var/backups/raksha-sentry.XXXXXXXX")
    cp -a -- "$unit_dir/$unit" "$backup_dir/"
    printf 'Previous Sentry unit saved to %s\n' "$backup_dir"
fi

install -m 0755 "$source_dir/src/sentry/watchdog.sh" "$payload_dir/watchdog.sh"
install -m 0644 "$source_dir/src/sentry/notify.sh" "$payload_dir/notify.sh"
install -m 0644 "$source_dir/systemd/$unit" "$unit_dir/$unit"

if [[ -n $target_root ]]; then
    systemctl --root="$target_root" enable "$unit"
else
    systemctl enable "$unit"
    systemctl daemon-reload 2>/dev/null || true
fi
