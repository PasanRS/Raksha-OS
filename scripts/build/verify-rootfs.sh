#!/usr/bin/env bash
set -euo pipefail

R="${1:-/var/tmp/raksha-build/rootfs}"
fail() { echo "[FAIL] $*" >&2; exit 1; }
pass() { echo "[PASS] $*"; }

test -d "${R}" || fail "rootfs not found: ${R}"

test -f "${R}/etc/raksha-iso-build" || fail "ISO build identity missing"
grep -qE '^RAKSHA_ISO_BUILD=[0-9]+([.][0-9]+)*$' "${R}/etc/raksha-iso-build" || fail "unexpected ISO build identity"

test -x "${R}/usr/bin/kwin_x11" || fail "kwin_x11 missing; Plasma X11 windows will be unmanaged"
test -L "${R}/etc/os-release" || fail "/etc/os-release must link to canonical identity"
test "$(readlink "${R}/etc/os-release")" = ../usr/lib/os-release || fail "broken os-release link"
grep -q '^PRETTY_NAME="Raksha OS 1.0.0"$' "${R}/usr/lib/os-release" || fail "Raksha OS identity"
grep -q '^LookAndFeelPackage=org.raksha.desktop$' "${R}/etc/xdg/kdeglobals" || fail "Raksha Plasma look-and-feel not selected"
grep -q '^LogoPath=/etc/calamares/branding/raksha/logo.png$' "${R}/etc/xdg/kcm-about-distrorc" || fail "About System uses non-Raksha logo"
grep -q 'productName:.*"Raksha OS"' "${R}/etc/calamares/branding/raksha/branding.desc" || fail "Calamares product name"
grep -q 'bootloaderEntryName:.*"Raksha OS"' "${R}/etc/calamares/branding/raksha/branding.desc" || fail "Calamares bootloader label"
grep -q '^branding: raksha$' "${R}/etc/calamares/settings.conf" || fail "Calamares Raksha branding selection"
grep -q '^Theme=org.raksha.desktop$' "${R}/usr/share/plasma/look-and-feel/org.raksha.desktop/contents/defaults" || fail "Raksha Plasma splash not selected"
test -f "${R}/usr/share/plasma/look-and-feel/org.raksha.desktop/contents/splash/Splash.qml" || fail "Raksha Plasma splash missing"
test ! -e "${R}/usr/share/plasma/look-and-feel/org.debian.desktop" || fail "Debian Global Theme still exposed"
test ! -e "${R}/usr/share/wallpapers/DebianTheme" || fail "Debian wallpaper still exposed"
test ! -e "${R}/usr/share/wallpapers/Next" || fail "base KDE wallpaper still exposed"
test ! -e "${R}/usr/share/desktop-base" || fail "Debian desktop-base artwork still packaged"
test ! -e "${R}/usr/share/icons/desktop-base" || fail "desktop-base icon theme still packaged"
test ! -e "${R}/usr/share/icons/vendor" || fail "base vendor icon aliases still packaged"
test ! -e "${R}/var/lib/swcatalog" || fail "base marketplace catalog cache still packaged"
test ! -e "${R}/usr/share/sddm/themes/breeze" || fail "generic SDDM theme still exposed"
test ! -e "${R}/usr/share/sddm/themes/debian-breeze" || fail "Debian SDDM theme still packaged"
test ! -e "${R}/etc/calamares/branding/debian" || fail "Debian Calamares branding still packaged"
test ! -e "${R}/etc/calamares/settings.conf.dpkg-dist" || fail "Debian Calamares fallback settings still packaged"
test ! -e "${R}/usr/share/applications/calamares-install-debian.desktop" || fail "Install Debian launcher still packaged"
test ! -e "${R}/usr/local/share/applications/calamares-install-debian.desktop" || fail "local Install Debian launcher still packaged"
for theme in ceratopsian emerald futureprototype homeworld joy lines moonlight \
             softwaves spacefun; do
  test ! -e "${R}/usr/share/plymouth/themes/${theme}" || \
    fail "Debian Plymouth theme still packaged: ${theme}"
