# Raksha OS — Full Working System Blueprint
> Auto-generated: 2026-06-20
> Status: Live system functional, ISO build in progress

This document is the **complete reference** of everything that works on the live system, every path, every service, every fix applied. It's the safety net — if everything breaks, this is how to rebuild it.

---

## 1. System Overview

**What:** Sovereign AI agent OS — Ash is the OS's native intelligence, not an app.
**Base:** Bedrock Linux 0.7.31 (Debian 13 Trixie) + Arch stratum + Alpine stratum
**Hardware:** ASUS TUF Dash F15 (i7-12650H, 16GB DDR5, RTX 3050 Ti 4GB)
**Display:** 1920x1080 + 1680x1050 (multi-monitor)

---

## 2. Live System Services (systemd)

### Active Timers (all firing)

| Service | Schedule | Purpose | Status |
|---------|----------|---------|--------|
| ash-core.timer | Every 5 min | Reasoning tick (checks pipe + task queue) | ✅ ACTIVE |
| ash-heartbeat.timer | Every 30 min | System health (CPU/RAM/disk/temp) | ✅ ACTIVE |
| ash-dreaming.timer | Every 2h | Light memory consolidation | ✅ ACTIVE |
| ash-memory.timer | Every 2h + 3am | Deep LLM summarization | ✅ ACTIVE |

### Active Services

| Service | Type | Port | Purpose | Status |
|---------|------|------|---------|--------|
| raksha-cognitive.service | simple | :8080 | llama.cpp Gemma 4 inference | ✅ ACTIVE |
| ash-interface.service | simple | :8888 | Chat + Voice UI gateway | ✅ ACTIVE |
| ash-defibrillator.service | oneshot | — | Root watchdog (Timeshift + reboot) | ✅ ACTIVE |

### Service Definitions

**raksha-cognitive.service** (the one that actually runs llama.cpp):
```
ExecStart=/bedrock/bin/strat debian /opt/raksha/llama.cpp/build/bin/llama-server   -m /opt/raksha/llama.cpp/models/gemma-4-E2B_q4_0-it.gguf   -ngl 99 -c 4096 --port 8080
```

**ash-core.service** (reasoning tick):
```
ExecStart=/usr/local/bin/ash --once
Environment=ASH_HOME=/var/lib/ash
Environment=LLAMA_URL=http://127.0.0.1:8080/v1/chat/completions
```

**ash-interface.service** (messaging gateway):
```
ExecStart=/usr/bin/python3 /opt/ash-core/interface/server.py
Environment=ASH_HOME=/var/lib/ash
```

### Disabled Services (intentionally)

| Service | Reason |
|---------|--------|
| llama-server.service | DUPLICATE — disabled in favor of raksha-cognitive.service |

---

## 3. Memory Architecture (4-Layer + Cloud)

### Layer Map

| Layer | Path | Tech | Retention |
|-------|------|------|-----------|
| **Hot** | `/var/lib/ash/memory/sessions.db` | SQLite + FTS5 (WAL) | Every interaction |
| **Warm** | `/var/lib/ash/memory/MEMORY.md` | Markdown | Running long-term context |
| **Warm** | `/var/lib/ash/memory/USER.md` | Markdown | User profile |
| **Warm** | `/var/lib/ash/memory/SOUL.md` | Markdown | Identity core |
| **Warm** | `/var/lib/ash/identity/SOUL.md` | Markdown | Identity (canonical) |
| **Cold** | `/var/lib/ash/knowledge/` | Markdown + structured | Long-term archive |
| **Subconscious** | `/var/lib/raksha/obsidian/instincts/Vault/` | Obsidian (bidirectional links) | Permanent |
| **Cloud** | Honcho ASH-Vault (Oracle ARM) | PostgreSQL + pgvector | 24/7 survivable |

### Sync Chain (verified working)

