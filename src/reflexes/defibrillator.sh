#!/bin/bash
# Ash Defibrillator — ordinary cognition recovery and verification.

set -u

ENV_FILE=${RAKSHA_DEFIBRILLATOR_ENV:-/etc/raksha/defibrillator.env}
if [[ -r "$ENV_FILE" ]]; then
    # Generated only from validated canonical scalar values.
    # shellcheck disable=SC1090
    source "$ENV_FILE"
fi

SERVICE=${ASH_DEFIBRILLATOR_SERVICE:-raksha-cognitive.service}
INTERVAL=${ASH_DEFIBRILLATOR_INTERVAL_SECONDS:-10}
RESTART_DELAY=${ASH_DEFIBRILLATOR_RESTART_DELAY_SECONDS:-5}
VERIFY_DELAY=${ASH_DEFIBRILLATOR_VERIFY_SECONDS:-5}
LOG_FILE=${ASH_DEFIBRILLATOR_LOG_PATH:-/var/lib/ash/logs/defibrillator.log}

mkdir -p -- "$(dirname -- "$LOG_FILE")"
touch -- "$LOG_FILE"

log_message() {
    printf '[%s] %s\n' "$(date --iso-8601=seconds)" "$*" >> "$LOG_FILE"
}

log_message "Ash Defibrillator online; monitoring $SERVICE every ${INTERVAL}s"

while true; do
    if ! systemctl is-active --quiet "$SERVICE"; then
        state=$(systemctl is-active "$SERVICE" 2>/dev/null || true)
        log_message "RECOVERY: $SERVICE state=${state:-unknown}; requesting restart"
        if systemctl restart "$SERVICE"; then
            sleep "$RESTART_DELAY"
            if systemctl is-active --quiet "$SERVICE"; then
                log_message "RECOVERY SUCCESS: $SERVICE is active"
            else
                sleep "$VERIFY_DELAY"
                state=$(systemctl is-active "$SERVICE" 2>/dev/null || true)
                log_message "RECOVERY FAILED: $SERVICE state=${state:-unknown}"
            fi
        else
            log_message "RECOVERY FAILED: systemd rejected restart for $SERVICE"
        fi
    fi
    sleep "$INTERVAL"
done