done
if find "${R}/usr/share/icons" "${R}/usr/share/pixmaps" \
    "${R}/var/lib/swcatalog/icons" -xdev \( -type f -o -type l \) \
    -iname '*debian*' \
    -print -quit 2>/dev/null | grep -q .; then
  fail "Debian-branded visual icon still packaged"
fi
test "$(find "${R}/usr/share/wallpapers" -mindepth 1 -maxdepth 1 -type d -printf '%f\n')" = RakshaOS || fail "non-Raksha wallpaper collection still exposed"
test "$(find "${R}/usr/share/plasma/look-and-feel" -mindepth 1 -maxdepth 1 -type d -printf '%f\n')" = org.raksha.desktop || fail "non-Raksha global theme still exposed"
test "$(find "${R}/usr/share/sddm/themes" -mindepth 1 -maxdepth 1 -type d -printf '%f\n')" = raksha || fail "non-Raksha login theme still exposed"

while IFS= read -r desktop_file; do
  if grep -IqiE '^(Name|GenericName|Comment)(\[[^]]+\])?=.*Debian' \
      "${desktop_file}"; then
    fail "base-distribution label in desktop entry: ${desktop_file#${R}/}"
  fi
done < <(find \
  "${R}/usr/share/applications" \
  "${R}/usr/local/share/applications" \
  "${R}/etc/xdg/autostart" \
  -xdev -type f -name '*.desktop' -print 2>/dev/null)
if grep -IqiE 'Debian|GNU/Linux' \
    "${R}/etc/issue" \
    "${R}/etc/issue.net" \
    "${R}/etc/calamares/settings.conf" \
    "${R}/etc/xdg/kcm-about-distrorc"; then
  fail "base-distribution text remains in visible OS or installer identity"
fi
if grep -IrqiE 'Debian|GNU/Linux' \
    "${R}/etc/calamares/branding/raksha"; then
  fail "base-distribution text remains in Raksha Calamares branding"
fi
pass "managed Plasma X11 session and Raksha desktop identity"

grep -q '^ModuleName=script$' "${R}/usr/share/plymouth/themes/raksha/raksha.plymouth" || fail "unsupported Raksha Plymouth module"
test -f "${R}/usr/lib/x86_64-linux-gnu/plymouth/script.so" || fail "Plymouth script plugin missing"
test -f "${R}/usr/share/plymouth/raksha-logo.png" || fail "Raksha Plymouth base logo missing"
if grep -q 'debian-logo' "${R}/usr/share/initramfs-tools/hooks/plymouth"; then
  fail "Plymouth initramfs hook still references a Debian logo"
fi
test -f "${R}/usr/share/plymouth/themes/raksha/animation-0027.png" || fail "Raksha Plymouth frames incomplete"
test "$(find "${R}/usr/share/plymouth/themes/raksha" -maxdepth 1 -type f -name 'animation-*.png' | wc -l)" -eq 27 || fail "Raksha Plymouth frame count"
test "$(find "${R}/usr/share/plymouth/themes/raksha" -mindepth 1 -maxdepth 1 -type f | wc -l)" -eq 29 || fail "unexpected files in Raksha Plymouth theme"
grep -q 'animation-0001.png' "${R}/usr/share/plymouth/themes/raksha/raksha.script" || fail "Plymouth first frame is not scripted"
grep -q 'animation-0027.png' "${R}/usr/share/plymouth/themes/raksha/raksha.script" || fail "Plymouth final frame is not scripted"
pass "supported Raksha Plymouth animation"

VOICE_UNIT="${R}/etc/systemd/system/ash-voice.service"
INTERFACE_UNIT="${R}/etc/systemd/system/ash-interface.service"
WHATSAPP_UNIT="${R}/etc/systemd/system/ash-whatsapp.service"
FIRSTBOOT_UNIT="${R}/etc/systemd/system/raksha-firstboot.service"
GATEWAY_UNIT="${R}/etc/systemd/system/raksha-gateway.service"
COGNITIVE_UNIT="${R}/etc/systemd/system/raksha-cognitive.service"
TASK_WORKER_UNIT="${R}/etc/systemd/system/ash-task-worker.service"
CORTEX="${R}/var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex"

