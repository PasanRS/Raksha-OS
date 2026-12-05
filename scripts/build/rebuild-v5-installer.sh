#!/usr/bin/env bash
# Rebuild the installer from the retained, boot-tested v5.2 build tree.
# The boot chain and branding in /var/tmp/raksha-build/iso are preserved;
# only the live root filesystem and current Ash payload are refreshed.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
STAGE_DIR="${RAKSHA_STAGE_DIR:-/var/tmp/raksha-build}"
ROOTFS="${STAGE_DIR}/rootfs"
ISO_TREE="${STAGE_DIR}/iso"
OUTPUT="${RAKSHA_OUTPUT:-/tmp/raksha-os-v5.2-ash-offline-installer.iso}"
EXPECTED_KERNEL="6.12.95+deb13-amd64"

log() { printf '[RAKSHA ISO] %s\n' "$*"; }
die() { printf '[RAKSHA ISO] ERROR: %s\n' "$*" >&2; exit 1; }

[[ "$(id -u)" -eq 0 ]] || die "run as root: sudo bash $0"
[[ -d "$ROOTFS" ]] || die "missing staged root: $ROOTFS"
[[ -f "${ISO_TREE}/boot/vmlinuz" ]] || die "missing proven live kernel"
[[ -f "${ISO_TREE}/boot/initrd" ]] || die "missing proven live initrd"
[[ -f "${ROOTFS}/boot/vmlinuz-${EXPECTED_KERNEL}" ]] || \
  die "working root does not contain ${EXPECTED_KERNEL}"
[[ -f "${ISO_TREE}/boot/grub/grub.cfg" ]] || die "missing branded grub.cfg"
[[ -f "${ISO_TREE}/boot/grub/themes/raksha/theme.txt" ]] || \
  die "missing Raksha GRUB theme"
grep -q 'set theme=/boot/grub/themes/raksha/theme.txt' \
  "${ISO_TREE}/boot/grub/grub.cfg" || die "grub.cfg does not load the Raksha theme"
grep -q 'menuentry "Install Raksha OS"' "${ISO_TREE}/boot/grub/grub.cfg" || \
  die "grub.cfg is not the proven Raksha installer menu"
command -v mksquashfs >/dev/null || die "mksquashfs is required"
command -v grub-mkrescue >/dev/null || die "grub-mkrescue is required"
command -v xorriso >/dev/null || die "xorriso is required"

mkdir -p "${REPO_DIR}/builds" "${ROOTFS}/var/lib/raksha" \
  "${ROOTFS}/var/lib/ash/logs" "${ROOTFS}/var/lib/ash/skills" \
  "${ROOTFS}/opt/ash-core/interface" "${ROOTFS}/home/raksha/.raksha" \
  "${ROOTFS}/opt/raksha/llama.cpp/build/bin" \
  "${ROOTFS}/opt/raksha/llama.cpp/models" \
  "${ROOTFS}/opt/ash-core/voice" \
  "${ROOTFS}/opt/raksha-os/src/ash" \
  "${ROOTFS}/opt/raksha-os/scripts/repair" \
  "${ROOTFS}/etc/systemd/system"

log "Applying Raksha desktop and Calamares overlay"
cp -a "${REPO_DIR}/overlay/." "${ROOTFS}/"
install -m 0755 "${REPO_DIR}/overlay/usr/local/bin/raksha-gateway" \
  "${ROOTFS}/usr/local/bin/raksha-gateway"
install -m 0755 "${REPO_DIR}/overlay/usr/local/bin/raksha-cognitive" \
  "${ROOTFS}/usr/local/bin/raksha-cognitive"
# The retained tree contains the tested Calamares sequence. The docs sample is
# older and selects a different branding ID, so it must not replace this file.
grep -q '^branding: raksha$' "${ROOTFS}/etc/calamares/settings.conf" || \
  die "retained Calamares configuration is not the tested Raksha configuration"

log "Installing the live Ash Cortex and memory"
[[ -d /var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex ]] || \
  die "live Ash Cortex is missing"
mkdir -p "${ROOTFS}/var/lib/raksha/obsidian/instincts/Vault"
cp -a /var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex \
  "${ROOTFS}/var/lib/raksha/obsidian/instincts/Vault/"
if [[ -d /var/lib/ash/skills ]]; then
  cp -a /var/lib/ash/skills/. "${ROOTFS}/var/lib/ash/skills/"
fi
# Calamares creates this only in the installed target. Its presence in the
# live squashfs makes first-boot services believe the USB session is installed.
rm -f "${ROOTFS}/var/lib/raksha/installed" \
  "${ROOTFS}/var/lib/raksha/.first-boot-done"

log "Installing current Ash interface, gateways, harness, and worker"
if [[ -d /opt/ash-core/interface ]]; then
  cp -a /opt/ash-core/interface/. "${ROOTFS}/opt/ash-core/interface/"
