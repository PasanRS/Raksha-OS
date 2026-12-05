# Raksha OS — Changelog

---

## Unreleased — Native Sentry Watchdog

**2026-12-03 AEDT** · verified on Raksha and in an isolated Debian conversion

### Added

- Enabled `sentry-watchdog.service` at boot through the Debian 13 converter
  and Raksha ISO build scripts. The standalone Sentry project remains in its
  own repository.
- Added first-start baselines for TCP listeners, iptables rules, and critical
  binaries. Existing Raksha installations retain their Sentry settings,
  firewall and binary baselines, and alert history.
- Verified on Raksha that a temporary test executable triggered an alert in
  the system journal and `/var/log/sentry-alerts.log`. ISO build and boot
  verification remain pending.

---

## Unreleased — Raksha Trinity Chat and Ash Reasoning

**2026-12-01 AEDT** · verified on Raksha

### Added

- Added Trinity, a private loopback chat room for Pasan, native Ash, and
  Codex-powered Mystica, with an optional user service.
- Added direct `@Ash` turns and a model label on Ash's generated replies.
- Added a persistent Codex session for Trinity’s Mystica and support for a
  private project context note in the collaboration workspace.
- Updated Trinity’s interface with file uploads and downloads, microphone
  recording, voice-note transcription, and playable Ash and Mystica replies.
- Added earlier-message browsing and full transcript export. Chat records
  and attachment bytes remain in the private room data directory.
- Configured high-reasoning Trinity replies through NVIDIA Nemotron 3 Ultra
  via OmniRoute, with local Gemma fallback.

### Fixed

- Routed direct requests through Ash's canonical tool dispatcher while keeping
  autonomous conversation history as context.
- Routed conversational lead-ins such as `No @Ash` to Ash. Browser search
  retries use the native Firefox path and report observed window and page
  evidence.
- Sent llama.cpp the supported thinking-budget field and raised local high
  reasoning and tool planning to 16,384 thinking tokens.
- Honored explicit requests for a new Firefox window.

---

## Unreleased — Public Release Documentation Refresh
**2026-11-11 AEDT** · documentation only; repository remains private

### Documentation
- Rebuilt the main GitHub README as a visual project homepage, with original artwork, a system architecture diagram, installation choices and current development status.
- Distinguished the working maintainer live USB/Calamares workflow from the Debian 13 network-assisted conversion tool.
- Corrected the source Plymouth animation frame count to 27 and clarified the different development version labels.
- Added <code>docs/PUBLIC_RELEASE_CHECKLIST.md</code> for security, licensing, ISO, Harness, memory, first-boot and installer verification before any public release.
- Preserved existing changelog history and development documentation.

---

## v1.0.5 — Complete Debian-to-Raksha Conversion Bootstrap

**2026-10-17 AEDT** · isolated-root and local-runtime verified · external laptop validation pending

### Added

- Added a dry-run-first Debian 13 conversion script that can use a local
  checkout or acquire a pinned Raksha-OS revision from GitHub.
- Added reversible backups and package-file diversions for Raksha identity,
  KDE, Discover, GRUB, Plymouth, SDDM, and desktop presentation assets.
- Added a repository-owned, split Git LFS runtime artifact containing Ash,
  Harness backends, a portable CPU inference fallback, the CUDA runtime, and
  the pinned Gemma 4 model (`fa401b55...dec6634`).
- Added complete archive, part and installed-model verification. Private state,
  credentials, and WhatsApp sessions remain excluded from the repository.
- Added a KDE first-login welcome screen that offers explicit WhatsApp QR
  pairing while leaving the service disabled until pairing is completed.
- Added offline-root support, post-install verification, conversion-state
  provenance, and a dedicated conversion guide.
- Added a maintained Debian 13 package manifest covering Raksha's KDE apps,
  local Ash-compatible tools, media/office software, filesystems, networking,
  and diagnostics while excluding hardware-specific and live-installer parts.

---

## 2026-10-01 — Native Raksha Runtime, Repair Tooling & Codex Continuity

### Added

