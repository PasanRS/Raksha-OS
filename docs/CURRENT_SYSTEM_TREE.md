# Raksha OS current system tree

Captured: 2026-07-20 UTC  
Updated: 2026-07-24 AEST — Ash live tool interface, WhatsApp route on 8891, and Hermes skill import target.  
Scope: Raksha/Ash operating system architecture, live service layout, repo layout, Bedrock strata, memory locations.  
Excluded: ordinary user software installs, media files, Desktop/Downloads evidence bundles, app caches, package dependency trees, and live identity/session secrets.

## What this system is

Raksha OS is a sovereign AI-native operating system built on Debian 13 / Bedrock Linux, with Ash as the resident intelligence layer. The Linux base provides the body; Bedrock strata provide multiple distro toolchains; systemd is the nervous system; llama.cpp model servers provide local cognition; `/var/lib/ash` and the Obsidian vault provide long-term memory.

The live machine is not just the repo checkout. Important state exists in four places:

- `/opt/raksha-os` — source repo and ISO build system.
- `/opt/ash-core` and `/opt/raksha-dashboard` — deployed runtime components.
- `/var/lib/ash` and `/var/lib/raksha` — memory, logs, skills, identity, gateway state, vault.
- `/etc/systemd/system` — current deployed units, which may drift from repo units.

## Bedrock / base OS layer

```text
/bedrock
├── bin/
│   ├── brl
│   ├── pmm
│   └── strat
├── strata/
│   ├── debian/       # primary Debian/Trixie body; llama.cpp service runs through this stratum
│   ├── arch/         # active shell/tools stratum; some node/openclaw paths live here
│   ├── alpine/       # lightweight auxiliary stratum
│   ├── bedrock/
│   ├── init/
│   ├── local/
│   └── hijacked/
├── cross/            # cross-stratum merged tools, desktop files, fonts, system integrations
├── run/
└── etc/
```

Key Bedrock rule: an interactive shell may see Arch paths, but systemd services run from the init/base view. If a service needs an Arch-installed tool, use a resolved `/bedrock/strata/arch/...` path or `/bedrock/bin/strat <stratum> ...`.

## Source repo

```text
/opt/raksha-os
├── AGENTS.md                         # agent handoff and safety rules
├── README.md                         # product/architecture overview
├── VERSION
├── docs/
│   ├── CURRENT_SYSTEM_TREE.md        # this persistent memory note
│   ├── SYSTEM_BLUEPRINT.md           # earlier full live-system reference
│   ├── STATUS_REPORT.md
│   ├── ISO_PACKAGE_MANIFEST.md
│   ├── ROOT_HOWTO-GRAPHICAL.txt
│   ├── calamares/
│   └── snapshots/
├── systemd/                          # source unit files for Ash/Raksha services and timers
├── src/
│   ├── ash/                          # agent loop, memory consolidation, CLI wrappers
│   ├── dashboard/                    # dashboard source
│   ├── reflexes/                     # heartbeat, dreaming, defibrillator
│   ├── gateways/                     # WhatsApp/Telegram bridge sources
│   ├── harness/                      # executive control layer
│   ├── interface/                    # interface server source
│   ├── chats/
│   └── voice/
├── overlay/                          # ISO filesystem overlay
│   ├── boot/
│   ├── etc/
│   ├── opt/
│   └── usr/
├── config/
│   ├── ash/                          # SOUL/MEMORY/USER templates; may contain sensitive config
│   ├── gateway/
│   ├── hook/
│   └── voice/
├── scripts/
│   ├── build/                        # ISO build and verification scripts
│   ├── bootstrap/
│   ├── maintenance/
│   ├── setup/
│   └── tools/
├── branding/                         # GRUB, Plymouth, SDDM, wallpapers, OS identity
├── obsidian/                         # vault/template material
├── soul/                             # memory archives
├── LOGS/
├── raksha-dashboard/
├── raksha-chat
├── computer_use.py
├── skill_engine.py
└── clean_soul_archive.py
```

Large/generated folders intentionally omitted from this tree: `.git`, `builds`, ISO files, model binaries, dependency folders, and wget logs.

## Deployed runtime tree