```
User input → agent-loop.py → sessions.db (log_session)
                          → Honcho (async subprocess)
                          ↓
sessions.db → dreaming.py (2h) → MEMORY.md (append)
            → memory.py (2h+3am) → deep consolidation
                          ↓
autonomic-pulse.py → Obsidian Vault/Ash_Cortex/Autonomic_State.md
                   → Obsidian Vault/Ash_Cortex/Honcho_Conclusions.md
                          ↓
agent-loop.py ← vault_context() reads Obsidian for system prompt
```

### Sessions DB Schema

```sql
CREATE TABLE sessions (
    id INTEGER PRIMARY KEY,
    timestamp TEXT NOT NULL,
    source TEXT DEFAULT 'user',
    input TEXT,
    response TEXT,
    tools_used TEXT,
    significant INTEGER DEFAULT 0
);
CREATE VIRTUAL TABLE sessions_fts USING fts5(
    input, response, content=sessions, content_rowid=id
);
```

**CRITICAL:** If sessions.db is empty/missing, run:
```python
python3 -c "
import sqlite3, os
db = '/var/lib/ash/memory/sessions.db'
conn = sqlite3.connect(db)
conn.execute('PRAGMA journal_mode=WAL')
conn.execute('CREATE TABLE IF NOT EXISTS sessions (id INTEGER PRIMARY KEY, timestamp TEXT NOT NULL, source TEXT DEFAULT user, input TEXT, response TEXT, tools_used TEXT, significant INTEGER DEFAULT 0)')
conn.execute('CREATE VIRTUAL TABLE IF NOT EXISTS sessions_fts USING fts5(input, response, content=sessions, content_rowid=id)')
conn.commit(); conn.close()
os.chmod(db, 0o664)
"
```

---

## 4. Computer Use System

### Location
`/usr/local/lib/ash/tools/computer_use.py`

### Capabilities (all verified working)

| Capability | Function | How |
|------------|----------|-----|
| Human-like mouse | `move_mouse_human(x, y)` | Bezier curves, ease-in-out |
| Absolute mouse | `move_mouse(x, y)` | Instant teleport |
| Click | `click_at(x, y, button, count)` | At coordinates |
| Double-click | `double_click(x, y)` | |
| Right-click | `right_click(x, y)` | |
| Drag | `drag(x1, y1, x2, y2)` | Mouse down → move → up |
| Type | `type_text(text)` | Via xdotool |
| Type slow | `type_text_slow(text, wpm)` | Human-speed with variation |
| Key combos | `key('ctrl', 'c')` | |
| Hotkeys | `hotkey('ctrl', 'shift', 't')` | |
| Scroll | `scroll(direction, amount)` | |
| Screenshot | `capture_full()` | scrot |
| Window capture | `capture_window(id)` | import |
| Region capture | `capture_region(x, y, w, h)` | import -crop |
| OCR | `ocr_screen(path)` | Tesseract |
| OCR region | `ocr_region(x, y, w, h)` | |
| Element detect | `detect_elements_opencv(path)` | OpenCV contours |
| Find & click | `find_and_click(text)` | OCR → click |
| Window list | `list_windows()` | wmctrl |
| Window focus | `focus_window(id)` | xdotool |
| Window move | `move_window(id, x, y)` | |
| Window resize | `resize_window(id, w, h)` | |

### Dependencies

```
sudo apt install xdotool scrot imagemagick wmctrl tesseract-ocr
pip3 install --break-system-packages opencv-python-headless Pillow pytesseract
```

### Multi-Monitor Support
- Screen size: `get_screen_size()` returns (1920, 1080) primary
- Windows listed with geometry (x, y, w, h) for positioning
- Mouse moves in absolute desktop coordinates

---

## 5. Autonomic Scripts

### Location
`/opt/raksha/bin/`

| Script | Purpose | Called by |
|--------|---------|-----------|
| `autonomic-pulse.py` | Organic stream of consciousness, writes to Obsidian | Manual/cron |
| `awareness-loop.py` | Interactive awareness with LLM reasoning | Manual |
| `executor.py` | Secure command execution gateway | Imported by above |
| `memory-bridge.py` | (empty, placeholder) | — |

