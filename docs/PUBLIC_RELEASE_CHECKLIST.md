# Raksha OS — Public Release Readiness

> Public release checklist for [`PasanRS/Raksha-OS`](https://github.com/PasanRS/Raksha-OS) (`v5.2.0` / `v5.2.1` Awakening Edition). Items checked below have been verified in the clean public export and scrubbed Live + Calamares Installer ISO; items left unchecked remain transparently documented as ongoing multi-hardware validation work.

This checklist protects the distinction between a **working development USB** and a **redistributable public installation release**.

## 1. Source publication and licensing

- [x] Choose and add an explicit software license covering original Raksha code and branding (**Apache License 2.0**, see [`LICENSE`](../LICENSE) and [`ATTRIBUTIONS.md`](../ATTRIBUTIONS.md)).
- [x] Confirm whether the source repo will be published directly or exported to a separate public repository (exported cleanly into standalone public repo **`PasanRS/Raksha-OS`** with single `main` branch; private dev repo untouched).
- [x] Audit **every reachable Git commit and tag**, not only current checked-out files, for tokens, passwords, private keys, user data, WhatsApp sessions, personal memory, and internal endpoints (fresh orphan history exported; 0 secret/PII/path hits verified).
- [x] Review tracked environment files (`config/ash/.env`, historical snapshots) and exclude all sensitive historical revisions from the public export (replaced with clean [`config/ash/.env.example`](../config/ash/.env.example)).
- [x] Replace user-specific identity/memory examples with non-personal templates (`USER.md.example`, `MEMORY.md.example`, clean `SOUL.md`; personal `soul/` archive excluded).
- [x] Document upstream software, fonts, model files, art assets, and embedded trademarks in [`ATTRIBUTIONS.md`](../ATTRIBUTIONS.md).
- [x] Exclude large private Git LFS runtime blobs from public git history and publish scrubbed, checksum-verified release assets via GitHub Releases.

## 2. Version and release artifacts

- [x] Set one canonical public version (`5.2.0` / `5.2.1`) across `VERSION`, `README.md`, `overlay/etc/os-release`, `overlay/etc/lsb-release`, `overlay/etc/raksha-release`, `overlay/etc/xdg/kcm-about-distrorc`, Calamares branding, `CITATION.cff`, and `.zenodo.json`.
- [x] Assign a release date (`2026-12-06`) and publication metadata (ORCID `0009-0005-0722-9814`, Zenodo archiving enabled).
- [x] Publish the scrubbed Live + Calamares Installer ISO (`raksha-os-5.2.0-amd64.iso`, **5.64 GiB / 6.06 GB**) on GitHub Releases as 9 verified 700 MiB split parts + [`SHA256SUMS`](../releases/v5.2.0/SHA256SUMS).
- [x] Publish ISO file size (`6,058,997,760` bytes), verified SHA-256 checksum (`80598b0e90a88a0db0dc9760a01e1c9811ec5383b94acac5fb3a234f3d773065`), and reassembly commands.
- [ ] Test both UEFI and BIOS boot paths on additional third-party hardware and virtual machines beyond the maintainer's hardware.
- [ ] Publish live screenshots/video recorded from a fresh public ISO installation alongside repository branding artwork.

## 3. Live ISO and Calamares

- [x] Audit the Live USB `filesystem.squashfs` and rebuild a scrubbed hybrid UEFI + BIOS ISO (`gemma-4-E2B_q4_0-it.gguf` pre-bundled) with **0 secret/PII hits**.
- [x] Remove personal Obsidian/Cortex archives, `/var/lib/ash/knowledge` personal dumps, hardcoded gateway tokens/phone numbers, WhatsApp caches, and personal `.face` avatar from the public ISO SquashFS.
- [x] Confirm interactive Calamares user creation (`users.conf`) with no hardcoded developer credentials, and disable external messaging gateways by default.
- [x] Verify all **27 tracked Plymouth frames**, GRUB theme, SDDM theme, KDE look-and-feel, and `v5.2.0` OS metadata are present in the repository and ISO overlay.
- [ ] Complete an independent Calamares installation pass from the scrubbed `v5.2.0` public ISO on an empty third-party test disk and verify first reboot.
- [ ] Verify NVIDIA/AMD/Intel GPU fallback paths across diverse external test hardware.

## 4. Ash and Harness verification after clean install

- [x] Bind local inference (`127.0.0.1:8080`), Executive Harness (`127.0.0.1:8890`), Ash Interface (`127.0.0.1:8891`), and Trinity Room to loopback by default.
- [x] Disable external gateways (Telegram/WhatsApp) by default and enforce fail-closed environment variable allowlists.
- [x] Ship fresh local memory/identity templates so clean installations never inherit maintainer databases or sessions.
- [x] Integrate native `sentry-watchdog.service` adapted from [Sentry V2](https://github.com/PasanRS/Sentry-V2).
- [ ] Validate full clean-install service bring-up (`raksha-ash.target`, `llama.cpp`, Harness, FTS5 memory creation, voice capture mute/echo guard) on a fresh third-party bare-metal installation.

## 5. Network conversion (separate from live ISO)

- [x] Update [`scripts/setup/convert-debian-to-raksha.sh`](../scripts/setup/convert-debian-to-raksha.sh) to target `https://github.com/PasanRS/Raksha-OS.git` (`main`) and pass `bash -n` + `validate-raksha-config.py`.
- [x] Document safe download-and-inspect instructions (never promoting `curl | sudo bash`) and clearly scope support to native Debian 13 (Trixie).
- [ ] Perform an end-to-end `--apply` conversion and rollback test on a fresh external Debian 13 test host.

## 6. Docs, maintenance and public launch

- [x] Publish interactive homepage-style [`README.md`](../README.md) with custom SVG hero/terminal artwork, architecture diagram, installation paths, and ecosystem cross-links.
- [x] Add [`LICENSE`](../LICENSE), [`ATTRIBUTIONS.md`](../ATTRIBUTIONS.md), [`SECURITY.md`](../SECURITY.md), [`CITATION.cff`](../CITATION.cff), and [`.zenodo.json`](../.zenodo.json).
- [x] Publish clean single-branch public repository [`PasanRS/Raksha-OS`](https://github.com/PasanRS/Raksha-OS) and `v5.2.0` / `v5.2.1` GitHub Releases.

### Verification Audit Log (`2026-12-06`)

- Exported clean standalone public repository at `PasanRS/Raksha-OS` (`main` branch only, Apache-2.0) leaving the private development repository and physical USB untouched.
- Automated secret/PII/path audit passed with **0 hits** on both the public git tree and the scrubbed `filesystem.squashfs` prior to ISO assembly.
- Rebuilt hybrid UEFI+BIOS Live + Calamares ISO (`6,058,997,760` bytes / `5.64 GiB` / `6.06 GB`) with `gemma-4-E2B_q4_0-it.gguf` pre-bundled, split into 9 × 700 MiB parts, verified bit-for-bit SHA-256 reassembly (`80598b0e90a88a0db0dc9760a01e1c9811ec5383b94acac5fb3a234f3d773065`), and uploaded all 10 release assets to GitHub Releases.