grep -q '^ExecStart=/opt/ash-core/voice/venv/bin/python /opt/ash-core/voice/server.py$' "${VOICE_UNIT}" || fail "ash-voice ExecStart"
grep -q '^ExecStart=/usr/bin/python3 /opt/ash-core/interface/server.py$' "${INTERFACE_UNIT}" || fail "ash-interface ExecStart"
test -f "${R}/opt/ash-core/interface/server.py" || fail "Ash interface server"
test -f "${R}/opt/ash-core/voice/static/index.html" || fail "voice interface UI assets"
if find "${R}/etc/systemd/system" -type l -name ash-voice.service -print -quit | grep -q .; then
  fail "ash-voice and ash-interface would compete for port 8888"
fi
find "${R}/etc/systemd/system" -type l -name ash-interface.service -print -quit | grep -q . || fail "ash-interface not enabled"
pass "Ash interface and voice units use packaged runtimes"

test "$(readlink "${R}/opt/ash-core/voice/venv/bin/python")" = python3 || fail "voice venv python link"
test "$(readlink "${R}/opt/ash-core/voice/venv/bin/python3")" = /usr/bin/python3 || fail "voice venv python3 link"
test -x "${R}/usr/bin/python3" || fail "rootfs Python interpreter"
pass "voice venv interpreter chain"

test -x "${R}/usr/bin/node" || fail "Node.js binary missing"
grep -q '^ExecStart=/usr/bin/node /opt/ash-core/gateways/whatsapp-gateway.js$' "${WHATSAPP_UNIT}" || fail "WhatsApp ExecStart"
test -f "${R}/opt/ash-core/gateways/node_modules/whatsapp-web.js/index.js" || fail "whatsapp-web.js missing"
test -f "${R}/opt/ash-core/gateways/node_modules/qrcode-terminal/lib/main.js" || fail "qrcode-terminal missing"
test -f "${R}/opt/ash-core/gateways/ash-whatsapp-bridge/node_modules/@whiskeysockets/baileys/package.json" || fail "Baileys bridge dependencies missing"
pass "offline WhatsApp runtime"

for document in SOUL.md IDENTITY.md MEMORY.md USER.md TOOLS.md; do
  test -f "${CORTEX}/${document}" || fail "canonical Cortex missing ${document}"
  test "$(readlink "${R}/var/lib/ash/identity/${document}")" = \
    "/var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex/${document}" || \
    fail "identity ${document} is not linked to the canonical Cortex"
done
for document in SOUL.md MEMORY.md USER.md DREAMS.md; do
  test -f "${CORTEX}/${document}" || fail "canonical Cortex missing ${document}"
  test "$(readlink "${R}/var/lib/ash/memory/${document}")" = \
    "/var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex/${document}" || \
    fail "memory ${document} is not linked to the canonical Cortex"
done
test -f "${R}/opt/ash-core/harness/harness.py" || fail "Ash harness runtime"
test -f "${R}/var/lib/ash/harness/model-router.json" || fail "harness model routing"
test -f "${R}/var/lib/ash/harness/permissions.json" || fail "harness permissions"
test ! -e "${R}/root/.hermes" || fail "host Hermes credentials leaked into installer"
test ! -e "${R}/var/lib/ash/identity/.env" || fail "Ash environment credentials leaked into installer"
test ! -e "${R}/var/lib/ash/identity/whatsapp_auth" || fail "WhatsApp credentials leaked into installer"
test ! -e "${R}/var/lib/ash/identity/whatsapp_baileys" || fail "Baileys credentials leaked into installer"
pass "canonical Cortex, harness configuration, and clean transport state"