### Path Configuration (fixed 2026-06-20)
All scripts use:
- `MEMORY_PATH = Path("/var/lib/ash/memory/MEMORY.md")`
- `OBSIDIAN_VAULT = Path("/var/lib/raksha/obsidian/instincts/Vault")`
- `MEMORY_DIR = Path("/var/lib/ash/memory")`

---

## 6. Messaging Gateway (ash-interface)

### Location
`/opt/ash-core/interface/server.py`

### Port
`:8888` (HTTP + WebSocket)

### Features
- Voice input (Whisper STT)
- TTS output (Piper ryan-high)
- Web UI at http://localhost:8888
- Memory read/write (SOUL, USER, MEMORY)
- Honcho sync (async subprocess)
- Hotkey: Ctrl+Shift+Space

### Configuration
`/etc/raksha/config.yaml` — full biological FHS config

### API Endpoints
- `GET /api/config` — read config.yaml
- `GET /api/memories` — read SOUL/USER/MEMORY
- `GET /api/vault` — read Obsidian vault files
- `POST /api/config` — write config
- `POST /api/memories` — write memory

---

## 7. Inference Engine

### Model
- **Primary:** Gemma 4 E2B Q4_0 IT (`gemma-4-E2B_q4_0-it.gguf`, 3.3GB)
- **Path:** `/opt/raksha/llama.cpp/models/`
- **Server:** llama-server on :8080, `-ngl 99` (full CUDA offload)
- **Context:** 4096 tokens

### Other Models Available
- `UI-TARS-2B-SFT-Q4_K_M.gguf` — for vision/UI understanding
- `UI-TARS-2B-SFT-mmproj-fp16.gguf` — multimodal projector
- `NVIDIA-Nemotron3-Nano-4B-Q4_K_M.gguf` — small fast model

### Deep Brain (cloud fallback)
- NVIDIA Nemotron 3 Ultra via `https://integrate.api.nvidia.com/v1`
- Key in `/var/lib/ash/identity/.env`

---

## 8. Cloud Anchors

### Honcho (24/7 Memory)
- **CLI:** `/usr/local/bin/honcho`
- **Workspace:** `raksha-os`
- **Session:** `ash-primary`
- **Peers:** `pasan` (user), `ash` (self)
- **Local server:** Not running (Oracle ARM via tunnel when active)
- **Tunnel:** `honcho-tunnel.service` (SSH to Oracle, currently disabled)

### Oracle ARM (when configured)
- 4 OCPU, 24GB RAM, Ubuntu
- Tailscale mesh
- Honcho server on :8000
- Cloudflare R2 backups

---

## 9. Graphical / Branding

### Current State (live system)
- **GRUB:** Theme at `/boot/grub/themes/raksha/theme.txt`, distributor = "Raksha OS"
- **Plymouth:** Theme at `/usr/share/plymouth/themes/raksha/`
- **SDDM:** Theme at `/usr/share/sddm/themes/raksha/`
- **Wallpaper:** `/usr/share/backgrounds/raksha/raksha-default.png`
- **Desktop:** KDE Plasma (startplasma-x11)

### Overlay Source (for ISO)
`/opt/raksha-os/overlay/` — contains all branding files to be installed.

---

## 10. First-Boot Hook

### Service
`/etc/systemd/system/raksha-init.service`
`/usr/local/bin/raksha-init.sh`

### What it does (runs once, then never again)
1. Sets hostname (random `raksha-XXXX`)
2. Generates fresh machine-id
3. Creates all memory directories
4. Creates SOUL.md, USER.md, MEMORY.md (if not present)
5. Creates Obsidian vault structure
6. Initializes sessions.db schema
7. Initializes task queue db
8. Sets ownership to raksha
9. Enables all ash-* services
10. Marks `/var/lib/ash/.initialized`

### Condition
Only runs if `/var/lib/ash/.initialized` does NOT exist.

---

## 11. Repository Structure

