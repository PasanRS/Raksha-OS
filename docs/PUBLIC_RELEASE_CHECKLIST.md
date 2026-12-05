# Raksha OS — Public Release Readiness

> Internal release checklist. The core repository is private until a deliberate publication decision is made.

This checklist protects the distinction between a **working development USB** and a **redistributable public installation release**.

## 1. Source publication and licensing

- [ ] Choose and add an explicit software license covering original Raksha code and branding.
- [ ] Confirm whether the source repo will be published directly or exported to a separate public repository.
- [ ] Audit **every reachable Git commit and tag**, not only current checked-out files, for tokens, passwords, private keys, user data, WhatsApp sessions, personal memory, and internal endpoints.
- [ ] Review tracked environment files, especially <code>config/ash/.env</code> and <code>docs/snapshots/2026-06-20/.env</code>, and remove any sensitive historical revisions from the public export.
- [ ] Replace user-specific identity/memory examples with non-personal templates. Review <code>config/ash/USER.md</code>, <code>config/ash/SOUL.md</code>, and any <code>soul/</code> and <code>obsidian/</code> archives carefully.
- [ ] Review software, fonts, model files, art assets, and embedded trademarks for their redistribution terms.
- [ ] Review repository history, CI logs, Git LFS objects, releases, and GitHub Actions artifacts for secret disclosure.

## 2. Version and release artifacts

- [ ] Set one canonical public version across the <code>VERSION</code> file, README, ISO filename, boot menu and installer About screen.
- [ ] Assign a release date and maintenance/support status.
- [ ] Publish the ISO on GitHub Releases or another clearly documented host; do **not** assume a maintainer USB image is already downloadable.
- [ ] Publish ISO file size, SHA-256 checksum, architecture, hardware requirements and a reproducible source/commit reference.
- [ ] Test both UEFI and BIOS boot paths on representative hardware or virtual machines.
- [ ] Publish screenshots/video recorded from an actual running installation; keep branding assets labeled as artwork.

## 3. Live ISO and Calamares

- [ ] Boot live media from a clean test machine.
- [ ] Verify the GRUB graphical theme, default and safe-graphics entries.
- [ ] Verify all **27 tracked Plymouth frames** animate correctly in the final built ISO (count may change with future releases).
- [ ] Verify SDDM theme, KDE look-and-feel, wallpapers, lock screen, and About/system identity.
- [ ] Complete a Calamares installation on an empty test disk; confirm partitioning, EFI/GRUB, initramfs and first reboot.
- [ ] Verify package integrity, no leftover installation autostart, no hardcoded developer paths or account names.
- [ ] Verify NVIDIA/AMD/Intel GPU fallback paths without forcing vendor-specific drivers.
- [ ] Confirm no shared default credentials, pre-paired messaging accounts, authentication cookies, or personal files in the root filesystem.

## 4. Ash and Harness verification after clean install

- [ ] Validate the expected service files and all <code>ExecStart</code>/<code>WorkingDirectory</code> paths on the newly installed machine.
- [ ] Check <code>raksha-ash.target</code> and individual services; stop/start the target and confirm subordinate units behave as documented.
- [ ] Verify local llama.cpp model load, health endpoint, VRAM/RAM fallback and clean shutdown.
- [ ] Confirm <code>raksha-harness.service</code> starts successfully and its endpoint responds.
- [ ] Confirm Ash interface, dashboard, gateway and task worker communicate with the Harness.
- [ ] Create **fresh** memory and session databases on first boot; confirm FTS/schema, ownership, permissions and persistence after reboot.
- [ ] Verify memory, dreaming, heartbeat and recovery timers safely without destructive watchdog behavior.
- [ ] Fix sounddevice/ALSA capture error-loop handling before enabling unattended voice listening.
- [ ] Disable external gateways by default until explicit pairing/authentication. Do not expose unauthenticated control endpoints to the network.
- [ ] Validate crash recovery, journald logs, rollback behavior and disable/re-enable workflows.

## 5. Network conversion (separate from live ISO)

- [ ] Audit <code>scripts/setup/convert-debian-to-raksha.sh</code> against a fresh native Debian 13 system.
- [ ] Verify anonymous (or intentionally authenticated) downloads of approved source and required Git LFS/runtime artifacts.
- [ ] Pin a tested source commit and verify downloaded checksums.
- [ ] Run a preflight/dry-run and inspect proposed file changes, partitions, boot refresh and systemd actions.
- [ ] Perform a full conversion on a disposable test machine and verify rollback from backups.
- [ ] Clearly label Ubuntu, Fedora, Arch and other distributions as unsupported until separately tested and supported.
- [ ] Do not promote any untested <code>curl | sudo bash</code> command; prefer downloading, verifying, and reviewing scripts before privileged execution.

## 6. Docs, maintenance and public launch

- [x] Prepare GitHub homepage-style README with architecture, visuals and installation choices.
- [x] Link existing <code>CHANGELOG.md</code> and system documentation.
- [ ] Publish a canonical, verified compatibility matrix.
- [ ] Write a getting-started guide and support/troubleshooting section with current endpoints and service names.
- [ ] Configure issue templates, security reporting, community/contact information and release announcements.
- [ ] Publish the repository or a sanitised public mirror only after completing the above checks.

### Evidence collected 2026-11-11

- The maintainer reports a working Raksha OS 5.2 live USB with Calamares and animated boot.
- During a read-only inspection, its EFI/GRUB files, kernel, initrd, GRUB theme and approximately 10.9 GB SquashFS image were observed. The image's creation metadata was dated July 28, 2026.
- The source contains 27 Plymouth animation frames, GRUB/SDDM artwork, Calamares branding and KDE resources.
- The development machine contains deployed Ash/Harness systemd configurations, but this alone does not prove that a fresh Calamares install provisions every service correctly.
- Source code for the Debian 13 conversion utility exists. Public anonymous distribution of its source and Git LFS runtime has **not** been verified.
- The repository was private at the time of this document. A full history/secret/license audit remains outstanding.

**Important:** This checklist must not be interpreted as certification of a public release or of support for every Linux distribution.
