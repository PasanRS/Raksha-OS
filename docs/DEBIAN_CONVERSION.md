# Converting Debian 13 into Raksha OS

`scripts/setup/convert-debian-to-raksha.sh` turns a native Debian 13 (trixie)
installation into the Raksha OS foundation (and is also invoked automatically
by the top-level online installer `install.sh` on native Debian 13 hosts). It
installs the tracked Raksha identity, KDE presentation, Discover integration,
GRUB/Plymouth/SDDM branding, `rakshafetch` braille sigil on Bash/Zsh, canonical
Raksha configuration, desktop applications, and the local tools used by Raksha
and Ash. The maintained package set lives in
`config/install/debian13-packages.txt`; the converter checks the complete set
with APT before installing it.

`npm` is handled conditionally: Debian's separate package is installed when
the command is absent, while a compatible NodeSource `nodejs` package may keep
its bundled npm without creating a package conflict.

The default conversion also pulls the repository-owned Git LFS runtime
artifact. It contains Ash, the Harness and both CUDA and generic CPU
`llama-server` runtimes, plus this pinned Gemma 4 model:

- file: `gemma-4-E2B_q4_0-it.gguf`
- size: `3349516256` bytes
- SHA-256: `fa401b55b07ee70a54c6dae3903c783a6e65064312529ea57175cb5f8dec6634`

Private memory, API credentials, WhatsApp authentication and device sessions
are deliberately excluded. They are created or paired on the target machine.

## Safety model

- Dry-run is the default; nothing changes without `--apply`.
- Existing paths are copied to `/var/backups/raksha-conversion/<timestamp>/`.
- Package-owned identity and desktop launcher files use `dpkg-divert` on the
  live system, preventing later Debian package upgrades from silently replacing
  Raksha's versions.
- The script does not install Calamares or live-media autostarts onto an
  already-installed Debian machine.
- Hardware-specific GPU drivers and firmware are intentionally left to the
  target machine's existing Debian configuration instead of guessing hardware.
- The repository runtime is verified part-by-part and as a complete archive,
  then installed with services stopped unless `--start-runtime` is given.
- WhatsApp remains disabled until the user explicitly scans its QR code from
  the KDE first-login welcome screen.
- An existing Bedrock/Raksha host is refused. Use the documented repair bundle
  workflow for that environment.

## Recommended: pin the source

Review a known-good commit on GitHub and use its full SHA:

```bash
curl -O https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/scripts/setup/convert-debian-to-raksha.sh
chmod +x convert-debian-to-raksha.sh
./convert-debian-to-raksha.sh --expected-commit FULL_40_CHARACTER_COMMIT_SHA
sudo ./convert-debian-to-raksha.sh --apply --expected-commit FULL_40_CHARACTER_COMMIT_SHA
```

The first command run is a preflight only. The second performs the conversion,
including the Git LFS runtime artifact and Gemma 4.
The full application/tool set is installed by default; use `--skip-packages`
only when the target was already provisioned from the maintained manifest.

## Use a local checkout

```bash
git clone https://github.com/PasanRS/Raksha-OS.git
cd Raksha-OS
./scripts/setup/convert-debian-to-raksha.sh --source-dir "$PWD"
sudo ./scripts/setup/convert-debian-to-raksha.sh --apply --source-dir "$PWD"
```

To override the repository artifact with a separately transported, verified
Raksha/Ash runtime bundle:

```bash
sudo ./scripts/setup/convert-debian-to-raksha.sh \
  --apply \
  --source-dir "$PWD" \
  --runtime-bundle /path/to/raksha-v5.2-debian-repair
```

That verifies the bundle manifest and installs its services without starting
them. Add `--start-runtime` to start immediately; otherwise first boot starts
the local services and first KDE login offers WhatsApp pairing.

## Offline-root testing

An already-provisioned Debian 13 filesystem can be populated without touching
the running system:

```bash
sudo ./scripts/setup/convert-debian-to-raksha.sh \
  --apply \
  --source-dir "$PWD" \
  --root /mnt/debian-root \
  --skip-packages \
  --skip-runtime \
  --no-boot-refresh
```

Provision the packages first. `--root` deliberately requires `--skip-runtime`;
it is an isolated foundation test, not a claim of complete Ash deployment.
Boot-file regeneration is intentionally deferred
for an alternate root; run `plymouth-set-default-theme raksha`,
`update-initramfs -u -k all`, and `update-grub` from a correctly prepared chroot
or after booting it.

## Result and recovery

After a successful run, `/var/lib/raksha/conversion-state` records the source
commit and backup location. Review that file before rebooting.

The backup directory mirrors the original absolute paths. Recovery should be
performed from a rescue environment or carefully prepared root shell: restore
only the intended files, and remove corresponding `dpkg-divert` entries only
after the Debian-owned files have been restored. The converter never deletes
Ash memory, model, credential, or session data.

## First login

After reboot, Raksha verifies the local Gemma, Harness, Dashboard and Ash
Interface endpoints. KDE then displays “Welcome to Raksha OS” and offers to
open a terminal for `raksha-whatsapp-setup`. Select **Later** to leave WhatsApp
unpaired and disabled; the same command can be run manually at any time.