for cache_dir in \
  "${R}/var/cache/apt/archives" \
  "${R}/var/lib/apt/lists" \
  "${R}/root/.cache" \
  "${R}/root/.npm" \
  "${R}/home/raksha/.cache" \
  "${R}/var/log/journal"; do
  if test -d "${cache_dir}" && find "${cache_dir}" -mindepth 1 -print -quit | grep -q .; then
    fail "staged cache is not empty: ${cache_dir#${R}}"
  fi
done
pass "staged package, build, and journal caches are empty"

grep -q '^ConditionPathExists=/var/lib/raksha/installed$' "${FIRSTBOOT_UNIT}" || fail "firstboot installed marker condition"
grep -q '^ConditionPathExists=!/var/lib/raksha/.first-boot-done$' "${FIRSTBOOT_UNIT}" || fail "firstboot completion condition"
test ! -e "${R}/var/lib/raksha/installed" || fail "installed marker must not exist in live rootfs"
grep -q 'touch /var/lib/raksha/installed' "${R}/etc/calamares/modules/shellprocess@raksha-post.conf" || fail "Calamares installed marker"
grep -q 'touch "${STAMP}"' "${R}/usr/local/bin/raksha-firstboot" || fail "firstboot completion write"
if grep -qE 'chown -R[^\n]*(/opt/ash-core|/opt/raksha-dashboard)' "${R}/usr/local/bin/raksha-firstboot"; then
  fail "firstboot recursively owns immutable runtime"
fi
pass "installed-only one-shot firstboot"

test -x "${R}/usr/local/sbin/raksha-start-installer" || fail "Calamares launcher"
grep -q 'Exec=/usr/local/sbin/raksha-start-installer --auto' "${R}/etc/xdg/autostart/raksha-installer.desktop" || fail "Calamares autostart"
grep -q 'Exec=/usr/local/sbin/raksha-start-installer --launch' "${R}/usr/share/applications/raksha-installer.desktop" || fail "Raksha installer desktop launcher"
grep -q '^Hidden=true$' "${R}/etc/xdg/autostart/calamares-desktop-icon.desktop" || fail "Debian installer icon autostart enabled"
grep -qF "grep -Fq 'raksha.install=1'" "${R}/usr/local/sbin/raksha-start-installer" || fail "installer boot-mode gate"
test -x "${R}/usr/bin/calamares" || fail "Calamares executable"
test -f "${R}/usr/share/wallpapers/RakshaOS/contents/images/1920x1080.jpg" || fail "Raksha Plasma wallpaper"
pass "Raksha Calamares launch path and live desktop branding"

BOOTLOADER_CONF="${R}/etc/calamares/modules/bootloader.conf"
test -x "${R}/usr/sbin/grub-install" || fail "target grub-install missing"
test -x "${R}/usr/sbin/grub-mkconfig" || fail "target grub-mkconfig missing"
test -x "${R}/usr/sbin/grub-probe" || fail "target grub-probe missing"
test -x "${R}/usr/bin/efibootmgr" || fail "target efibootmgr missing"
test -f "${R}/usr/lib/grub/x86_64-efi/modinfo.sh" || fail "x86_64-efi GRUB platform metadata missing"
test -f "${R}/usr/lib/grub/x86_64-efi/normal.mod" || fail "x86_64-efi normal module missing"
test -f "${R}/usr/lib/grub/x86_64-efi/linux.mod" || fail "x86_64-efi linux module missing"
grep -q '^grubInstall: "/usr/sbin/grub-install"$' "${BOOTLOADER_CONF}" || fail "Calamares grub-install target path"
grep -q '^grubMkconfig: "/usr/sbin/grub-mkconfig"$' "${BOOTLOADER_CONF}" || fail "Calamares grub-mkconfig target path"
grep -q '^grubProbe: "/usr/sbin/grub-probe"$' "${BOOTLOADER_CONF}" || fail "Calamares grub-probe target path"
grep -q '^efiBootMgr: "/usr/bin/efibootmgr"$' "${BOOTLOADER_CONF}" || fail "Calamares efibootmgr target path"
grep -q '^efiBootloaderId: "Raksha_OS"$' "${BOOTLOADER_CONF}" || fail "Calamares EFI bootloader ID"
for package in grub-common grub2-common grub-efi-amd64 grub-efi-amd64-bin efibootmgr; do
  dpkg-query --admindir="${R}/var/lib/dpkg" -W -f='${db:Status-Abbrev}\n' "${package}" 2>/dev/null | \
    grep -q '^ii ' || fail "target package not installed: ${package}"