fi
if [[ -d /opt/ash-core ]]; then
  mkdir -p "${ROOTFS}/opt/ash-core"
  cp -a /opt/ash-core/. "${ROOTFS}/opt/ash-core/"
fi
if [[ ! -x "${ROOTFS}/opt/raksha/llama.cpp/build/bin/llama-server" ]]; then
  [[ -x /opt/raksha/llama.cpp/build/bin/llama-server ]] || \
    die "live host is missing the current llama-server runtime"
  cp -al /opt/raksha/llama.cpp/build/bin/. \
    "${ROOTFS}/opt/raksha/llama.cpp/build/bin/"
fi
[[ -x "${ROOTFS}/opt/raksha/llama.cpp/build/bin/llama-server" ]] || \
  die "working root is missing llama-server"
for model in \
  gemma-4-E2B_q4_0-it.gguf \
  NVIDIA-Nemotron3-Nano-4B-Q4_K_M.gguf \
  UI-TARS-2B-SFT-Q4_K_M.gguf \
  UI-TARS-2B-SFT-mmproj-fp16.gguf; do
  [[ -s "${ROOTFS}/opt/raksha/llama.cpp/models/${model}" ]] || \
    die "working root is missing model: ${model}"
done
if [[ ! -f "${ROOTFS}/opt/ash-core/interface/server.py" ]]; then
  install -m 0644 "${REPO_DIR}/src/interface/server.py" \
    "${ROOTFS}/opt/ash-core/interface/server.py"
fi
install -m 0644 "${REPO_DIR}/src/ash/agent-loop.py" \
  "${ROOTFS}/opt/raksha-os/src/ash/agent-loop.py"
cp -a "${REPO_DIR}/scripts/repair/." \
  "${ROOTFS}/opt/raksha-os/scripts/repair/"
cp -a "${REPO_DIR}/systemd/." "${ROOTFS}/etc/systemd/system/"
if [[ -f /etc/raksha/gateway.json ]]; then
  install -m 0644 /etc/raksha/gateway.json \
    "${ROOTFS}/etc/raksha/gateway.json"
fi
if [[ -d /root/.hermes ]]; then
  mkdir -p "${ROOTFS}/root/.hermes"
  cp -a /root/.hermes/. "${ROOTFS}/root/.hermes/"
fi

log "Installing the native Raksha Sentry watchdog"
if ! chroot "${ROOTFS}" dpkg-query -W -f='${db:Status-Abbrev}\n' iproute2 iptables 2>/dev/null | \
  awk '$1 == "ii" {count++} END {exit count != 2}'; then
  chroot "${ROOTFS}" apt-get update
  chroot "${ROOTFS}" apt-get install -y --no-install-recommends iproute2 iptables
fi
bash "${REPO_DIR}/scripts/setup/install-raksha-sentry.sh" --root "${ROOTFS}"

log "Enabling the canonical Ash services"
for unit in raksha-cognitive.service raksha-harness.service raksha-gateway.service \
  ash-interface.service ash-whatsapp-bridge.service ash-whatsapp-poller.service \
  ash-task-worker.service ash-core.timer ash-heartbeat.timer ash-memory.timer \
  ash-dreaming.timer ash-defibrillator.service; do
  [[ -f "${ROOTFS}/etc/systemd/system/${unit}" ]] && \
    systemctl --root="${ROOTFS}" enable "${unit}" >/dev/null 2>&1 || true
done
systemctl --root="${ROOTFS}" disable ash-whatsapp.service >/dev/null 2>&1 || true

log "Refreshing ownership and removing stale runtime state"
chown -R raksha:raksha "${ROOTFS}/opt/ash-core/interface" \
  "${ROOTFS}/home/raksha/.raksha" \
  "${ROOTFS}/opt/raksha-os" 2>/dev/null || true
chown -R raksha:raksha "${ROOTFS}/var/lib/raksha/obsidian" \
  "${ROOTFS}/var/lib/ash" 2>/dev/null || true
printf 'RAKSHA_ISO_BUILD=5.2\n' > "${ROOTFS}/etc/raksha-iso-build"

log "Checking the current Ash payload and installer identity"
grep -q '^PRETTY_NAME="Raksha OS 1.0.0"$' \
  "${ROOTFS}/usr/lib/os-release" || die "rootfs identity is not Raksha OS"
grep -q '^LookAndFeelPackage=org.raksha.desktop$' \
  "${ROOTFS}/etc/xdg/kdeglobals" || die "Raksha Plasma look-and-feel is not selected"
[[ -f "${ROOTFS}/usr/share/plymouth/themes/raksha/raksha.plymouth" ]] || \
  die "Raksha Plymouth theme is missing"
[[ -f "${ROOTFS}/etc/calamares/branding/raksha/branding.desc" ]] || \
  die "Raksha Calamares branding is missing"