- Canonical Raksha configuration with validators, renderers, and bootstrap tooling.
- Native Ash authority executor and durable task-worker services.
- Harness, Cortex, interface, heartbeat, and defibrillator improvements.
- ISO rebuild, repair, rootfs, squashfs, and verification tooling.
- Credential-free Codex handoff and startup tooling.
- Raksha systemd target and supporting service additions.
- Boot and initramfs repair work for safer recovery and installation validation.

This entry records the implementation batch committed after the v1.0.4 line; existing history is preserved unchanged.

## v1.0.4 — Ash Live Tool Interface & Dedicated WhatsApp Route
**2026-07-24 06:40 AEST** · live verified

### Ash controlled tools
- Added Ash interface tool registry and execution endpoints:
  - `GET /api/tools`
  - `POST /api/tools/run`
  - `POST /execute` for harness actions and tool execution
- Added live tools for inventory, skills, systemd service status, port listeners, web search, and local task enqueue.
- Registered these tool actions with `raksha-harness.service` through the `ash-interface` capability.
- Chat and voice paths now answer direct runtime questions through deterministic tool calls before falling back to the LLM.

### Dedicated Ash interface port
- Moved `ash-interface.service` from the temporary `8888` owner role to dedicated port `8891`.
- Kept `raksha-gateway.service` / OpenClaw free to own port `8888`.
- Updated WhatsApp, WhatsApp poller, Telegram, and the interface systemd unit to route to `http://localhost:8891/api/chat-stream` by default.

### WhatsApp tool bridge verification
- Fixed WhatsApp JSON POST transport by sending `Content-Length`; without it the Python interface saw empty request bodies and returned HTTP 400.
- Verified from WhatsApp:
  - `ash-whatsapp.service: active (enabled)`
  - `ash-heartbeat.timer: active (enabled)`
  - `/var/lib/ash` inventory reported 12 directories and 1474 skills under `/var/lib/ash/skills`.
- WhatsApp continues to persist context under `/var/lib/ash/gateway/` and avoids guessing from stale memory for live tool requests.

---

## v1.0.3 — WhatsApp Context Persistence, Notices & Voice Notes
**2026-07-24 01:45 AEST** · live sync pending

### WhatsApp gateway continuity
- Added rolling WhatsApp context persistence under `/var/lib/ash/gateway/whatsapp-context.json`.
- The gateway now sends recent WhatsApp context into `ash-interface` with each `/api/chat-stream` request.
- `ash-interface` now logs sessions with the correct source, including `source: "whatsapp"`, instead of treating all chat-stream traffic as voice.
- Increased restart rehydration from 8 recent sessions to 20.

### Restart/back-online notices
- Added persistent notify-target tracking under `/var/lib/ash/gateway/whatsapp-notify-targets.json`.
- The gateway records authorized direct WhatsApp senders as notify targets.
- On graceful shutdown/restart, the gateway saves context and attempts to send a restarting notice.
- On WhatsApp ready, the gateway sends a back-online notice to saved notify targets.

### WhatsApp voice path
- Added voice-note intake: WhatsApp audio is downloaded, converted with `ffmpeg`, transcribed through `POST /api/transcribe`, and then routed through the same Ash memory/context chat path.
- Added optional voice-note replies using Piper when voice binaries/models exist.
- Voice model lookup checks both packaged runtime paths and the current host path under `/opt/ash-core/voice`.

### Live filesystem grounding
- Added deterministic live inventory responses for `/var/lib/ash` and skills questions so Ash does not invent `ls` output.
- `/api/skills` now reads `/var/lib/ash/skills` and uses `skill_index.json` for a fast indexed skill count.
- Path/skills questions skip slow Obsidian vault scans.

---

## v1.0.2 — WhatsApp Ash Interface Routing & Cortex Sync
**2026-07-24 00:55 AEST** · live sync pending

### WhatsApp — direct Ash interface path
- Confirmed `ash-whatsapp.service` is linked and running through `whatsapp-web.js`.
- Updated `src/gateways/whatsapp-gateway.js` so WhatsApp first calls Ash's full interface stream:
  `POST http://localhost:8888/api/chat-stream` with `source: "whatsapp"`.
- Added fallback to local Gemma on `8080/v1/chat/completions` only when the interface route is unavailable.
- Fallback now injects real Ash context files instead of a hardcoded WhatsApp system prompt:
  - `/var/lib/ash/identity/SOUL.md`
  - `/var/lib/ash/identity/IDENTITY.md`
  - `/var/lib/ash/memory/USER.md`
  - `/var/lib/ash/memory/MEMORY.md`
  - `/var/lib/ash/identity/MEMORY.md`
