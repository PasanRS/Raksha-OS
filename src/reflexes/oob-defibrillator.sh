#!/bin/bash
# Raksha OS out-of-band sentry recovery.
# Ordinary service recovery belongs to ash-defibrillator.service. This layer
# acts only on an explicit fatal sentry flag and never rolls back/reboots unless
# the validated canonical configuration explicitly enables it.

set -u

ENV_FILE=${RAKSHA_DEFIBRILLATOR_ENV:-/etc/raksha/defibrillator.env}
if [[ -r "$ENV_FILE" ]]; then
    # shellcheck disable=SC1090
    source "$ENV_FILE"
fi

ENABLED=${RAKSHA_OOB_ENABLED:-true}
INTERVAL=${RAKSHA_OOB_INTERVAL_SECONDS:-10}
SENTRY_FLAG=${RAKSHA_OOB_SENTINEL:-/var/run/sentry.flag}
LOG_FILE=${RAKSHA_OOB_LOG_PATH:-/var/lib/ash/logs/raksha-defibrillator.log}
DB_PATH=${RAKSHA_OOB_MEMORY_DB:-/var/lib/ash/memory/sessions.db}
MEMORY_PATH=${RAKSHA_OOB_WARM_MEMORY:-/var/lib/ash/memory/MEMORY.md}
DESTRUCTIVE_RECOVERY=${RAKSHA_OOB_DESTRUCTIVE_RECOVERY:-false}
USE_TIMESHIFT=${RAKSHA_OOB_TIMESHIFT:-true}
USE_REBOOT=${RAKSHA_OOB_REBOOT:-true}

mkdir -p -- "$(dirname -- "$LOG_FILE")"
touch -- "$LOG_FILE"

log_message() {
    printf '[%s] %s\n' "$(date --iso-8601=seconds)" "$*" >> "$LOG_FILE"
}

if [[ "$ENABLED" != "true" ]]; then
    log_message "Raksha OOB Defibrillator disabled by canonical configuration"
    exit 0
fi

log_message "Raksha OOB Defibrillator online in sentry-only mode"
last_observed=""

while true; do
    if [[ -r "$SENTRY_FLAG" ]]; then
        sentry_state=$(tr -d '\r\n' < "$SENTRY_FLAG" 2>/dev/null || true)
    else
        sentry_state=""
    fi
    if [[ "$sentry_state" == "FATAL_SENTRY_BREACH" && "$last_observed" != "$sentry_state" ]]; then
        last_observed=$sentry_state
        log_message "FATAL sentry flag observed"

        if [[ "$DESTRUCTIVE_RECOVERY" != "true" ]]; then
            log_message "Timeshift/reboot are available but disabled; preserving sentry flag for explicit Ash/user handling"
        else
            last_intent="UNKNOWN_FATAL_COMMAND"
            if [[ -f "$DB_PATH" ]] && command -v sqlite3 >/dev/null 2>&1; then
                candidate=$(sqlite3 "$DB_PATH" \
                    "SELECT input FROM sessions WHERE input IS NOT NULL ORDER BY id DESC LIMIT 1;" \
                    2>/dev/null || true)
                [[ -n "$candidate" ]] && last_intent=$candidate
            fi
            mkdir -p -- "$(dirname -- "$MEMORY_PATH")"
            printf '\n[FATAL ERROR INJECTION - %s]\nThe last recorded fatal intent was: %s\n' \
                "$(date --iso-8601=seconds)" "$last_intent" >> "$MEMORY_PATH"
            : > "$SENTRY_FLAG"

            if [[ "$USE_TIMESHIFT" == "true" ]]; then
                log_message "Executing explicitly enabled Timeshift recovery"
                timeshift --restore --scripted
            fi
            if [[ "$USE_REBOOT" == "true" ]]; then
                log_message "Executing explicitly enabled reboot"
                systemctl reboot
            fi
        fi
    elif [[ "$sentry_state" != "FATAL_SENTRY_BREACH" ]]; then
        last_observed=""
    fi
    sleep "$INTERVAL"
done