[[ -f "${ROOTFS}/opt/ash-core/interface/server.py" ]] || \
  die "current Ash interface is missing"
[[ -x "${ROOTFS}/usr/local/bin/raksha-gateway" ]] || \
  die "portable Raksha gateway launcher is missing"
[[ -x "${ROOTFS}/usr/local/bin/raksha-cognitive" ]] || \
  die "portable cognitive launcher is missing"
[[ -f "${ROOTFS}/var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex/SOUL.md" ]] || \
  die "canonical Ash Cortex SOUL.md is missing"
grep -q '^ExecStart=/usr/local/bin/raksha-gateway gateway' \
  "${ROOTFS}/etc/systemd/system/raksha-gateway.service" || \
  die "gateway service is not using the portable launcher"
grep -q '^ExecStart=/usr/local/bin/raksha-cognitive$' \
  "${ROOTFS}/etc/systemd/system/raksha-cognitive.service" || \
  die "cognitive service is not using the portable launcher"
grep -q '^ExecStart=/usr/bin/python3 /opt/ash-core/interface/server.py$' \
  "${ROOTFS}/etc/systemd/system/ash-interface.service" || \
  die "Ash interface service is not using the current server"
[[ ! -e "${ROOTFS}/var/lib/raksha/installed" ]] || \
  die "installed-system marker leaked into live root"

if [[ "${RAKSHA_SKIP_SQUASHFS:-0}" == "1" && -f "${ISO_TREE}/live/filesystem.squashfs" ]]; then
  log "Reusing completed filesystem squashfs"
else
  rm -f "${ISO_TREE}/live/filesystem.squashfs"
  log "Building refreshed filesystem squashfs"
  mksquashfs "${ROOTFS}" "${ISO_TREE}/live/filesystem.squashfs" \
    -comp xz -b 1M -Xdict-size 100% -no-recovery
fi
du -sx --block-size=1 "${ROOTFS}" | cut -f1 > "${ISO_TREE}/live/filesystem.size"

log "Verifying refreshed squashfs and preserved branding"
unsquashfs -s "${ISO_TREE}/live/filesystem.squashfs" >/dev/null || \
  die "invalid squashfs superblock"
unsquashfs -cat "${ISO_TREE}/live/filesystem.squashfs" \
  usr/lib/os-release | grep -q '^PRETTY_NAME="Raksha OS 1.0.0"$' || \
  die "squashfs lost the Raksha OS identity"
unsquashfs -cat "${ISO_TREE}/live/filesystem.squashfs" \
  etc/calamares/settings.conf | grep -q '^branding: raksha$' || \
  die "squashfs lost the Raksha Calamares selection"
unsquashfs -cat "${ISO_TREE}/live/filesystem.squashfs" \
  etc/systemd/system/raksha-gateway.service | \
  grep -q '^ExecStart=/usr/local/bin/raksha-gateway gateway' || \
  die "squashfs lost the current gateway route"
unsquashfs -cat "${ISO_TREE}/live/filesystem.squashfs" \
  var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex/SOUL.md >/dev/null || \
  die "squashfs lost the canonical Ash Cortex"
grep -q 'branding: raksha' "${ROOTFS}/etc/calamares/settings.conf" || \
  die "Calamares is not selecting Raksha branding"
[[ -f "${ROOTFS}/usr/share/plymouth/themes/raksha/raksha.plymouth" ]] || \
  die "Raksha Plymouth theme is missing"
[[ ! -e "${ROOTFS}/var/lib/raksha/installed" ]] || \
  die "installed-system marker leaked into live root"

log "Building installer ISO from the preserved branded tree"
rm -f "$OUTPUT"
XWRAP=$(mktemp /tmp/raksha-xorriso.XXXXXX)
trap 'rm -f "$XWRAP"' EXIT
cat > "$XWRAP" <<'EOF'
#!/usr/bin/env bash
args=()
for arg in "$@"; do
  args+=("$arg")
  [[ "$arg" == mkisofs ]] && args+=(-iso-level 3)
done
exec /usr/bin/xorriso "${args[@]}"
EOF
chmod 0755 "$XWRAP"
grub-mkrescue --xorriso="$XWRAP" -o "$OUTPUT" "$ISO_TREE" >/dev/null
sha256sum "$OUTPUT" | tee "${OUTPUT}.sha256"
file "$OUTPUT" | grep -q 'bootable' || die "finished image is not bootable"
xorriso -indev "$OUTPUT" -ls /boot/grub/themes/raksha/theme.txt \
  >/dev/null 2>&1 || die "finished ISO lost the Raksha GRUB theme"
xorriso -indev "$OUTPUT" -ls /live/filesystem.size \
  >/dev/null 2>&1 || die "finished ISO lacks filesystem.size"
log "Boot chain: ${EXPECTED_KERNEL}, custom Raksha GRUB, live-boot initrd"
log "Installer ready: $OUTPUT"