```text
/opt
├── ash-core/
│   ├── harness/
│   │   ├── harness.py
│   │   ├── harness_client.py
│   │   └── venv/
│   ├── reflexes/
│   │   ├── dreaming.py
│   │   ├── heartbeat.py
│   │   └── defibrillator.sh
│   ├── gateways/
│   │   ├── whatsapp-gateway.js
│   │   ├── telegram-gateway.py
│   │   ├── ash-whatsapp-poller.py
│   │   ├── ash-whatsapp-bridge/
│   │   └── package.json
│   ├── vision-engine/
│   ├── skills/
│   ├── helayidaya/
│   ├── raksha-firstboot.service
│   └── raksha-firstboot.sh
└── raksha-dashboard/
    ├── main.py
    ├── install.sh
    ├── requirements.txt
    ├── raksha-dashboard.service
    ├── templates/
    └── venv/
```

## Live state / cortex tree

```text
/var/lib
├── ash/
│   ├── identity/                     # canonical identity docs + live identity/session stores
│   │   ├── README.md
│   │   ├── SOUL.md
│   │   ├── MEMORY.md
│   │   ├── IDENTITY.md
│   │   ├── HEARTBEAT.md
│   │   ├── AGENTS.md
│   │   ├── TOOLS.md
│   │   ├── RESTORE.md
│   │   ├── PLUGINS_AND_SKILLS_INVENTORY.md
│   │   ├── whatsapp_auth/            # sensitive; do not dump
│   │   └── whatsapp_baileys/          # sensitive; do not dump
│   ├── memory/
│   │   ├── sessions.db               # hot SQLite/FTS memory
│   │   ├── SOUL.md
│   │   ├── MEMORY.md
│   │   └── USER.md
│   ├── knowledge/                    # cold memory archives and research/build notes
│   ├── logs/
│   │   ├── ash.log
│   │   ├── dashboard.log
│   │   ├── defibrillator.log
│   │   ├── gateway.log
│   │   ├── harness.log
│   │   ├── heartbeat.log
│   │   ├── heartbeat-latest.json
│   │   ├── interface.log
│   │   ├── memory.log
│   │   └── voice.log
│   ├── gateway/                      # sensitive runtime state; permission-limited
│   ├── gateway_working/              # OpenClaw/gateway working tree
│   ├── harness/
│   │   ├── model-router.json         # dashboard-selected active local model: gemma or nemotron
│   │   └── ash-state.json            # shared Ash entity state: AWAKE/SLEEP, active model, memory paths
│   ├── skills/                       # Ash/Raksha runtime skill tree
│   │   ├── .hub/index-cache/         # optional Hermes/OpenClaw skill index cache after import
│   │   ├── .skills_prompt_snapshot.json
│   │   └── <category>/<skill>/SKILL.md
│   ├── tools/
│   ├── tasks/
│   │   └── queue.db
│   ├── creations/
│   └── screenshots/
└── raksha/
    └── obsidian/
        └── instincts/
            └── Vault/
                └── Ash_Cortex/       # subconscious / Obsidian-backed memory target
```

Permission-limited or sensitive subtrees should be summarized by path only, not recursively dumped.

## User-scope Raksha config

```text
/home/raksha
├── .raksha/
│   ├── config.yaml                   # cognitive YAML config
│   ├── gateway.json                  # OpenClaw/gateway override
│   ├── gateway.json.last-good
│   ├── gateway.json.bak
│   ├── desktop.json
│   ├── models.json
│   ├── logs/
│   ├── gateway-state/                # sensitive; permission-limited
│   ├── node/
│   │   └── node_modules/openclaw/
│   └── raksha-agent/
├── .hermes/                          # Hermes/OpenClaw user runtime and memories
│   └── skills/                        # root Hermes skill source; copy contents only, not whole .hermes
├── llama.cpp/
│   ├── build/bin/llama-server
│   └── models/
├── ash-interface/
│   ├── server.py
│   ├── static/
│   └── ash-interface.service
├── raksha-vocie/                     # current voice daemon path name on disk
└── Raksha-OS/
```

Do not treat generic user installs as Raksha OS core unless a service or config points to them.

## Current deployed systemd units

Current deployed units exist in `/etc/systemd/system`. Status could not be queried from the sandboxed agent session, but unit definitions were readable except for a few permission-limited files.

