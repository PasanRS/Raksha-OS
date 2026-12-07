#!/usr/bin/env bash
# ═════════════════════════════════════════════════════════════════════════════
# Raksha OS 5.2 — NetInstaller Stage-2 Provisioner
# Invoked automatically by Debian Installer (d-i preseed/late_command) inside
# /target before the first reboot.
# Logs to /var/log/raksha-netinstall.log
# ═════════════════════════════════════════════════════════════════════════════
set -Eeuo pipefail

# Detach from Debian Installer's cdebconf passthrough so apt-get never deadlocks inside in-target!
unset DEBIAN_HAS_FRONTEND DEBCONF_REDIR DEBCONF_FRONTEND DEBCONF_OLD_FD_BASE || true
export DEBIAN_FRONTEND=noninteractive
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

LOG_FILE="/var/log/raksha-netinstall.log"
mkdir -p "$(dirname "$LOG_FILE")"
# Plain file redirection (no /dev/fd process substitution which fails in d-i chroot)
exec >> "$LOG_FILE" 2>&1

MODE="full"
REPO_REF="main"

while (($#)); do
    case "$1" in
        --mode) MODE=${2:?missing mode}; shift 2 ;;
        --ref) REPO_REF=${2:?missing ref}; shift 2 ;;
        *) shift ;;
    esac
done

echo "═══════════════════════════════════════════════════════════"
echo "  Raksha OS 5.2 NetInstaller Stage 2 ($(date -u +%Y-%m-%dT%H:%M:%SZ))"
echo "  Mode: ${MODE} | Ref: ${REPO_REF}"
echo "═══════════════════════════════════════════════════════════"

# Detect the interactive desktop user created during Debian Installer (UID 1000)
TARGET_USER=$(awk -F: '$3 == 1000 {print $1; exit}' /etc/passwd || true)
if [[ -z "$TARGET_USER" ]]; then
    TARGET_USER=$(awk -F: '$3 >= 1000 && $3 < 65000 {print $1; exit}' /etc/passwd || true)
fi
TARGET_USER="${TARGET_USER:-root}"
echo "[raksha-netboot] Detected target user: ${TARGET_USER}"

# Ensure sudo access for the created user
if [[ "$TARGET_USER" != "root" ]] && getent group sudo >/dev/null 2>&1; then
    usermod -aG sudo "$TARGET_USER" || true
fi

# Enable os-prober in GRUB so existing Windows dual-boot entries are preserved
if [[ -f /etc/default/grub ]]; then
    if grep -q '^#*GRUB_DISABLE_OS_PROBER=' /etc/default/grub; then
        sed -i 's/^#*GRUB_DISABLE_OS_PROBER=.*/GRUB_DISABLE_OS_PROBER=false/' /etc/default/grub
    else
        echo 'GRUB_DISABLE_OS_PROBER=false' >> /etc/default/grub
    fi
fi

# Run the unified Raksha OS online installer from GitHub
INSTALLER_URL="https://raw.githubusercontent.com/PasanRS/Raksha-OS/${REPO_REF}/install.sh"
INSTALLER_TMP="/tmp/raksha-install-stage2.sh"

curl -fsSL --retry 5 --retry-delay 3 "$INSTALLER_URL" -o "$INSTALLER_TMP"
chmod +x "$INSTALLER_TMP"

case "$MODE" in
    full)
        bash "$INSTALLER_TMP" --mode full --user "$TARGET_USER" --ref "$REPO_REF" --yes
        ;;
    minimal|layer)
        bash "$INSTALLER_TMP" --mode layer --user "$TARGET_USER" --ref "$REPO_REF" --yes
        ;;
    *)
        echo "[raksha-netboot] Unknown mode '${MODE}', defaulting to layer"
        bash "$INSTALLER_TMP" --mode layer --user "$TARGET_USER" --ref "$REPO_REF" --yes
        ;;
esac

rm -f "$INSTALLER_TMP"
echo "[raksha-netboot] Stage-2 provisioning completed cleanly."
