<div align="center">

![RAKSHA OS — A Linux system with a native cognitive layer](assets/raksha-hero.svg)

<h1>🜂 AWARENESS, NOT PERMISSION.</h1>

<a href="https://github.com/PasanRS/Raksha-OS">
  <img src="https://readme-typing-svg.demolab.com?font=Fira+Code&weight=600&size=20&duration=3200&pause=1100&color=00F5FF&center=true&vCenter=true&width=780&lines=A+Linux+system+with+a+native+cognitive+layer;AWARENESS%2C+NOT+PERMISSION.;Boot+the+system.+Keep+your+context.+Build+with+intent.;Built+to+be+understood.+Built+to+be+owned." alt="Raksha OS Typing Banner" />
</a>

<p>
  <a href="https://pasanrs.github.io/Raksha-OS/"><img src="https://img.shields.io/badge/Website-Raksha_OS_Portal-00F5FF?style=for-the-badge&logo=googlechrome&logoColor=030712" alt="Raksha OS Website"/></a>
  <a href="#installation"><img src="https://img.shields.io/badge/Release-v5.2.0_Awakening-00F5FF?style=for-the-badge&logo=linux&logoColor=030712" alt="Version v5.2.0"/></a>
  <a href="#explore-raksha"><img src="https://img.shields.io/badge/Base-Debian_13-162D50?style=for-the-badge&logo=debian&logoColor=white" alt="Debian 13"/></a>
  <a href="#the-raksha-experience"><img src="https://img.shields.io/badge/Desktop-KDE_Plasma-1D99F3?style=for-the-badge&logo=kde&logoColor=white" alt="KDE Plasma"/></a>
  <a href="#installation"><img src="https://img.shields.io/badge/Live_Installer-Calamares-2E7D70?style=for-the-badge" alt="Calamares Live Installer"/></a>
  <a href="#architecture"><img src="https://img.shields.io/badge/AI-llama.cpp_%E2%80%A2_Gemma_4-6A45A8?style=for-the-badge" alt="AI llama.cpp"/></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-Apache--2.0-F59E0B?style=for-the-badge" alt="Apache-2.0 License"/></a>
  <a href="https://doi.org/10.5281/zenodo.24876641"><img src="https://img.shields.io/badge/DOI-10.5281%2Fzenodo.24876641-F59E0B?style=for-the-badge&logo=zenodo&logoColor=030712" alt="Zenodo DOI 10.5281/zenodo.24876641"/></a>
  <a href="https://orcid.org/0009-0005-0722-9814"><img src="https://img.shields.io/badge/ORCID-0009--0005--0722--9814-A6CE39?style=for-the-badge&logo=orcid&logoColor=white" alt="Author ORCID"/></a>
</p>

<p>
  <a href="#explore-raksha">Explore</a> ·
  <a href="#the-raksha-experience">Experience</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="#installation">Install</a> ·
  <a href="#project-status">Status</a> ·
  <a href="#raksha-ecosystem">Ecosystem</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="docs/DEBIAN_CONVERSION.md">Conversion guide</a>
</p>

<img src="overlay/usr/share/backgrounds/raksha/Raksha-Banner.jpeg" alt="Raksha OS original wallpaper and visual identity" width="1024">

<sub><b>Raksha OS v5.2.0 (Awakening Edition)</b> · Sovereign Desktop Linux with Native Ash Cognitive Runtime · Bootable Live + Calamares Installer &amp; Debian 13 Conversion</sub>

</div>

---

<div align="center">

![Raksha OS Cognitive Runtime Terminal](assets/raksha-terminal.svg)

</div>

---

<a id="explore-raksha"></a>
## 🜂 The operating system

**Raksha OS** is a Debian-based Linux project that combines a custom KDE desktop, a bootable live environment, and a system-level AI runtime named **Ash**. It is designed around local execution, filesystem-based state, service supervision, and an extensible cognitive architecture.

Ash is not simply a chat window added to a desktop. The project's intended design connects a language-model backend to dedicated Linux services for reasoning, memory, system monitoring, user interaction, and an executive Harness. These components are real software modules; their completeness and operational readiness vary by release and hardware.

The system is built around three layers:

| Layer | What it provides |
| :-- | :-- |
| **The body** | Debian 13 foundations, Linux kernel, `systemd`, KDE Plasma, SDDM, GRUB, Plymouth, Calamares installer, and native [Sentry](https://github.com/PasanRS/Sentry-V2) watchdog |
| **The nervous system** | Ash services, timers, Harness, gateways, health checks, Trinity multi-agent room, local dashboard, and task execution |
| **The cognitive layer** | Local `llama.cpp` inference (`gemma-4-E2B_q4_0-it.gguf`), structured SQLite FTS5 session memory, consolidation, and optional external model routes |

> [!IMPORTANT]
> ### 🜂 AWARENESS, NOT PERMISSION.
>
> **Principle:** The user controls the machine. The AI runtime is designed to run locally, with integration and external access controlled by the installation's owner.

---

<a id="the-raksha-experience"></a>
## 🎨 The Raksha experience

<table>
<tr>
<td align="center" width="50%">
<img src="overlay/boot/grub/themes/raksha/background-16x9.png" alt="Raksha GRUB theme artwork" width="100%"><br>
<b>GRUB boot identity</b><br><sub>Custom boot menu and backgrounds</sub>
</td>
<td align="center" width="50%">
<img src="overlay/usr/share/backgrounds/raksha/Raksha-Installer.svg" alt="Raksha Calamares installer artwork" width="100%"><br>
<b>Graphical installer</b><br><sub>Calamares branding and welcome experience</sub>
</td>
</tr>
<tr>
<td align="center">
<img src="overlay/usr/share/backgrounds/raksha/Raksha Vedic.jpg" alt="Raksha SDDM background artwork" width="100%"><br>
<b>Sign-in identity</b><br><sub>SDDM and KDE desktop integration</sub>
</td>
<td align="center">
<img src="overlay/usr/share/backgrounds/raksha/1920x1080.svg" alt="Raksha desktop wallpaper artwork" width="100%"><br>
<b>Desktop artwork</b><br><sub>Raksha wallpapers and themes</sub>
</td>
</tr>
</table>

<sub>The images above are repository branding assets alongside the live desktop stack. Boot captures and release media accompany the v5.2.0 release.</sub>

### ⚡ From power-on to desktop

**Custom GRUB → animated Plymouth → SDDM → KDE Plasma → Raksha services**

The tracked branding includes a GRUB theme, **27 Plymouth animation frames**, a custom SDDM login theme, wallpapers, KDE look-and-feel resources, Calamares artwork, and OS identity files. The **Raksha OS 5.2** bootable live image packages EFI/GRUB boot assets, kernel/initrd, a scrubbed SquashFS filesystem with **Gemma 4 E2B** pre-bundled, and the interactive Calamares graphical installer.

---

<a id="architecture"></a>
## 🧠 Architecture

```mermaid
flowchart TD
    subgraph BODY["The Body — Sovereign Linux Foundation"]
        A["Linux hardware and kernel"] --> B["Debian 13 + systemd"]
        B --> C["KDE Plasma / SDDM / 27-Frame Plymouth / GRUB"]
        B --> S["Native Sentry Watchdog (sentry-watchdog.service)"]
    end

    subgraph NERVOUS["The Nervous System — raksha-ash.target"]
        D["Raksha systemd target"]
        E["Local llama.cpp inference (127.0.0.1:8080)"]
        F["Ash interface, Dashboard & Trinity Room"]
        G["Executive Harness (127.0.0.1:8890)"]
        H["Heartbeat, Dreaming & Memory Timers"]
    end

    subgraph COGNITIVE["The Cognitive Layer — Local State"]
        I["Ash reasoning loop 🜂"]
        J["Persistent local state (/var/lib/ash)"]
        K["SQLite FTS5 sessions / knowledge / optional Cortex"]
    end

    B --> D
    D --> E & F & G & H
    E & F & G --> I
    H --> J
    I <--> J
    J --> K
```

<details open>
<summary><b>⚙️ Core components &amp; runtime layout (click to expand / collapse)</b></summary>

<br/>

| Component | Purpose | Typical location |
| :-- | :-- | :-- |
| **Ash core** | Local agent loop and tools ([`src/ash/`](src/ash/)) | `/usr/local/lib/ash` |
| **Harness** | Executive and tool orchestration layer ([`src/harness/`](src/harness/)) | `/opt/ash-core/harness` |
| **Reflexes** | Heartbeat, dreaming, recovery tools ([`src/reflexes/`](src/reflexes/)) | `/opt/ash-core/reflexes` |
| **Gateways** | Opt-in messaging and model routing — disabled by default ([`src/gateways/`](src/gateways/)) | `/opt/ash-core/gateways` |
| **Trinity & Chats** | CLI chat and loopback multi-agent room ([`src/chats/`](src/chats/)) | `/opt/ash-core/interface` |
| **Dashboard** | Local runtime overview ([`src/dashboard/`](src/dashboard/)) | `/opt/raksha-dashboard` |
| **Sentry Watchdog** | Host & firewall integrity monitor adapted from [Sentry V2](https://github.com/PasanRS/Sentry-V2) ([`src/sentry/`](src/sentry/)) | `/usr/lib/raksha/sentry` |
| **Runtime state** | Fresh local identity, memory, logs and tasks | `/var/lib/ash` |
| **Cognitive runtime** | `llama.cpp` and local GGUF model assets ([`models/MODEL_LIST.txt`](models/MODEL_LIST.txt)) | `/opt/raksha/llama.cpp` |
| **Desktop identity** | Themes, artwork, Calamares, and About metadata ([`overlay/`](overlay/)) | `/usr/share`, `/etc`, `/boot` |

See [the current system tree](docs/CURRENT_SYSTEM_TREE.md) for a reference layout and [the full blueprint](docs/SYSTEM_BLUEPRINT.md) for design history. These documents describe system architecture snapshots, not guarantees about every destination machine.

</details>

<details>
<summary><b>🎛️ Service control (<code>raksha-ash.target</code> &amp; <code>sentry-watchdog.service</code>)</b></summary>

<br/>

Raksha's service group is managed by `raksha-ash.target` on configured systems.

```bash
sudo systemctl status raksha-ash.target
sudo systemctl stop raksha-ash.target
sudo systemctl start raksha-ash.target

# Native Sentry security watchdog
sudo systemctl status sentry-watchdog.service
```

Service availability depends on the selected installation path. Some optional components run outside that target. Do not enable unattended recovery, audio input, or remote gateways until their configuration has been checked in `/var/lib/ash/identity/.env`.

</details>

---

<a id="installation"></a>
## 🚀 Installation

Raksha offers **five installation paths** — including a **Kali-style Graphical NetInstaller** (with full Wi-Fi/Ethernet firmware pre-bundled) you can launch straight from **Windows** (USB or Zero-USB, no Rufus required!), a single-command Linux `curl` installer, and the full offline Live + Calamares ISO.

<details open>
<summary><b>Option A — Bootable NetInstaller from Windows or Linux (Kali-style, Wi-Fi Firmware Bundled, USB or Zero-USB, Secure Boot ready)</b></summary>

<br/>

Launch the interactive **Raksha OS 5.2 Graphical NetInstaller** (~570 MB with full Intel/Realtek/MediaTek/Qualcomm/Broadcom Wi-Fi &amp; Ethernet firmware pre-bundled, or ~98 MB with `-NoFirmware` for Ethernet/VMs — **Microsoft UEFI Secure-Boot signed**, no 6 GB ISO or Rufus required!). Choose Wi-Fi/Ethernet, username, and disk layout (dual-boot beside Windows or full disk), and it automatically provisions **Raksha OS 5.2** (KDE, GRUB, 27-frame Plymouth, Ash, Sentry, and `rakshafetch` on Bash/Zsh) online via [`netboot/preseed.cfg`](netboot/preseed.cfg).

**1. Windows — Zero-USB Direct One-Time UEFI Boot (Run in Administrator PowerShell — NO USB stick needed!):**
```powershell
irm https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/netboot/install-from-windows-nousb.ps1 | iex
```
*(Sets a one-time UEFI `BootNext` entry — Windows Boot Manager stays untouched as default. Undo anytime with `$env:RAKSHA_CLEANUP='1'; irm https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/netboot/install-from-windows-nousb.ps1 | iex`.)*

**2. Windows — Bootable NetInstaller USB (plug in any FAT32 USB >= 1 GB, zero Rufus required):**
```powershell
irm https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/netboot/make-raksha-netusb.ps1 | iex
```
Or using Windows built-in `curl.exe`:
```cmd
curl.exe -fsSL https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/netboot/make-raksha-netusb.ps1 -o make-raksha-netusb.ps1 && powershell -ExecutionPolicy Bypass -File make-raksha-netusb.ps1
```

**3. Linux / macOS — Bootable NetInstaller USB (to any mounted FAT32 USB path, e.g. `/mnt/usb`):**
```bash
curl -fsSL https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/netboot/make-raksha-netusb.sh | bash -s -- /mnt/usb
```

> **Safety:** Both Windows builders SHA-256 verify every Debian 13 boot file against official `deb.debian.org` checksums, work with UEFI Secure Boot enabled, and keep `os-prober` enabled so dual-booting beside Windows is preserved.

</details>

<details open>
<summary><b>Option B — Seamless Linux Online Installer (<code>curl</code>, any Linux host)</b></summary>

<br/>

[`install.sh`](install.sh) automatically detects your Linux distribution and installs the right stack seamlessly — **including the Raksha braille sigil &amp; `fastfetch` identity (`rakshafetch`) on Bash &amp; Zsh**:

- **Native Debian 13 (Trixie):** full Raksha OS conversion (KDE Plasma branding, GRUB, 27-frame Plymouth, SDDM, canonical config, Ash cognitive stack, Sentry watchdog, and `rakshafetch` on Bash/Zsh).
- **Ubuntu, Debian 12, Arch, Fedora, Kali, openSUSE, Alpine:** installs the universal Raksha Cognitive &amp; Identity Layer (`rakshafetch` + braille sigil on Bash/Zsh, wallpapers, canonical config, Ash CLI + Harness + Dashboard, and Sentry watchdog) without touching your host bootloader or desktop packages.

```bash
# Seamless auto-detect install (Debian 13 full conversion OR universal Linux layer):
curl -fsSL https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/install.sh | sudo bash

# Preview what will be installed first (non-mutating dry run):
curl -fsSL https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/install.sh | bash -s -- --dry-run

# Install ONLY the Raksha braille sigil + fastfetch identity on Bash & Zsh:
curl -fsSL https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/install.sh | bash -s -- --identity-only

# Download, verify SHA-256, and reassemble the v5.2.0 Live + Calamares ISO automatically:
curl -fsSL https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/install.sh | bash -s -- --download-iso
```

> **Terminal Identity (`rakshafetch`):** Hosted directly in [`overlay/usr/share/raksha/raksha_sigil.txt`](overlay/usr/share/raksha/raksha_sigil.txt) and [`fastfetch/config.jsonc`](fastfetch/config.jsonc), installed to `/usr/local/bin/rakshafetch` with an interactive-only Bash/Zsh startup hook (`RAKSHA_NO_FETCH=1` disables auto-display if desired).

</details>

<details>
<summary><b>Option C — Bootable Raksha OS v5.2.0 Live USB + Calamares (Offline Bare Metal + Gemma 4)</b></summary>

<br/>

**Recommended for evaluating the native desktop and a full bare-metal installation with local Gemma 4 E2B pre-bundled.**

1. Download the scrubbed **Raksha OS v5.2.0** Live + Installer ISO (**5.64 GiB / 6.06 GB**, hybrid UEFI + BIOS, `gemma-4-E2B_q4_0-it.gguf` pre-bundled) from [GitHub Releases](https://github.com/PasanRS/Raksha-OS/releases) and reassemble the 9 verified split parts:
   ```bash
   cat raksha-os-5.2.0-amd64.iso.part-* > raksha-os-5.2.0-amd64.iso
   sha256sum -c SHA256SUMS
   ```
   - **Verified ISO SHA-256:** `80598b0e90a88a0db0dc9760a01e1c9811ec5383b94acac5fb3a234f3d773065` (full manifest in [`releases/v5.2.0/SHA256SUMS`](releases/v5.2.0/SHA256SUMS))
2. Write the verified ISO to a spare USB drive (e.g., Ventoy, Rufus DD mode, BalenaEtcher, or `dd if=raksha-os-5.2.0-amd64.iso of=/dev/sdX bs=4M status=progress oflag=sync`).
3. Boot the target machine from the USB (UEFI or BIOS). Explore the live desktop first.
4. Launch **Install Raksha OS** (Calamares), check the disk/partition selections carefully, create your own user account, and complete the guided installation.
5. On the installed system, copy [`config/ash/.env.example`](config/ash/.env.example) to `/var/lib/ash/identity/.env` and validate local drivers, startup, model availability, Harness, systemd services, and fresh memory initialization before enabling optional integrations.

> **Disk warning:** An OS installer can overwrite partitions. Back up files and confirm the target disk before allowing Calamares to apply partition changes.

</details>

<details>
<summary><b>Option D — Manual Debian 13 conversion script (inspect-first)</b></summary>

<br/>

A standalone, dry-run-first **Debian 13 (Trixie)** conversion script is included at [`scripts/setup/convert-debian-to-raksha.sh`](scripts/setup/convert-debian-to-raksha.sh).

```bash
# Download and inspect the conversion script before running:
curl --fail --location --show-error \
  https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/scripts/setup/convert-debian-to-raksha.sh \
  --output convert-debian-to-raksha.sh

less convert-debian-to-raksha.sh
bash convert-debian-to-raksha.sh

# Apply after reviewing the preflight:
sudo bash convert-debian-to-raksha.sh --apply
```

The conversion script includes backup, package-diversion, OS branding, `rakshafetch` braille sigil integration, Ash runtime installation, Sentry watchdog installation, and schema-validation provisions. Consult [the complete Debian conversion guide](docs/DEBIAN_CONVERSION.md) before performing a live conversion.

</details>

<details>
<summary><b>Option E — Build from source (development)</b></summary>

<br/>

The repository contains ISO and installer build tooling under [`scripts/build/`](scripts/build/). These scripts are development tools requiring Debian-compatible packages, root access, and prepared build assets.

```bash
git clone https://github.com/PasanRS/Raksha-OS.git
cd Raksha-OS
```

Read [the ISO package manifest](docs/ISO_PACKAGE_MANIFEST.md) and [the system blueprint](docs/SYSTEM_BLUEPRINT.md) before working on the build chain.

</details>

---

<a id="project-status"></a>
## 📊 Project status

<details open>
<summary><b>Capability &amp; release verification matrix (v5.2.0)</b></summary>

<br/>

| Capability | Current status |
| :-- | :-- |
| Live + Installer ISO (`v5.2.0`) | Scrubbed hybrid UEFI/BIOS Live ISO with Calamares & Gemma 4 E2B bundled |
| GRUB and EFI boot assets | Verified in Live ISO and tracked under `overlay/` |
| Plymouth animation | **27 image frames** tracked in repository; animated boot verified |
| SDDM / KDE / wallpapers | Full Raksha branding & custom OS metadata tracked in `overlay/` |
| Calamares installer | Branded graphical installer with interactive user creation |
| Ash local inference | `llama.cpp` + `gemma-4-E2B_q4_0-it.gguf` loopback runtime |
| Executive Harness & Trinity | Source & systemd units included; loopback-only by default |
| Native Sentry Watchdog | Integrated `sentry-watchdog.service` adapted from [Sentry V2](https://github.com/PasanRS/Sentry-V2) |
| Fresh memory & privacy scrub | Zero maintainer credentials, personal memories, or pre-paired sessions shipped |
| Bootable NetInstaller (`netboot/`) | Kali-style Graphical NetInstaller with full Wi-Fi/Ethernet firmware overlay, built from Windows (USB or Zero-USB) or Linux (`OVMF` Secure Boot verified) |
| Terminal sigil &amp; Fastfetch | Tracked braille yantra sigil, `fastfetch` config, `rakshafetch` CLI, and interactive Bash/Zsh hook |
| Online `curl` installer (`install.sh`) | Seamless auto-detect installer (Debian 13 full conversion, universal Linux cognitive layer, identity-only, ISO fetcher) |
| Debian 13 network conversion | Dry-run-first converter targeting native Debian 13 (Trixie) with source fallback &amp; verified offline bundle support |

</details>

---

## 🔒 Memory, privacy and security

Raksha's memory system includes SQLite FTS5 session storage, identity/context templates, knowledge collections, and optional Obsidian-backed Cortex structures. Every new installation creates **fresh local state** — public releases are audited to ensure they never inherit maintainer memories, account sessions, WhatsApp/Telegram authentication, API keys, or personal configuration.

External gateways (`src/gateways/`) are **disabled by default** and fail closed unless explicitly configured by the host owner via `/var/lib/ash/identity/.env`.

See [`SECURITY.md`](SECURITY.md) for vulnerability reporting and [the public release checklist](docs/PUBLIC_RELEASE_CHECKLIST.md) for full readiness criteria.

---

<a id="raksha-ecosystem"></a>
## 🛡️ Raksha Ecosystem

Raksha OS is part of the sovereign systems &amp; cybersecurity engineering ecosystem by **[Pasan Rathsara Senanayake](https://github.com/PasanRS)** (ORCID [`0009-0005-0722-9814`](https://orcid.org/0009-0005-0722-9814)):

| Project | Domain | Description | Zenodo DOI |
| :--- | :--- | :--- | :--- |
| 🖥️ **[Raksha OS](https://github.com/PasanRS/Raksha-OS)** *(this repo)* | `Linux` • `KDE Plasma` • `Local AI` | Sovereign Debian 13 desktop OS with native **Ash** cognitive layer (`llama.cpp` + Gemma 4 E2B), Executive Harness, Trinity Room, 27-frame Plymouth, Calamares Live Installer, and native Sentry Watchdog. | [![DOI](https://img.shields.io/badge/Zenodo-10.5281%2Fzenodo.24876641-F59E0B?style=flat-square&logo=zenodo&logoColor=030712)](https://doi.org/10.5281/zenodo.24876641) |
| ⚡ **[Raksha Mobile OS](https://github.com/PasanRS/Raksha-Mobile-OS)** | `Android 17` • `Edge AI` • `Offensive Sec` | Sovereign Android 17 OS dual-booting zero-wipe beside stock Samsung One UI 9 via OneOS — on-device **Qwen3.5-4B**, **OpenClaw**, **Full Offline Kali NetHunter**, and **Dolphy RF**. | [![DOI](https://img.shields.io/badge/Zenodo-10.5281%2Fzenodo.24814472-F59E0B?style=flat-square&logo=zenodo&logoColor=030712)](https://doi.org/10.5281/zenodo.24814472) |
| 🛡️ **[Sentry V2](https://github.com/PasanRS/Sentry-V2)** | `Linux` • `Blue Team` • `nftables` | Multi-distro Linux hardening &amp; 24/7 watchdog (`APT`, `Pacman`, `DNF`, `Zypper`, `APK`, `XBPS`) — atomic `nftables` **5-second auto-restore**, Cloudflare DoT, proximity/BT stealth, and **23-CVE kernel scanner**. | [![DOI](https://img.shields.io/badge/Zenodo-10.5281%2Fzenodo.24814337-F59E0B?style=flat-square&logo=zenodo&logoColor=030712)](https://doi.org/10.5281/zenodo.24814337) |

---

## 📚 Documentation &amp; Citation

<details>
<summary><b>📖 Click to expand — Documentation index</b></summary>

<br/>

| Resource | What you'll find |
| :-- | :-- |
| [Changelog](CHANGELOG.md) | Existing development and feature history |
| [Debian conversion](docs/DEBIAN_CONVERSION.md) | Detailed preflight, apply, backup and recovery steps |
| [Current system tree](docs/CURRENT_SYSTEM_TREE.md) | File/service mapping and architecture layout |
| [System blueprint](docs/SYSTEM_BLUEPRINT.md) | Architecture and historical rebuild reference |
| [ISO manifest](docs/ISO_PACKAGE_MANIFEST.md) | Packages and live build components |
| [Public release checklist](docs/PUBLIC_RELEASE_CHECKLIST.md) | Verification, security, licensing and publishing |
| [Attributions](ATTRIBUTIONS.md) | Upstream open-source &amp; model licenses |
| [Security policy](SECURITY.md) | Loopback defaults &amp; vulnerability disclosure |

</details>

<details>
<summary><b>🎓 Click to expand — BibTeX citation &amp; license</b></summary>

<br/>

If you reference or build upon **Raksha OS**, please cite [`CITATION.cff`](CITATION.cff):

```bibtex
@software{senanayake_2026_raksha_os,
  author       = {Senanayake, Pasan Rathsara},
  title        = {{Raksha OS (Awakening Edition): Sovereign Linux Operating System with Native Local Cognitive Layer (Ash)}},
  version      = {5.2.1},
  year         = {2026},
  publisher    = {Zenodo},
  doi          = {10.5281/zenodo.24876641},
  url          = {https://doi.org/10.5281/zenodo.24876641}
}
```

Original Raksha OS source code and branding assets are licensed under the **[Apache License 2.0](LICENSE)**; upstream components remain governed by their respective licenses (see [`ATTRIBUTIONS.md`](ATTRIBUTIONS.md)).

</details>

---

<div align="center">

  ### Built to be understood. Built to be owned.

  **RAKSHA OS**

  *Awareness, Not Permission.*

  Designed and developed by **[Pasan Rathsara Senanayake](https://github.com/PasanRS)** (ORCID [`0009-0005-0722-9814`](https://orcid.org/0009-0005-0722-9814)) with **Ash 🜂** and the Raksha development stack.

  <sub>Linux and third-party software remain subject to their respective licenses and trademarks.</sub>

  <br><br>
  <img src="https://komarev.com/ghpvc/?username=PasanRS-Raksha-OS&label=Repository%20Views&color=00F5FF&style=flat-square" alt="Repository Views"/>

</div>
