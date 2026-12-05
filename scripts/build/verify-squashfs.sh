#!/usr/bin/env bash
set -euo pipefail

IMAGE="${1:-/var/tmp/raksha-build/iso/live/filesystem.squashfs}"
fail() { echo "[FAIL] squashfs: $*" >&2; exit 1; }
pass() { echo "[PASS] squashfs: $*"; }

test -f "${IMAGE}" || fail "image missing: ${IMAGE}"
unsquashfs -s "${IMAGE}" >/dev/null || fail "invalid superblock"

LIST=$(mktemp)
trap 'rm -f "${LIST}"' EXIT
unsquashfs -ll "${IMAGE}" >"${LIST}" 2>/dev/null

has_path() { grep -q "squashfs-root/$1\([[:space:]]\|$\)" "${LIST}"; }
cat_path() { unsquashfs -cat "${IMAGE}" "$1" 2>/dev/null; }

for path in \
  usr/bin/node \
  usr/bin/kwin_x11 \
  opt/ash-core/voice/server.py \
  opt/ash-core/voice/static/index.html \
  opt/ash-core/voice/venv/bin/python \
  opt/ash-core/gateways/whatsapp-gateway.js \
  opt/ash-core/gateways/node_modules/whatsapp-web.js/index.js \
	  opt/ash-core/gateways/node_modules/qrcode-terminal/lib/main.js \
	  opt/ash-core/harness/harness.py \
	  home/raksha/ash-interface/server.py \
	  home/raksha/Raksha-OS/src/ash/agent-loop.py \
	  var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex/SOUL.md \
	  var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex/IDENTITY.md \
	  var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex/MEMORY.md \
	  var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex/USER.md \
	  var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex/TOOLS.md \
  usr/local/sbin/raksha-start-installer \
  usr/local/sbin/raksha-session \
  usr/bin/calamares \
  usr/sbin/grub-install \
  usr/sbin/grub-mkconfig \
  usr/sbin/grub-probe \
  usr/bin/efibootmgr \
  usr/lib/grub/x86_64-efi/modinfo.sh \
  usr/lib/grub/x86_64-efi/normal.mod \
  usr/lib/grub/x86_64-efi/linux.mod \
  etc/calamares/modules/bootloader.conf \
  etc/xdg/autostart/raksha-installer.desktop \
  etc/xdg/autostart/raksha-live-desktop.desktop \
  usr/share/applications/raksha-installer.desktop \
  usr/share/xsessions/raksha.desktop \
  usr/share/wallpapers/RakshaOS/contents/images/1920x1080.jpg; do
  has_path "${path}" || fail "missing ${path}"
done
pass "packaged executables and offline dependencies"

cat_path etc/raksha-iso-build | grep -qE '^RAKSHA_ISO_BUILD=[0-9]+([.][0-9]+)*$' || fail "invalid ISO build identity"
pass "ISO build identity"

cat_path usr/lib/os-release | grep -q '^PRETTY_NAME="Raksha OS 1.0.0"$' || fail "Raksha OS identity"
cat_path etc/xdg/kdeglobals | grep -q '^LookAndFeelPackage=org.raksha.desktop$' || fail "Raksha Plasma theme selection"
cat_path etc/xdg/kcm-about-distrorc | grep -q '/etc/calamares/branding/raksha/logo.png' || fail "About System logo"
cat_path etc/calamares/settings.conf | grep -q '^branding: raksha$' || fail "Calamares Raksha branding selection"
cat_path etc/calamares/branding/raksha/branding.desc | grep -q 'productName:.*"Raksha OS"' || fail "Calamares product name"
cat_path etc/calamares/branding/raksha/branding.desc | grep -q 'bootloaderEntryName:.*"Raksha OS"' || fail "Calamares bootloader label"
cat_path usr/share/plasma/look-and-feel/org.raksha.desktop/contents/defaults | grep -q '^Theme=org.raksha.desktop$' || fail "Raksha Plasma splash"
if has_path usr/share/plasma/look-and-feel/org.debian.desktop; then
  fail "Debian Global Theme still exposed"
fi
if has_path usr/share/wallpapers/DebianTheme; then
  fail "Debian wallpaper still exposed"
fi
for path in \
  usr/share/wallpapers/Next \
  usr/share/desktop-base \
  usr/share/icons/desktop-base \
  usr/share/icons/vendor \
  var/lib/swcatalog \
  usr/share/sddm/themes/breeze \
  usr/share/sddm/themes/debian-breeze \
  etc/calamares/branding/debian \
  etc/calamares/settings.conf.dpkg-dist \
  usr/share/applications/calamares-install-debian.desktop \
  usr/local/share/applications/calamares-install-debian.desktop; do
  has_path "${path}" && fail "base distribution branding still packaged: ${path}"
done
for theme in ceratopsian emerald futureprototype homeworld joy lines moonlight \
             softwaves spacefun; do
  has_path "usr/share/plymouth/themes/${theme}" && \
    fail "Debian Plymouth theme still packaged: ${theme}"
done
if grep -Ei \
    'squashfs-root/(usr/share/icons|usr/share/pixmaps|var/lib/swcatalog/icons)/.*debian' \
    "${LIST}" >/dev/null; then
  fail "Debian-branded visual icon still packaged"
fi
if grep -E 'squashfs-root/usr/share/wallpapers/[^/]+/?([[:space:]]|$)' \
    "${LIST}" | grep -v '/RakshaOS/\?'; then
  fail "non-Raksha wallpaper collection still exposed"
fi
if grep -E 'squashfs-root/usr/share/plasma/look-and-feel/[^/]+/?([[:space:]]|$)' \
    "${LIST}" | grep -v '/org.raksha.desktop/\?'; then
  fail "non-Raksha global theme still exposed"
