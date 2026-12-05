#!/usr/bin/env bash
set -euo pipefail

GATEWAY=/opt/ash-core/gateways/whatsapp-gateway.js

if [[ ! -f /var/lib/raksha/installed ]]; then
    echo "WhatsApp onboarding is available after Raksha OS is installed."
    exit 1
fi

for path in /usr/bin/node /usr/bin/chromium "${GATEWAY}" \
            /opt/ash-core/gateways/node_modules/whatsapp-web.js/index.js; do
    [[ -e "${path}" ]] || { echo "Missing packaged dependency: ${path}" >&2; exit 1; }
done

echo "Raksha OS WhatsApp onboarding"
echo "Scan the QR code in WhatsApp > Linked devices."
echo "After the gateway reports ready, press Ctrl+C once."

set +e
PUPPETEER_EXECUTABLE_PATH=/usr/bin/chromium /usr/bin/node "${GATEWAY}"
status=$?
set -e

if [[ -d /var/lib/ash/identity/whatsapp_auth ]]; then
    systemctl enable --now ash-whatsapp.service
    echo "WhatsApp authentication saved; ash-whatsapp.service enabled."
    exit 0
fi

echo "WhatsApp authentication was not created." >&2
exit "${status}"
