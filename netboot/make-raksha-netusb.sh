#!/usr/bin/env bash
# ═════════════════════════════════════════════════════════════════════════════
# Raksha OS 5.2 — Linux/macOS Bootable NetInstaller USB Creator (~98 MB)
#
# Creates a UEFI Secure-Boot-ready FAT32 Raksha OS Graphical NetInstaller USB
# from any mounted FAT32 USB folder (no 6 GB ISO download needed!).
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/netboot/make-raksha-netusb.sh | bash -s -- /mnt/usb
# ═════════════════════════════════════════════════════════════════════════════

main() {
    set -Eeuo pipefail

    local DEBIAN_BASE="https://deb.debian.org/debian/dists/trixie/main/installer-amd64/current/images"
    local FIRMWARE_BASE="https://cdimage.debian.org/cdimage/firmware/trixie/current"
    local REPO_REF="main"
    local NO_FIRMWARE=false
    local TARGET_DIR=""

    while (($#)); do
        case "$1" in
            --ref) REPO_REF=${2:?missing ref}; shift 2 ;;
            --no-firmware) NO_FIRMWARE=true; shift ;;
            -h|--help)
                cat <<'EOF'
Usage:
  make-raksha-netusb.sh <mounted-fat32-usb-dir> [--ref main]

Downloads the official SHA-256-verified Debian 13 UEFI Secure-Boot Graphical
NetInstaller (~98 MB) + Raksha OS GRUB menu directly onto a mounted FAT32 USB
drive so any UEFI laptop can boot straight into the Raksha OS NetInstaller.
EOF
                exit 0
                ;;
            *) TARGET_DIR="$1"; shift ;;
        esac
    done

    [[ -n "$TARGET_DIR" ]] || { echo "Usage: $0 <mounted-fat32-usb-dir>" >&2; exit 2; }
    [[ -d "$TARGET_DIR" ]] || { echo "Directory does not exist: $TARGET_DIR" >&2; exit 1; }
    command -v curl >/dev/null 2>&1 || { echo "curl is required." >&2; exit 1; }
    command -v sha256sum >/dev/null 2>&1 || command -v shasum >/dev/null 2>&1 || { echo "sha256sum or shasum is required." >&2; exit 1; }

    local RAW_BASE="https://raw.githubusercontent.com/PasanRS/Raksha-OS/${REPO_REF}"
    local WORK_DIR
    WORK_DIR=$(mktemp -d -t raksha-netusb.XXXXXXXX)
    trap 'rm -rf -- "${WORK_DIR:-}"' EXIT

    sha256_of() {
        if command -v sha256sum >/dev/null 2>&1; then
            sha256sum "$1" | awk '{print $1}'
        else
            shasum -a 256 "$1" | awk '{print $1}'
        fi
    }

    echo "[raksha-netusb] Fetching official Debian 13 (Trixie) SHA256SUMS..."
    curl -fsSL --retry 4 "${DEBIAN_BASE}/SHA256SUMS" -o "${WORK_DIR}/SHA256SUMS"

    mkdir -p "${TARGET_DIR}/EFI/BOOT" "${TARGET_DIR}/debian-installer/amd64/grub"

    local items=(
        "netboot/gtk/debian-installer/amd64/bootnetx64.efi|EFI/BOOT/BOOTX64.EFI|UEFI Secure Boot Shim (1.0 MB)"
        "netboot/gtk/debian-installer/amd64/grubx64.efi|EFI/BOOT/grubx64.efi|Signed GRUB2 Bootloader (2.3 MB)"
        "netboot/gtk/debian-installer/amd64/grub/font.pf2|debian-installer/amd64/grub/font.pf2|GRUB Unicode Font"
        "netboot/gtk/debian-installer/amd64/linux|debian-installer/amd64/linux|Debian 13 Kernel (12 MB)"
        "netboot/gtk/debian-installer/amd64/initrd.gz|debian-installer/amd64/initrd.gz|Graphical NetInstaller Initrd (83 MB)"
    )

    local entry rel dest desc expected actual tmpf
    for entry in "${items[@]}"; do
        IFS='|' read -r rel dest desc <<< "$entry"
        expected=$(awk -v p="./${rel}" '$2 == p {print $1; exit}' "${WORK_DIR}/SHA256SUMS")
        [[ -n "$expected" ]] || { echo "ERROR: Missing hash for ${rel}" >&2; exit 1; }

        tmpf="${WORK_DIR}/$(basename "$dest")"
        echo "[raksha-netusb] Downloading ${desc}..."
        curl -fL --retry 4 --progress-bar "${DEBIAN_BASE}/${rel}" -o "$tmpf"

        actual=$(sha256_of "$tmpf")
        [[ "$actual" == "$expected" ]] || {
            echo "ERROR: SHA-256 mismatch for ${rel} (expected ${expected}, got ${actual})" >&2
            exit 1
        }
        cp "$tmpf" "${TARGET_DIR}/${dest}"
        rm -f "$tmpf"
        echo "[  ok  ] Verified & installed ${dest}"
    done

    if [[ "$NO_FIRMWARE" == false ]]; then
        echo "[raksha-netusb] Downloading official Wi-Fi/Ethernet hardware firmware bundle (~474 MB)..."
        curl -fsSL --retry 4 "${FIRMWARE_BASE}/SHA256SUMS" -o "${WORK_DIR}/FW_SHA256SUMS"
        expected=$(awk '$2 == "firmware.cpio.gz" {print $1; exit}' "${WORK_DIR}/FW_SHA256SUMS")
        [[ -n "$expected" ]] || { echo "ERROR: Missing hash for firmware.cpio.gz" >&2; exit 1; }
        tmpf="${WORK_DIR}/firmware.cpio.gz"
        curl -fL --retry 4 --progress-bar "${FIRMWARE_BASE}/firmware.cpio.gz" -o "$tmpf"
        actual=$(sha256_of "$tmpf")
        [[ "$actual" == "$expected" ]] || {
            echo "ERROR: SHA-256 mismatch for firmware.cpio.gz (expected ${expected}, got ${actual})" >&2
            exit 1
        }
        cp "$tmpf" "${TARGET_DIR}/debian-installer/amd64/firmware.cpio.gz"
        rm -f "$tmpf"
        echo "[  ok  ] Verified & installed debian-installer/amd64/firmware.cpio.gz"
    fi

    echo "[raksha-netusb] Installing Raksha OS Graphical Installer branding overlay (~48 KB)..."
    curl -fsSL --retry 4 "${RAW_BASE}/netboot/raksha-branding.cpio.gz" \
        -o "${TARGET_DIR}/debian-installer/amd64/raksha-branding.cpio.gz" || true

    echo "[raksha-netusb] Installing Raksha OS GRUB NetInstaller menu & splash..."
    curl -fsSL --retry 4 "${RAW_BASE}/netboot/grub.cfg" -o "${TARGET_DIR}/debian-installer/amd64/grub/grub.cfg"
    curl -fsSL --retry 3 "${RAW_BASE}/overlay/boot/grub/themes/raksha/background-16x9.png" \
        -o "${TARGET_DIR}/debian-installer/amd64/grub/background.png" || true

    sync
    echo ""
    echo "══════════════════════════════════════════════════════════════════"
    echo "  Raksha OS 5.2 Bootable NetInstaller USB ready at: ${TARGET_DIR}"
    echo "  Reboot -> UEFI Boot Menu -> Boot USB (Secure Boot supported!)"
    echo "══════════════════════════════════════════════════════════════════"
}

main "$@"