```
Raksha-OS/
├── VERSION                  # v0.1.0-alpha
├── README.md
├── docs/
│   └── SYSTEM_BLUEPRINT.md  # ← THIS FILE
├── branding/                # Raw asset source (waiting for user files)
├── builds/                  # ISO output
├── config/
│   ├── ash/                 # MEMORY.md, SOUL.md, USER.md
│   └── hook/                # (empty, reserved)
├── overlay/                 # ISO source tree
│   ├── boot/grub/
│   ├── etc/
│   │   ├── default/grub.d/
│   │   ├── profile.d/raksha.sh
│   │   ├── sddm.conf.d/
│   │   ├── skel/
│   │   └── themes/
│   └── usr/share/
│       ├── backgrounds/
│       ├── plymouth/
│       └── sddm/
├── scripts/
│   ├── maintenance/
│   └── setup/               # (empty, reserved for install.sh)
├── src/                     # ash-interface, dashboard, voice
└── systemd/                 # All ash-* units/timers
```

---

## 12. Fixes Applied (2026-06-20)

| Bug | Fix |
|-----|-----|
| llama-server.service crash-looping (port conflict + CUDA init fail) | Disabled it, kept raksha-cognitive.service as sole owner |
| ash-core.service depended on disabled llama-server.service | Changed dependency to raksha-cognitive.service |
| sessions.db empty (no tables created due to Bedrock stratum isolation) | Ran Python schema init from base layer |
| SOUL.md missing from warm memory layer | Copied from identity/ to memory/ |
| /opt/raksha/bin scripts used wrong path `/var/raksha-memory/` | Fixed to `/var/lib/ash/memory/` |
| awareness-loop.py had hardcoded wrong MEMORY_PATH in read_substrate_memory() | Fixed to use module-level MEMORY_PATH |
| executor.py had wrong MEMORY_DIR | Fixed to `/var/lib/ash/memory` |
| Obsidian vault missing Ash_Cortex/ structure | Created with Autonomic_State.md + Honcho_Conclusions.md |
| computer_use.py missing entirely | Built full module with human-like mouse, vision, OCR |

---

## 13. ISO Build Tools (installed)

| Tool | Version | Purpose |
|------|---------|---------|
| calamares | 3.3.14 | GUI installer (like Manjaro/Zorin) |
| xorriso | 1.5.6 | ISO creation |
| mksquashfs | 4.6.1 | Compressed filesystem |
| genisoimage | 1.1.11 | ISO 9660 creation |
| debootstrap | 1.0.141 | Base Debian bootstrap |
| live-build | 20250505 | Live system builder |
| grub-mkrescue | 2.12 | GRUB rescue ISO |

---

## 14. Quick Commands Reference

```bash
# System status
systemctl list-timers --all | grep ash
systemctl status raksha-cognitive.service ash-interface.service

# Test inference
curl -s http://127.0.0.1:8080/v1/models | python3 -m json.tool

# Test computer use
DISPLAY=:0 python3 /usr/local/lib/ash/tools/computer_use.py move 500 300
DISPLAY=:0 python3 /usr/local/lib/ash/tools/computer_use.py capture
DISPLAY=:0 python3 /usr/local/lib/ash/tools/computer_use.py ocr

# Memory search
python3 -c "
import sqlite3
conn = sqlite3.connect('/var/lib/ash/memory/sessions.db')
rows = conn.execute('SELECT input FROM sessions ORDER BY id DESC LIMIT 5').fetchall()
for r in rows: print(r[0][:80])
conn.close()
"

# Honcho sync check
/usr/local/bin/honcho session list -w raksha-os -p pasan

# View logs
journalctl -u ash-core -f
tail -f /var/lib/ash/logs/computer-use.log
```

---

## 15. Safety Notes

1. **Never run both raksha-cognitive AND llama-server** — port 8080 conflict
2. **Always use `strat debian` for sqlite3** — Bedrock stratum isolation breaks direct access
3. **sessions.db ownership must be raksha:raksha** — root-owned breaks agent-loop writes
4. **Dreaming service runs as root** — sessions.db must be writable by root too (or fix the service user)
5. **xdotool needs DISPLAY=:0** — always set env var in scripts
6. **Computer use can click anywhere** — safety rules are in code but not enforced at OS level

---

*This is a living document. Update it when things change. If in doubt, check the live system — this doc should mirror reality.*
