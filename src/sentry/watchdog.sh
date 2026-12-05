#!/bin/bash
# Sentry watchdog by Ash and Pasan Senanayake, adapted from Sentry v2.
# SPDX-License-Identifier: MIT
set -euo pipefail
umask 027

readonly SENTRY_LOG=/var/log/sentry.log
readonly SENTRY_ALERT_LOG=/var/log/sentry-alerts.log
readonly SENTRY_BASELINE=/opt/sentry/.baseline
readonly WATCHDOG_PORTS="$SENTRY_BASELINE/known_ports"
readonly WATCHDOG_IPTABLES="$SENTRY_BASELINE/iptables_normalized_hash"
readonly WATCHDOG_BINS="$SENTRY_BASELINE/bin_hashes"
NC='\033[0m'

WATCHDOG_INTERVAL=5
WATCH_IPTABLES=yes
WATCH_BINS=yes
WATCH_PORTS=yes
WATCH_PROCESSES=yes

# Raksha upgrades retain the existing administrator settings.
if [[ -f /opt/sentry/sentry.conf ]]; then
    source /opt/sentry/sentry.conf
fi
source /usr/lib/raksha/sentry/notify.sh

CRITICAL_BINS=(
    "/usr/sbin/sshd"
    "/usr/bin/sudo"
    "/sbin/iptables"
    "/usr/bin/passwd"
    "/usr/bin/su"
    "/bin/bash"
    "/usr/bin/ssh"
)


firewall_hash() {
    (
        set -o pipefail
        iptables-save 2>/dev/null |
            sed -E '/^# (Generated|Completed) /d; s/^(:[^[:space:]]+[[:space:]]+[^[:space:]]+)[[:space:]]+\[[0-9]+:[0-9]+\]$/\1 [0:0]/' |
            md5sum
    )
}

capture_binary_hashes() {
    local binary
    for binary in "${CRITICAL_BINS[@]}"; do
        if [[ -f "$binary" ]]; then
            md5sum -- "$binary" || return
        fi
    done
}

store_snapshot() {
    local destination=$1 temporary
    shift
    temporary=$(mktemp "$SENTRY_BASELINE/.snapshot.XXXXXXXX") || return
    if "$@" > "$temporary" && mv -f -- "$temporary" "$destination"; then
        return 0
    fi
    rm -f -- "$temporary"
    return 1
}

initialize_baseline() {
    if [[ "$WATCH_IPTABLES" == yes && ! -s "$WATCHDOG_IPTABLES" ]]; then
        store_snapshot "$WATCHDOG_IPTABLES" firewall_hash
    fi
    if [[ "$WATCH_BINS" == yes && ! -s "$WATCHDOG_BINS" ]]; then
        store_snapshot "$WATCHDOG_BINS" capture_binary_hashes
    fi
    if [[ "$WATCH_PORTS" == yes && ! -s "$WATCHDOG_PORTS" ]]; then
        store_snapshot "$WATCHDOG_PORTS" ss -tlnp
    fi
}

check_suspicious_processes() {
    local proc exe
    for proc in /proc/[0-9]*/exe; do
        exe=$(readlink "$proc" 2>/dev/null) || continue
        case "$exe" in
            /tmp/*|/var/tmp/*|/dev/shm/*|/run/shm/*)
                scream_alert "SUSPICIOUS EXECUTABLE" "$proc: $exe"
                ;;
        esac
    done
}

check_new_ports() {
    local current_ports baseline_ports suspicious
    current_ports=$(ss -tlnp) || return
    baseline_ports=$(cat "$WATCHDOG_PORTS")
    if [[ "$current_ports" == "$baseline_ports" ]]; then
        return 0
    fi

    suspicious=$(comm -13 <(printf '%s\n' "$baseline_ports" | sort) \
        <(printf '%s\n' "$current_ports" | sort) | \
        grep -vE '^(State[[:space:]]|.*users:.*"(sshd|cron|systemd[^"]*|NetworkManager|dbus[^"]*)")' || true)
    if [[ -n "$suspicious" ]]; then
        scream_alert "NEW LISTENING PORT" "Unexpected port opened:\\n${suspicious}"
    fi
    store_snapshot "$WATCHDOG_PORTS" printf '%s\n' "$current_ports"
}

check_iptables() {
    local current baseline
    current=$(firewall_hash | awk '{print $1}') || return 0
    baseline=$(awk '{print $1}' "$WATCHDOG_IPTABLES") || return 0

    if [[ "$current" != "$baseline" ]]; then
        if [[ "${LAST_FW_ALERT:-}" != "$current" ]]; then
            scream_alert "FIREWALL CHANGED" "Review required. No rules replaced."
            LAST_FW_ALERT="$current"
        fi
    fi
}

check_binary_integrity() {
    local result
    result=$(md5sum --check --quiet "$WATCHDOG_BINS" 2>&1) && return 0

    if [[ "${LAST_BIN_ALERT:-}" != "$result" ]]; then
        scream_alert "BINARY INTEGRITY WARNING" "$result"
        LAST_BIN_ALERT="$result"
    fi
    return 0
}

watchdog_loop() {
    printf '%s\n' '[SENTRY] SENTRY WATCHDOG ACTIVE' | tee -a "$SENTRY_LOG"
    notify_info "Raksha security monitoring active"

    while true; do
        if [[ "${WATCH_IPTABLES:-no}" == "yes" ]]; then
            check_iptables
        fi
        if [[ "${WATCH_BINS:-no}" == "yes" ]]; then
            check_binary_integrity
        fi
        if [[ "${WATCH_PORTS:-no}" == "yes" ]]; then
            check_new_ports || printf '%s\n' '[SENTRY] Unable to update listener snapshot' >&2
        fi
        if [[ "${WATCH_PROCESSES:-no}" == "yes" ]]; then
            check_suspicious_processes
        fi
        sleep "${WATCHDOG_INTERVAL:-5}"
    done
}

initialize_baseline
watchdog_loop
