#!/usr/bin/env bash
set -euo pipefail

state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/raksha"
marker="$state_dir/onboarding-seen"
mkdir -p "$state_dir"
[[ ! -e "$marker" ]] || exit 0

message='Welcome to Raksha OS.

Ash and the local Gemma 4 engine are installed. Core services are initialized during first boot. WhatsApp pairing is optional and requires scanning a QR code from WhatsApp > Linked devices.

Would you like to pair WhatsApp with Ash now?'

if command -v kdialog >/dev/null 2>&1 && kdialog \
    --title 'Welcome to Raksha OS' \
    --yesno "$message" \
    --yes-label 'Pair WhatsApp' \
    --no-label 'Later'; then
    konsole --new-tab --hold -e bash -lc \
        'sudo /usr/local/bin/raksha-whatsapp-setup; printf "\nPress Enter to close..."; read -r'
else
    command -v kdialog >/dev/null 2>&1 && kdialog \
        --title 'Raksha OS' \
        --passivepopup 'Pair later with: sudo raksha-whatsapp-setup' 12 || true
fi

date --iso-8601=seconds > "$marker"