- Removed the canned prompt wording that described Ash as "chatting with Pasan over WhatsApp".

### Live routing note — 8888 temporary swap
- OpenClaw/Raksha Control normally owns port `8888` through `raksha-gateway.service`.
- For full WhatsApp memory/session write-back testing, `raksha-gateway.service` can be stopped temporarily and `ash-interface.service` can own `8888`.
- Verified live on 2026-07-24 AEST:
  - `raksha-gateway.service`: inactive after clean stop.
  - `ash-interface.service`: active/running on `0.0.0.0:8888`.
  - `GET /api/status`: reports Ash `AWAKE`, sessions loaded, Gemma context `131072`.
  - `POST /api/chat-stream`: returned `ash interface route ok`.
- Backend timers and reflexes do not depend on `8888`; heartbeat, memory consolidation, dreaming, Gemma, Nemotron, dashboard, and harness remain separate backend services.

### Identity, memory, and skills
- Fixed repo identity template context from stale `4096 tokens` to the live runtime values:
  Gemma `131072`, Nemotron `1048576`.
- Live identity symlinks should point Ash identity files at the Obsidian-backed cortex:
  `/var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex`.
- Hermes skills source is `/root/.hermes/skills/`; Ash/Raksha runtime target is `/var/lib/ash/skills/`.
- Optional Hermes skill index metadata lives under `/root/.hermes/skills/.hub/index-cache/` and `/root/.hermes/.skills_prompt_snapshot.json`.

### Known follow-up
- Permanent fix should avoid the `8888` conflict by moving `ash-interface` to a dedicated port, for example `8891`, then updating the harness registry and WhatsApp gateway to use that endpoint.
- Harness currently treats `ash-interface` as registered at `http://127.0.0.1:8888`; when OpenClaw owns that port, `/health` can create a false-positive capability health result.

---

## v1.0.1 — Gateway Integration & Live System Sync
**2026-07-18 23:13 AEST** · commit `d1a3905`

### Gateway — Raksha Gateway (port 8888)
- **`raksha-gateway.service`** — New systemd unit replacing `ash-interface` on port 8888
  - Runs gateway engine via absolute Bedrock Linux cross-stratum path:
    `/usr/bin/node /bedrock/strata/arch/root/.hermes/node/lib/node_modules/openclaw/openclaw.mjs`
  - Fixed: systemd (init stratum) cannot resolve `/root/.hermes/` — Bedrock isolates root dirs per stratum
  - Config: `OPENCLAW_CONFIG_PATH=/etc/raksha/gateway.json`
  - State dir: `OPENCLAW_STATE_DIR=/var/lib/ash/gateway`
  - Fixed: `gateway.json` custom providers require `models` as `[{id, name}]` objects, not plain strings
- **`raksha-nemotron.service`** — New unit for Nemotron-3-Nano on port 8081 (CPU-only inference)
- **`config/gateway/gateway.json`** — OS-level gateway config (two providers: gemma :8080, nemotron :8081 + MCP)

### Dashboard — v0.5.2
- Replaced `ash-interface` with `raksha-gateway` in monitored services
- Reordered service panel: raksha-* services listed first
- Added Gateway `:8888` status row to "Core Services" card
- Added `get_gateway()` health poll + `/api/gateway` endpoint
- Added `GATEWAY_URL` environment variable override
- Version bump 0.5.1 → 0.5.2

### Repository Sync
- `systemd/raksha-gateway.service` — new
- `systemd/raksha-nemotron.service` — new
- `systemd/raksha-defibrillator.service` — new
- `systemd/raksha-cognitive.service` — updated (Bedrock strat path)
- `systemd/raksha-harness.service` — updated
- `raksha-dashboard/main.py` — v0.5.2
- `config/gateway/gateway.json` + `config/gateway/config.yaml` — new
- `scripts/raksha-defibrillator.sh` — new
- `src/harness/harness.py` + `src/harness/harness_client.py` — synced

---