```text
/etc/systemd/system
├── raksha-cognitive.service          # llama.cpp Gemma server, port 8080
├── raksha-nemotron.service           # secondary Nemotron server, port 8081
├── raksha-dashboard.service          # dashboard, expected port 8889; file permission-limited
├── raksha-harness.service            # executive control layer, expected port 8890
├── raksha-gateway.service            # OpenClaw gateway, port 8888 loopback
├── raksha-defibrillator.service      # out-of-band watchdog
├── raksha-firstboot.service          # permission-limited
├── raksha-first-boot.service         # first boot script path
├── raksha-setup.service              # first boot setup wizard
├── ash-core.service                  # reasoning tick
├── ash-memory.service                # memory consolidation
├── ash-heartbeat.service             # heartbeat reflex
├── ash-dreaming.service              # dreaming reflex
├── ash-defibrillator.service         # Ash reflex watchdog
├── ash-interface.service             # chat + voice API gateway, port 8891
├── ash-voice.service                 # Whisper/Piper voice daemon
├── ash-whatsapp.service
├── ash-whatsapp-bridge.service
├── ash-whatsapp-poller.service
└── ash-telegram.service
```

Important deployed unit details observed:

| Unit | Current deployed target |
| --- | --- |
| `raksha-cognitive.service` | `/bedrock/bin/strat debian /opt/raksha/llama.cpp/build/bin/llama-server ... --port 8080`, deployed context `-c 131072` |
| `raksha-nemotron.service` | `/usr/local/bin/llama-server ... NVIDIA-Nemotron3-Nano-4B-Q4_K_M.gguf ... --port 8081` |
| `raksha-dashboard.service` | repo expects `/opt/raksha-dashboard/venv/bin/python -m uvicorn main:app --port 8889` |
| `raksha-harness.service` | `/opt/ash-core/harness/venv/bin/python /opt/ash-core/harness/harness.py` |
| `raksha-gateway.service` | deployed uses `/home/raksha/.raksha/node/node_modules/openclaw/openclaw.mjs ... --port 8888 --bind loopback`; repo version points to `/bedrock/strata/arch/root/.hermes/...` |
| `ash-interface.service` | deployed uses `/opt/ash-core/interface/server.py`; repo version expects `/opt/ash-core/voice/server.py`; current dedicated port is `8891` |
| `ash-voice.service` | deployed uses `/opt/ash-core/voice/venv/bin/python -u raksha-voice.py`; repo version expects `/opt/ash-core/voice/server.py` |
| `ash-whatsapp*.service`, `ash-telegram.service` | deployed as root under `/opt/ash-core/gateways`; repo versions mostly run as `raksha` |

This drift matters. Before modifying service behavior, compare `/etc/systemd/system/*.service` against `/opt/raksha-os/systemd/*.service` and decide whether the repo or live system is authoritative for that change.

## Ports / service map

```text
8080  raksha-cognitive.service   llama.cpp primary local mind
8081  raksha-nemotron.service    llama.cpp secondary model
8888  raksha-gateway.service     OpenClaw/Raksha Control gateway, loopback; enabled at boot
8889  raksha-dashboard.service   FastAPI/Uvicorn dashboard
8890  raksha-harness.service     executive control layer
8891  ash-interface.service      Python Ash chat/voice API and controlled live tool layer
```

As of 2026-07-24 AEST, `ash-interface.service` has a dedicated API port on
`8891`. Port `8888` remains the Raksha Control/OpenClaw gateway port. WhatsApp,
Telegram, and poller gateway code should call `http://localhost:8891/api/chat-stream`
for Ash's direct memory/session/tool path.

Do not add Ash Cortex path keys such as `agentsPath`, `identityPath`, or `vaultPath` under `/etc/raksha/gateway.json` → `gateway`; OpenClaw rejects those unsupported keys with exit status 78 and 8888 goes down. Put Ash Cortex mapping in the Ash memory processors instead.

Current 8888 direction: keep the OpenClaw Control UI shell, but treat it as
Raksha Control. Use supported OpenClaw config keys only:

- `gateway.controlUi.root`: points at a Raksha-owned copy of the control UI assets, currently `/home/raksha/.raksha/raksha-control-ui`.
- `ui.assistant.name/avatar`: visible Raksha/Ash branding.
- `agents.defaults.workspace` and `agents.list[].workspace`: point the `main` agent at `/var/lib/raksha/obsidian/instincts/Vault/Ash_Cortex`.
- `agents.defaults.memorySearch.extraPaths`: indexes `/var/lib/ash/memory` plus Ash Cortex.
- `plugins.entries.memory-core.config.dreaming.enabled`: keeps OpenClaw's managed dreaming UI/cron layer enabled.

As of 2026-07-20 UTC, the 8888 gateway config has explicit long-context
settings so OpenClaw does not silently fall back to its smaller defaults:

- `models.providers.local-ash.models[].contextWindow/contextTokens`: Gemma is declared as `131072`.
- `models.providers.deep-brain.models[].contextWindow/contextTokens`: Nemotron is declared as `1048576`.
- `agents.defaults.bootstrapMaxChars`: `1000000`.
- `agents.defaults.bootstrapTotalMaxChars`: `1000000`.
- `agents.defaults.contextLimits.memoryGetMaxChars`: `250000` — OpenClaw schema maximum.
- `agents.defaults.contextLimits.memoryGetDefaultLines`: `5000` — OpenClaw schema maximum.
- `agents.defaults.contextLimits.toolResultMaxChars`: `1000000` — accepted explicit maximum, though the effective live cap is still model-context dependent.
- `agents.defaults.contextLimits.postCompactionMaxChars`: `50000` — OpenClaw schema maximum.
- `agents.defaults.startupContext`: enabled for `new` and `reset`, with schema-maximum `dailyMemoryDays=14`, `maxFileBytes=65536`, `maxFileChars=10000`, and `maxTotalChars=50000`.
- `memory.qmd.limits.maxResults/maxSnippetChars/maxInjectedChars/timeoutMs`: raised for long-context retrieval when QMD is used.

Changing `gateway.controlUi.root` requires a full gateway process restart. Earlier deployed units used `Restart=on-failure`, so OpenClaw's clean SIGUSR1 restart exit could leave `raksha-gateway.service` inactive until manually started. As of 2026-07-20 UTC, the repo unit uses `Restart=always` and the live machine has a systemd drop-in at `/etc/systemd/system/raksha-gateway.service.d/restart.conf` setting `Restart=always`.

Current WhatsApp routing direction: prefer the Ash interface stream when it is available:

```text
WhatsApp -> ash-whatsapp.service -> http://localhost:8891/api/chat-stream
```

If that route is unavailable, `src/gateways/whatsapp-gateway.js` falls back to
direct Gemma on `8080/v1/chat/completions` with real Ash identity/memory files
injected. The fallback is useful for resilience but does not provide the full
`ash-interface` session DB, memory write-back behavior, or controlled live tool
layer.

The dedicated-port fix is implemented in the repo. The WhatsApp gateway
must send JSON requests with `Content-Length`; otherwise the Python interface can
parse an empty body and return HTTP 400. On 2026-07-24 AEST, WhatsApp verified
live tool calls for `ash-whatsapp.service`, `ash-heartbeat.timer`, and
`/var/lib/ash` inventory.

## Hermes / Ash skills import

Hermes root runtime contains many useful skills, but `/root/.hermes` also contains secrets, auth state, large databases, sessions, and caches. Do not copy the whole directory into Ash.

Copy only the skill tree into Ash's local runtime skill directory:

```text
source: /root/.hermes/skills/
target: /var/lib/ash/skills/
```

Optional index metadata:

```text
/root/.hermes/.skills_prompt_snapshot.json
/root/.hermes/skills/.hub/index-cache/
```

After copying, normalize ownership to `raksha:raksha` so Ash/Raksha runtime components can read the skill files.

## Shared Ash entity state

As of 2026-07-20 UTC, Ash has one shared entity-state file:

```text
/var/lib/ash/harness/ash-state.json
```

This file is published by `ash-interface.service` and read by `raksha-harness.service` and status consumers. It is the integration seam that makes the evolved services behave as one Ash entity instead of isolated components.

Current contract:

- `state`: `AWAKE` or `SLEEP`.
- `audio_muted`, `is_speaking`: live interface/voice state.
- `active_model_id`, `active_model`, `active_model_context`: current local mind selected through the model router.
- `memory`: canonical sessions DB, warm memory, soul, user profile, and Obsidian vault paths.
- `updated_at`, `reason`: last writer event.

`ash-interface.service` now exposes explicit state APIs:

- `GET /api/status` — returns live service status plus `entity_state`.
- `POST /api/wake` — idempotently sets Ash `AWAKE`; it does not toggle back to sleep.
- `POST /api/sleep` — explicitly sets Ash `SLEEP`.
- `POST /api/state` with `{"state":"AWAKE"}` or `{"state":"SLEEP"}` — explicit control.

`ash-interface.service` self-registers with the harness as capability `ash-interface` with actions `status`, `wake`, `sleep`, `set_state`, `chat`, `listen`, `speak`, `mute`, `unmute`, `interrupt`, `tool.list`, `tool.run`, `inventory`, `skills`, `service_status`, `port_status`, `web_search`, and `enqueue_task`.

`raksha-harness.service` includes this shared Ash state in `GET /health` and `GET /status`.

## Local model router

As of 2026-07-20 UTC, the dashboard on port `8889` exposes both local llama.cpp servers:

| ID | Service | Port | Model file | Context window |
| --- | --- | ---: | --- | ---: |
| `gemma` | `raksha-cognitive.service` | 8080 | `gemma-4-E2B_q4_0-it.gguf` | 131072 |
| `nemotron` | `raksha-nemotron.service` | 8081 | `NVIDIA-Nemotron3-Nano-4B-Q4_K_M.gguf` | 1048576 |

Runtime verification on 2026-07-20 UTC:

- GGUF metadata reports Gemma max context `131072` and Nemotron max context `1048576`.
- Gemma is deployed and serving at `n_ctx: 131072`.
- Nemotron was deployed at its model-declared max `-c 1048576 -np 1`; it may report healthy after long startup but is memory-heavy on the 16GB machine and can return `503 Loading model` or restart during checks. Keep Gemma active for reliable Ash operation unless actively testing/tuning Nemotron.
- 2026-07-20 UTC 8888 context fix: port `8080` had been occupied by an orphaned `/opt/raksha/llama.cpp/build/bin/llama-server ... -c 4096 --port 8080 --host 127.0.0.1` process with parent PID 1, while `raksha-cognitive.service` was crash-looping because it could not bind the port. That orphan caused OpenClaw on `8888` to receive llama.cpp errors like `request (...) exceeds the available context size (4096 tokens)`. The orphan process was terminated and systemd restarted `raksha-cognitive.service`; journal then confirmed all Gemma slots loaded with `n_ctx = 131072`.
- 2026-07-20 UTC Nemotron verification: 8081 `/props` reports `default_generation_settings.n_ctx = 1048576` and the journal confirms `slot ... n_ctx = 1048576`. A 8888 failure against `deep-brain/nemotron` with `Pattern must start with '^' and end with '$'` was not a context-window problem; it was OpenClaw sending an incompatible tool schema to llama.cpp/Nemotron. The gateway and live model catalogs now declare Nemotron as `api: "openai-completions"`, `contextWindow/contextTokens=1048576`, `reasoning=true`, `maxTokens=65536`, and compat `requiresStringContent: true`, `supportsTools: false`. Do not disable thinking globally; Nemotron should keep thinking enabled unless the user explicitly asks otherwise.

The selected dashboard model is stored in `/var/lib/ash/harness/model-router.json`.

Dashboard API:

- `GET /api/models` — probe both local models and report active model/context window.
- `POST /api/models/active` with `{"model":"gemma"}` or `{"model":"nemotron"}` — switch dashboard active model state.

As of 2026-07-20 UTC, these consumers read `/var/lib/ash/harness/model-router.json` at call time:

- dashboard `/opt/raksha-dashboard/main.py`
- live interface `/opt/ash-core/interface/server.py`
- live Ash core `/usr/local/lib/ash/agent-loop.py`
- live memory consolidator `/usr/local/lib/ash/memory-consolidate.py`
- repo interface `src/interface/server.py`
- repo Ash core `src/ash/agent-loop.py`
- repo memory consolidator `src/ash/memory-consolidate.py`
- repo terminal chat copies `src/chats/raksha-chat`, `src/chats/raksha-chat-legacy`, and `scripts/raksha-chat`