done
pass "Calamares target x86_64-efi GRUB runtime"

grep -q '^ExecStart=/usr/local/bin/raksha-gateway gateway .*--port 8888' "${GATEWAY_UNIT}" || fail "gateway port 8888"
grep -q '^ExecStart=/usr/local/bin/raksha-cognitive$' "${COGNITIVE_UNIT}" || fail "portable cognitive launcher"
grep -q -- '--port 8890' "${R}/etc/systemd/system/raksha-harness.service" || grep -q '8890' "${R}/opt/ash-core/harness/harness.py" || fail "Harness port 8890"
grep -q -- '--port 8889' "${R}/etc/systemd/system/raksha-dashboard.service" || fail "Dashboard port 8889"
grep -q '^ExecStart=/usr/bin/python3 /opt/raksha-os/src/ash/agent-loop.py --worker$' "${TASK_WORKER_UNIT}" || fail "durable task worker"
grep -q 'PORT.*8891' "${R}/opt/ash-core/interface/server.py" || fail "interface port 8891"
pass "service ports 8888/8889/8890/8891 and durable task worker"

grep -q '^Session=raksha.desktop$' "${R}/etc/sddm.conf.d/autologin.conf" || fail "SDDM Raksha session"
test -f "${R}/usr/share/xsessions/plasmax11.desktop" || fail "Plasma X11 session file"
test -x "${R}/usr/local/sbin/raksha-session" || fail "Raksha session dispatcher"
test -f "${R}/usr/share/xsessions/raksha.desktop" || fail "Raksha X11 session file"
test -x "${R}/usr/bin/xhost" || fail "installer X11 access helper"
test -x "${R}/usr/bin/xsetroot" || fail "installer session background helper"
grep -q 'raksha.*NOPASSWD:ALL' "${R}/etc/sudoers.d/raksha" || fail "installer session requires live sudo policy"
grep -qF "grep -Fq 'raksha.install=1'" "${R}/usr/local/sbin/raksha-session" || fail "installer session boot-mode gate"
grep -q 'exec /usr/bin/startplasma-x11' "${R}/usr/local/sbin/raksha-session" || fail "Try mode Plasma session"
grep -q '/usr/bin/kwin_x11 --replace' "${R}/usr/local/sbin/raksha-session" || fail "installer window manager"
grep -q 'sudo -n env' "${R}/usr/local/sbin/raksha-session" || fail "direct Calamares installer session"
grep -q '^Icon=/etc/calamares/branding/raksha/logo.png$' "${R}/usr/share/applications/raksha-installer.desktop" || fail "Raksha installer icon"
test -e "${R}/etc/systemd/system/display-manager.service" || fail "display-manager service link"
if ! find "${R}/lib/modules" -type f \
    \( -name 'nvidia.ko*' -o -name 'nvidia-current.ko*' \) -print -quit | grep -q .; then
  test ! -e "${R}/etc/modules-load.d/nvidia.conf" || fail "stale forced nvidia module load"
  test ! -e "${R}/etc/modprobe.d/nvidia-blacklists-nouveau.conf" || fail "nouveau blacklisted without NVIDIA module"
  test ! -e "${R}/etc/modprobe.d/nvidia.conf" || fail "stale NVIDIA modprobe aliases"
  if find "${R}/etc/systemd/system" -type l -name nvidia-persistenced.service -print -quit | grep -q .; then
    fail "NVIDIA persistence enabled without NVIDIA kernel module"
  fi
fi
pass "dedicated installer / Plasma live sessions and portable graphics policy"

echo "Rootfs verification complete."