## v1.0.0 — First Confirmed Bootable & Installable Release
**2026-07-18 03:57 AEST** · commit `9391a37`
**2026-07-18 04:06 AEST** · commit `5fb280b` (fix: llama strat removal, WhatsApp QR, post-install fix)

### Status: ✅ BOOTS AND INSTALLS ON REAL HARDWARE

Raksha OS v1.0.0 ISO (`raksha-os-v5.2-amd64.iso`) confirmed to:
- Boot from Ventoy USB on a separate physical laptop
- Display custom Raksha GRUB theme with Ravana neon background
- Enter live environment with KDE Plasma desktop
- Run Calamares installer with full Raksha branding
- Complete installation to disk
- Boot installed system without USB
- Create user account during installation
- Retain built-in `raksha:raksha` account

### Build System — fix-and-rebuild.sh (v5.2)
- **initrd** generated inside rootfs chroot — live-boot hooks confirmed present
- **live-boot check**: `lsinitramfs` verifies `scripts/live` and `live-premount` in initrd
- **Plymouth**: 27-frame Ravana neon animation, `two-step` module, set as system default
- **Plymouth regenerated** at end of rootfs fixes so initrd contains Raksha theme
- **GRUB**: `grub.cfg` explicitly loads `theme.txt` and `background-16x9.png`
- **SDDM**: `theme.conf` updated to reference `background.png`
- **Calamares**: branding dir `raksha/` matches `settings.conf: branding: raksha`
- **OS identity**: `os-release` symlinked to `/usr/lib/os-release`; `issue`, `issue.net` all Raksha OS 1.0.0
- **NVIDIA/nouveau**: auto-detects kernel modules; removes NVIDIA blacklist if no NVIDIA .ko present
- **Ownership**: `/opt/ash-core` root-owned + world-readable; `/var/lib/ash/` state dirs user-owned
- **Disk space guard**: build aborts if insufficient space
- **Verification**: `verify-rootfs.sh`, `verify-squashfs.sh` validate build before ISO assembly

### Services Enabled (installed system)
- `ash-core.timer` — main cognitive loop
- `ash-heartbeat.timer` — liveness watchdog
- `ash-memory.timer` — memory consolidation
- `ash-dreaming.timer` — background dreaming engine
- `ash-interface.service` — realtime voice + web UI (port 8888)
- `ash-defibrillator.service` — crash recovery
- `ash-whatsapp.service` — WhatsApp gateway
- `ash-whatsapp-bridge.service` — Baileys bridge
- `ash-whatsapp-poller.service` — message poller
- `ash-telegram.service` — Telegram gateway
- `raksha-harness.service` — executive control (port 8890)
- `raksha-dashboard.service` — monitoring UI (port 8889)
- `raksha-firstboot.service` — first-boot onboarding

### Models Embedded (offline)
- `gemma-4-E2B_q4_0-it.gguf` — primary reasoning model
- `NVIDIA-Nemotron3-Nano-4B-Q4_K_M.gguf` — fast inference
- `UI-TARS-2B-SFT-Q4_K_M.gguf` — computer-use / vision
- `UI-TARS-2B-SFT-mmproj-fp16.gguf` — multimodal projection
- `en_US-ryan-high.onnx` — Piper TTS voice
- `en_US-amy-medium.onnx` — Piper TTS voice (alternate)

### Known Issues
- Calamares shows warning dialog at end of installation (cosmetic)
- `raksha-title.png` in Plymouth theme is 301 bytes placeholder
- Firstboot WhatsApp onboarding needs user-facing confirmation flow

---

## v1.0.0-rc — Release Build System
**2026-07-08 23:22 AEST** · commit `e8f1633`

- Complete ISO build system (`fix-and-rebuild.sh`) for `raksha-os-v5.2-amd64.iso`
- Squashfs + initrd pipeline, GRUB/Plymouth/SDDM/Calamares branding
- Refactored agent-loop (Honcho removed), added ash launcher

---

## v0.5.1 — Harness Integration
**2026-07-08 22:38–22:55 AEST** · commits `a31759d` → `ca0f6c7`

