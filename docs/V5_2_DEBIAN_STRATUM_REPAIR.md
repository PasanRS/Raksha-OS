# Raksha v5.2 Debian-Stratum Repair

This is the repair path for an incomplete Raksha OS installation created from
the v5.2 ISO. It supports both a native Debian installation and a Debian
stratum on Bedrock Linux. It does not add an overlay filesystem; it restores
the working Raksha runtime into the target's existing filesystem.

## What The Bundle Contains

- `/opt/ash-core` including voice assets and gateway dependencies
- `/opt/raksha-dashboard`
- `/opt/ash-core/interface`
- `/usr/local/lib/ash` and Ash command-line tools
- current core systemd units, including the native WhatsApp bridge, poller, and
  durable task worker
- `/opt/raksha/llama.cpp/build/bin` and all local models by default
- local Ash skills and knowledge
- the canonical Obsidian Cortex at
  `/var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex`

It does not copy `.env` files, WhatsApp authentication, gateway state, or
`sessions.db`. The repaired laptop keeps a separate messaging session and
runtime history.

## Build On The Working Raksha Host

```bash
cd /opt/raksha-os
sudo scripts/repair/build-v5.2-debian-stratum-repair.sh
```

The output defaults to `builds/raksha-v5.2-debian-repair-<timestamp>.tar.zst`
and includes a matching `.sha256` file. The full bundle is large because it
includes the approximately 8 GB local model directory.

## Apply On The Incomplete i7

Transfer the `.tar.zst` and `.sha256` file. On the target, verify and unpack:

```bash
sha256sum -c raksha-v5.2-debian-repair-*.tar.zst.sha256
tar --zstd -xf raksha-v5.2-debian-repair-*.tar.zst
cd raksha-v5.2-debian-repair
sudo ./INSTALL.sh
```

The installer verifies every payload file, syncs runtime files without deleting
unrelated target files, backs up replaced files under
`/var/backups/raksha-repair/<timestamp>`, recreates canonical Ash_Cortex links,
enables the core services, starts the canonical Gemma, Harness, interface,
timers, native WhatsApp bridge/poller, and durable task worker, and disables
the legacy Chromium WhatsApp gateway.

Use `sudo ./INSTALL.sh --no-start` when applying offline or when services must
be reviewed before startup. `--replace-cortex` is explicit because it removes
target-only Cortex files after saving replaced files to the repair backup.