Switching active model on the dashboard now affects the next local LLM call from the patched Python consumers without restarting those consumers, except for long-running processes that must load patched code once after deployment.

Current reliable default: leave `model-router.json` active model as `gemma` so Ash remains responsive while Nemotron max-context startup/tuning is investigated.

On 2026-07-24 AEST, the duplicate `llama-server.service` unit was disabled and
inactive, and `raksha-nemotron.service` was disabled/inactive to avoid freezing
the 16GB laptop. Gemma should continue through `raksha-cognitive.service` on
port `8080`.

### 2026-07-30 Ash context and responder repair

- `llama-server.service` had been enabled again with `-c 4096` and was blocking
  the canonical model. It was stopped and disabled; `raksha-cognitive.service`
  now owns `127.0.0.1:8080` and live `/props` reports `n_ctx = 131072` with no
  output-token ceiling (`max_tokens = -1`).
- `/opt/ash-core/interface/server.py` now keeps a 24-turn conversational
  working set, retrieves older session memories by relevance, keeps local
  thinking explicitly enabled, and records reasoning/visible stream telemetry.
  Tool evidence passes through the model and Ash Cortex instead of returning
  canned chat text.
- WhatsApp transcript continuity is canonical in `sessions.db`; gateway-supplied
  duplicate transcripts are ignored by the interface.
- `ash-whatsapp.service` remains the selected responder. The
  `ash-whatsapp-bridge.service` and `ash-whatsapp-poller.service` boot links are
  disabled. Their files and already-running root-owned processes are retained
  pending Pasan's explicit deletion approval and an interactive root stop.
- The long-task repair, Debian-stratum repair, post-install, and ISO enablement
  sources now select `ash-whatsapp.service` and no longer re-enable the
  bridge/poller pair. `ash-core.service` now wants
  `raksha-cognitive.service`, preventing the old 4K model unit from returning as
  a dependency.

### 2026-07-31 canonical authority integration prepared

Status: source and installer are complete and dry-run verified; the live
machine is unchanged until the root bootstrap command is run.

- The canonical configuration now defines `ash-native-executor.service` on
  loopback port `8892` as Ash's root-capable native authority broker.
- `/var/lib/ash/harness/permissions.json` is rendered deterministically from
  `authority.permissions` as unrestricted `*/*`, no approval, scoped to the
  authenticated `ash` requester.
- `/var/lib/ash/harness/authority.token` authenticates interface-to-Harness and
  Harness-to-executor dispatch. It is generated only when absent and is never
  stored in the source configuration.
- The interface exposes `native_action` alongside its existing tools. Gemma's
  OpenAI-compatible tool calls are executed through the Harness, raw structured
  evidence is returned to the model, and final language still passes through
  Ash identity, memory and Cortex.
- `ash-defibrillator.service` owns ordinary cognition restart and verification.
  `raksha-defibrillator.service` is a separate sentry-only out-of-band layer;
  its stale `/var/raksha-memory` paths are replaced with `/var/lib/ash`, and
  automatic Timeshift/reboot defaults to disabled.
- `scripts/config/bootstrap-raksha-config.sh --integrate-runtime --activate`
  backs up every touched file, deploys the runtime wiring, restarts only the
  integrated services, checks ports `8890`, `8891`, and `8892`, and verifies a
  non-mutating native dispatch returns effective UID 0.
- An alternate-root dry run passed configuration validation, 34-capability
  rendering, token preservation, deterministic reinstall, backup restoration
  coverage, Python/shell syntax checks, systemd unit verification, live Gemma
  tool-schema selection, and model-tool-evidence-final-answer flow.

## Persistent memory practice for future sessions

Use this file as the current system tree memory. When materially changing the architecture:

1. Update this file.
2. Update `/home/raksha/.agents/skills/raksha-os/SKILL.md` only if the rule is global and stable.
3. Keep volatile status out of the skill file; put dated observations here or in a dated doc under `docs/`.
4. Do not paste secrets, chat identities, private keys, live session databases, or raw `.env` values into memory docs.