### Added
- **`2026-07-08 22:38`** `a31759d` — Raksha Harness executive control layer v0.5.1
  - Capability registry (`POST /capabilities/register`)
  - Request dispatch permission-gated routing (`POST /dispatch`)
  - Append-only audit log at `/var/lib/ash/harness/audit.jsonl`
  - Permission engine (specificity-ordered rules)
  - Aggregate health endpoint `GET /health`
  - Voice controls: `/voice/mute`, `/voice/unmute`, `/voice/restart`
  - Ash restart proxy: `/ash/restart`
  - Runs on port **8890**
- **`2026-07-08 22:39`** `35fb88f` — Synced all production files from live `/opt/ash-core/`
- **`2026-07-08 22:39`** `4fd7bfd` — Added missing build scripts from live system

### Changed
- **`2026-07-08 22:42`** `189f5b3` — Dashboard v2 complete rewrite
  - Removed all Honcho references
  - Added Harness integration: capabilities, audit trail, health
  - Fixed port: 8889 (was 8080, conflicts with llama.cpp)
  - Added voice mute/unmute/restart controls
  - Inline HTML — no external templates
- **`2026-07-08 22:55`** `ca0f6c7` — Removed duplicate dirs, fixed agent-loop Honcho, added ash launcher

### Repository Sync
- `src/gateways/ash-whatsapp-poller.py`
- `src/gateways/telegram-gateway.py`
- `src/gateways/whatsapp-gateway.js`
- `src/gateways/ash-whatsapp-bridge/`
- `src/reflexes/dreaming.py`
- `src/reflexes/defibrillator.sh`
- `src/interface/server.py` (Ash Voice Interface v3, port 8888)
- `scripts/raksha-firstboot.sh`

---

## v0.5.0 — Live Boot ISO
**2026-06-28 07:36 AEST** · commit `dbcfcfc`

- Live boot ISO with KDE Plasma desktop
- First boot initialization sequence (helayidaya)
- Dashboard with FastAPI/WebSocket monitoring
- Auto-login configuration
- NVIDIA driver support

---

## v0.4.0 — Identity, Dreaming Engine & ISO Build v3
**2026-06-26 10:47–11:08 AEST** · commits `b32fe8e`, `99a2486`
**2026-06-27 07:53 AEST** · commit `06e8c4a`

- **`2026-06-26 10:47`** `b32fe8e` — Ash identity update, 3-phase dreaming engine, memory restoration, branding
- **`2026-06-26 11:08`** `99a2486` — Full README with ASCII art, architecture, dreaming engine docs
- **`2026-06-27 07:53`** `06e8c4a` — ISO build v3: firstboot, helayidaya, dashboard, auto-login, NVIDIA

---

## v0.3.0 — WhatsApp, Telegram & Voice Gateway
**2026-06-20 19:47–19:52 AEST** · commits `4bb12ee`, `fda580a`

- **`2026-06-20 19:47`** `4bb12ee` — ISO build system: package manifest, Calamares config, build script
- **`2026-06-20 19:52`** `fda580a` — WhatsApp, Telegram, Voice gateway support added to ISO build

---

## v0.2.0 — Branding & Theme Assets
**2026-06-20 04:20–04:49 AEST** · commits `86219b5`, `cde9e19`, `0562449`, `7db3ff0`

- **`2026-06-20 04:20`** `86219b5` — Initial repo (local only, push deferred)
- **`2026-06-20 04:47`** `cde9e19` — SDDM/GRUB/Plymouth branding bundle + root howto
- **`2026-06-20 04:49`** `0562449` — Real Plymouth frame, default wallpaper, SDDM login theme assets
- **`2026-06-20 19:24`** `7db3ff0` — Full system blueprint + config snapshot

---

## v0.1.0 — Foundation
**2026-06-14 11:39 AEST** · commit `08e9fa3`
**2026-06-15 07:43 AEST** · commit `2bd5ea8`

- **`2026-06-14 11:39`** `08e9fa3` — Raksha OS v1.0: Native Ash autonomy on Bedrock Linux
- **`2026-06-14 14:28–16:08`** — oracle-bootstrap.sh fixes (heredoc syntax, credentials)
- **`2026-06-15 07:43`** `2bd5ea8` — Raksha OS Dashboard: FastAPI/WebSocket monitoring UI
- Initial Ash cognitive core, memory system, voice interface, watchdog
- WhatsApp and Telegram gateways
- Calamares installer configuration
- GRUB/Plymouth/SDDM branding