fi
if grep -E 'squashfs-root/usr/share/sddm/themes/[^/]+/?([[:space:]]|$)' \
    "${LIST}" | grep -v '/raksha/\?'; then
  fail "non-Raksha login theme still exposed"
fi
if cat_path etc/calamares/branding/raksha/show.qml | \
    grep -IqiE 'Debian|GNU/Linux'; then
  fail "base-distribution text remains in Raksha Calamares slideshow"
fi
pass "managed Plasma X11 session and Raksha identity"

cat_path usr/share/plymouth/themes/raksha/raksha.plymouth | grep -q '^ModuleName=script$' || fail "unsupported Raksha Plymouth module"
has_path usr/lib/x86_64-linux-gnu/plymouth/script.so || fail "Plymouth script plugin missing"
has_path usr/share/plymouth/raksha-logo.png || fail "Raksha Plymouth base logo missing"
if cat_path usr/share/initramfs-tools/hooks/plymouth | grep -q 'debian-logo'; then
  fail "Plymouth initramfs hook still references a Debian logo"
fi
has_path usr/share/plymouth/themes/raksha/animation-0027.png || fail "Raksha Plymouth frames incomplete"
pass "supported Raksha Plymouth animation"

cat_path etc/xdg/autostart/calamares-desktop-icon.desktop | grep -q '^Hidden=true$' || fail "Debian installer desktop icon enabled"
cat_path usr/share/applications/raksha-installer.desktop | grep -q 'Install Raksha OS' || fail "Raksha installer label"
cat_path usr/local/sbin/raksha-start-installer | grep -qF "grep -Fq 'raksha.install=1'" || fail "installer boot-mode gate"
pass "Raksha live desktop branding and installer split"

cat_path etc/calamares/modules/bootloader.conf | grep -q '^grubInstall: "/usr/sbin/grub-install"$' || fail "Calamares grub-install path"
cat_path etc/calamares/modules/bootloader.conf | grep -q '^grubMkconfig: "/usr/sbin/grub-mkconfig"$' || fail "Calamares grub-mkconfig path"
cat_path etc/calamares/modules/bootloader.conf | grep -q '^grubProbe: "/usr/sbin/grub-probe"$' || fail "Calamares grub-probe path"
cat_path etc/calamares/modules/bootloader.conf | grep -q '^efiBootMgr: "/usr/bin/efibootmgr"$' || fail "Calamares efibootmgr path"
cat_path etc/calamares/modules/bootloader.conf | grep -q '^efiBootloaderId: "Raksha_OS"$' || fail "Calamares EFI ID"
pass "Calamares target x86_64-efi GRUB runtime"

cat_path etc/systemd/system/raksha-gateway.service | grep -q '^ExecStart=/usr/local/bin/raksha-gateway gateway .*--port 8888' || fail "gateway port"
cat_path etc/systemd/system/raksha-cognitive.service | grep -q '^ExecStart=/usr/local/bin/raksha-cognitive$' || fail "portable cognitive launcher"
cat_path etc/systemd/system/ash-interface.service | grep -q '^ExecStart=/usr/bin/python3 /opt/ash-core/interface/server.py$' || fail "interface runtime"
if grep -q 'squashfs-root/etc/systemd/system/.*/ash-voice.service' "${LIST}"; then
  fail "ash-voice enabled alongside ash-interface"
fi
grep -q 'squashfs-root/etc/systemd/system/.*/ash-interface.service' "${LIST}" || fail "ash-interface not enabled"
if ! cat_path etc/systemd/system/raksha-harness.service | grep -q '8890'; then
  cat_path opt/ash-core/harness/harness.py | grep -q '8890' || fail "Harness port"
fi
cat_path etc/systemd/system/raksha-dashboard.service | grep -q -- '--port 8889' || fail "Dashboard port"
cat_path etc/systemd/system/ash-task-worker.service | grep -q -- 'agent-loop.py --worker' || fail "durable task worker"
cat_path home/raksha/ash-interface/server.py | grep -q 'PORT.*8891' || fail "interface port"
cat_path etc/systemd/system/raksha-firstboot.service | grep -q 'ConditionPathExists=/var/lib/raksha/installed' || fail "firstboot installed condition"
cat_path etc/calamares/modules/shellprocess@raksha-post.conf | grep -q 'touch /var/lib/raksha/installed' || fail "Calamares marker hook"
if has_path var/lib/raksha/installed; then
  fail "live image contains installed-system marker"
fi
for document in SOUL.md IDENTITY.md MEMORY.md USER.md TOOLS.md; do
  has_path "var/lib/ash/identity/${document}" || fail "identity link missing: ${document}"
done
for document in SOUL.md MEMORY.md USER.md DREAMS.md; do
  has_path "var/lib/ash/memory/${document}" || fail "memory link missing: ${document}"
done
if has_path root/.hermes || has_path var/lib/ash/identity/.env || \
   has_path var/lib/ash/identity/whatsapp_auth || \
   has_path var/lib/ash/identity/whatsapp_baileys; then
  fail "host credentials or transport authentication leaked into installer"
fi
pass "installed-only firstboot, canonical Cortex, and service ports"

cat_path etc/sddm.conf.d/autologin.conf | grep -q 'Session=raksha.desktop' || fail "Raksha X11 session"
cat_path usr/local/sbin/raksha-session | grep -q '/usr/bin/kwin_x11 --replace' || fail "installer KWin session"
cat_path usr/local/sbin/raksha-session | grep -q 'exec /usr/bin/startplasma-x11' || fail "live Plasma session"
cat_path usr/share/applications/raksha-installer.desktop | grep -q 'branding/raksha/logo.png' || fail "Raksha installer logo"
pass "dedicated graphical installer and live Plasma sessions"

echo "Squashfs verification complete."
