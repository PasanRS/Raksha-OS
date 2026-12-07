/* Raksha OS 5.2 Flagship Site — Interactive Terminal, Install Matrix, Boot Viewer & Architecture Inspector */

const RAKSHA_SIGIL = [
  "⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⢿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿",
  "⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡏⠀⢻⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿",
  "⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠿⠿⠛⠛⠛⠀⣚⠈⠛⠛⠛⠿⠿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿",
  "⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡿⠟⣋⣡⣤⣶⣾⣿⣿⠁⣾⣿⣧⠘⣿⣿⣶⣶⣤⣌⡙⠻⢿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿",
  "⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⡿⢛⣡⣴⣿⡛⣿⣿⣿⣿⣿⣿⠟⢋⡀⣿⣆⢹⣿⣿⣿⣿⣿⣿⣿⣦⣌⠛⢿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿",
  "⣿⣿⣿⣿⣿⣿⣿⣿⡿⢋⣴⣿⣿⣿⣿⣧⡈⢻⡿⠟⢋⣤⣶⣿⠀⣿⣿⡄⢻⣿⣿⣿⣿⣿⣿⣿⣿⣿⣦⡙⢿⣿⣿⣿⣿⣿⣿⣿⣿⣿",
  "⣿⣿⣿⣿⣿⣿⡿⢋⣴⣿⣿⣿⣿⢿⣿⣿⣷⣄⣴⣾⢿⣿⣿⡇⠀⣿⣿⣷⠈⢿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣦⡙⢿⣿⣿⣿⣿⣿⣿⣿",
  "⣿⣿⣿⣿⣿⡿⢡⣿⣿⣿⣿⡿⠃⣾⣿⣿⡿⣿⣿⣿⡆⠻⡿⠀⢰⣦⠈⠙⠷⠋⠀⠀⠀⠈⢻⠟⠉⣠⣶⣿⣿⣷⡌⢿⣿⣿⣿⣿⣿⣿",
  "⡿⠿⠿⠿⠟⠑⠛⠛⠛⠛⠛⢿⠀⢿⣿⣿⠇⣿⣿⣿⠃⢰⠇⠀⢸⣿⡇⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⡿⠿⠿⠿⠿⠿⠄⠿⠿⠿⠿⠿⣿",
  "⣿⣷⣦⣙⠁⢿⣿⣿⣿⣿⣿⣿⠀⠘⢿⣿⠀⢿⣿⠏⠀⣿⣤⣤⡼⠛⢀⣠⡶⠶⢶⡄⠀⢀⣴⣄⠀⠻⢶⣶⣶⣶⣶⣷⠐⢛⣠⣴⣿⣿",
  "⣿⣿⣿⡏⣰⣦⣉⠻⢿⣿⣿⣿⣧⣀⠀⠉⠀⠈⢁⠔⣈⠻⡟⢋⡙⣿⡟⣡⣶⣶⡀⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠿⢋⣡⣆⢹⣿⣿⣿⣿",
  "⣿⣿⣿⡇⣿⣿⣿⣿⣦⣍⠻⢿⣿⣿⣿⡇⠀⢸⣿⣾⣿⡇⢠⣿⣿⡌⣸⣿⣿⡿⢠⣿⣿⣿⣿⣿⣿⣿⠟⢋⣠⣶⣿⣿⣿⢸⣿⣿⣿⣿",
  "⣿⣿⣿⡇⣿⣿⣿⣿⣿⣿⣿⣦⣍⡻⢿⡇⠀⣼⣿⣿⣿⣇⣾⣿⡿⠷⠿⢿⣿⠃⣼⣿⣿⣿⡿⠟⢉⣤⣾⣿⣿⣿⣿⣿⣿⢸⣿⣿⣿⣿",
  "⣿⣿⣿⡇⢻⣿⣿⣿⣿⣿⣿⣿⣿⣿⣾⣇⣠⣿⣿⣿⣿⠛⣿⣿⣶⠟⣣⣾⠃⢰⣿⣿⡟⢉⣤⣾⣿⣿⣿⣿⣿⣿⣿⣿⡟⢸⣿⣿⣿⣿",
  "⣿⣿⣿⣿⠘⣿⣿⣿⣿⣿⣿⣿⣿⠛⠛⠋⠉⠉⠉⢻⡏⢸⣿⣿⣅⣈⠉⠁⠀⠾⢿⣿⣧⠈⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠃⣿⣿⣿⣿⣿",
  "⣿⣿⣿⣿⣧⢹⣿⣿⣿⣿⣿⣿⣯⣄⠀⠀⠀⠀⠀⣾⣧⡀⠙⠿⣿⠏⠀⠀⣴⠀⢠⣿⣿⣇⠸⣿⣿⣿⣿⣿⣿⣿⣿⠏⣼⣿⣿⣿⣿⣿",
  "⣿⣿⣿⣿⣿⣧⠹⣿⣿⣿⣿⣿⣿⣿⣷⡀⠀⠀⣼⣿⣿⣿⣿⠞⠁⠀⠀⢰⠏⢠⣿⠿⣿⣿⡄⢹⣿⣿⣿⣿⣿⣿⠏⣼⣿⣿⣿⣿⣿⣿",
  "⣿⣿⣿⣿⣿⣿⣷⡙⢿⣿⣿⣿⣿⢇⣿⡇⠀⣼⣿⣿⣿⣿⡁⠀⠀⠀⢠⡿⢀⣿⣿⣶⣶⣄⢱⠀⢿⣿⣿⣿⡿⢃⣼⣿⣿⣿⣿⣿⣿⣿",
  "⣿⣿⣿⣿⣿⣿⣿⣿⣦⡙⢿⣿⡏⣼⣿⣇⠈⠻⠿⣿⡿⠛⢿⣦⡀⢀⣾⡇⢸⣿⠿⣿⣟⣋⣼⣇⠈⣿⡿⢋⣴⣿⣿⣿⣿⣿⣿⣿⣿⣿",
  "⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣦⡉⠰⣿⣿⡿⢛⣶⣾⣶⣶⣶⣶⣿⣿⣾⣿⣇⢉⣡⣴⣿⣏⠻⢿⡿⠆⠈⣴⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿",
  "⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠁⣶⠆⣉⡐⠻⢿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠿⠟⢛⣠⣄⠲⠀⢹⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿",
  "⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⠃⢈⣥⣾⣿⣿⣷⣶⣤⣬⣉⣉⣉⣙⣛⣋⣉⣉⣉⣥⣤⣶⣾⣿⣿⣿⣿⣦⣄⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿",
  "⣿⣿⣿⣿⣿⣿⣿⣿⣿⣯⣴⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿"
].join("\n");

// ── 1. Interactive Terminal Simulator ───────────────────────────────────────
const termOutput = document.getElementById("terminal-output");
const termForm = document.getElementById("terminal-form");
const termInput = document.getElementById("terminal-input");
const termReset = document.getElementById("term-reset");

function escapeHtml(s) {
  return s.replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));
}

function renderRakshafetch() {
  return `
<div class="t-cmd"><span class="t-cyan">raksha@sovereign</span>:<span class="t-amber">~</span>$ rakshafetch</div>
<div class="fetch-grid">
  <div class="fetch-sigil">${RAKSHA_SIGIL}</div>
  <div class="fetch-info"><b>OS:</b> Raksha OS 5.2 (Sovereign Core) x86_64
<b>Base:</b> Debian 13 (Trixie) + systemd
<b>DE / WM:</b> KDE Plasma 6.3 / KWin
<b>Boot:</b> GRUB + 27-Frame Plymouth + SDDM
<b>Mind:</b> gemma-4-E2B (127.0.0.1:8080)
<b>Harness:</b> Executive Layer (127.0.0.1:8890)
<b>Dashboard:</b> Telemetry UI (127.0.0.1:8889)
<b>Memory:</b> SQLite FTS5 (/var/lib/ash)
<b>Watchdog:</b> Native Sentry (active)
<b>Gateways:</b> Fail-closed (opt-in only)
<b>Motto:</b> <span class="t-cyan">AWARENESS, NOT PERMISSION.</span></div>
</div>`;
}

const COMMANDS = {
  rakshafetch: renderRakshafetch,
  "ash-status": () => `
<div class="t-cmd"><span class="t-cyan">raksha@sovereign</span>:<span class="t-amber">~</span>$ ash-status</div>
<span class="t-cyan">╔══════════════════════════════════════════╗
║          ASH — RAKSHA OS STATUS          ║
╚══════════════════════════════════════════╝</span>

── Services ──────────────────────────────
  <span class="t-ok">✓</span> raksha-cognitive.service    active (127.0.0.1:8080)
  <span class="t-ok">✓</span> raksha-harness.service      active (127.0.0.1:8890)
  <span class="t-ok">✓</span> raksha-dashboard.service    active (127.0.0.1:8889)
  <span class="t-ok">✓</span> ash-interface.service       active (127.0.0.1:8891)
  <span class="t-ok">✓</span> sentry-watchdog.service     active (host + firewall)
  <span class="t-ok">✓</span> ash-heartbeat.timer         active (waiting)
  <span class="t-ok">✓</span> ash-dreaming.timer          active (consolidation)

── Mind (Gemma 4 E2B) ────────────────────
  {"status":"ok","model":"gemma-4-E2B_q4_0-it.gguf","bind":"127.0.0.1"}

── External Gateways ─────────────────────
  <span class="t-amber">●</span> WhatsApp / Telegram         disabled (fail-closed by default)`,

  "systemctl status raksha-ash.target": () => `
<div class="t-cmd"><span class="t-cyan">raksha@sovereign</span>:<span class="t-amber">~</span>$ systemctl status raksha-ash.target</div>
<span class="t-ok">●</span> raksha-ash.target - Raksha OS Cognitive Runtime Target
     Loaded: loaded (/etc/systemd/system/raksha-ash.target; enabled)
     Active: <span class="t-ok">active</span> since boot
       Docs: https://github.com/PasanRS/Raksha-OS
      Wants: raksha-cognitive.service raksha-harness.service
             raksha-dashboard.service ash-interface.service
             ash-heartbeat.timer ash-dreaming.timer ash-memory.timer`,

  "sentry status": () => `
<div class="t-cmd"><span class="t-cyan">raksha@sovereign</span>:<span class="t-amber">~</span>$ sentry status</div>
<span class="t-cyan">[sentry-watchdog]</span> Host &amp; Firewall Integrity Monitor (adapted from Sentry V2)
  Unit:      <span class="t-ok">active (running)</span>  /usr/lib/raksha/sentry/watchdog.sh
  Baseline:  /opt/sentry/.baseline  <span class="t-ok">verified</span>
  Sockets:   loopback-only AI ports (8080, 8889, 8890, 8891)
  External:  0 unauthorized listening services detected`,

  "ash who are you?": () => `
<div class="t-cmd"><span class="t-cyan">raksha@sovereign</span>:<span class="t-amber">~</span>$ ash "who are you?"</div>
<span class="t-amber">[Ash 🜂 • local gemma-4-E2B @ 127.0.0.1:8080]</span>
I am Ash — the native cognitive layer of Raksha OS.
I run locally on your machine with filesystem-backed SQLite FTS5 memory,
coordinated by the Raksha Harness under your explicit configuration.
Awareness, not permission.`,

  help: () => `
<div class="t-cmd"><span class="t-cyan">raksha@sovereign</span>:<span class="t-amber">~</span>$ help</div>
Available simulated commands:
  <span class="t-cyan">rakshafetch</span>                         Display Raksha braille sigil &amp; system telemetry
  <span class="t-cyan">ash-status</span>                          Check Ash services, local Gemma 4 &amp; gateways
  <span class="t-cyan">systemctl status raksha-ash.target</span>  Inspect systemd cognitive target
  <span class="t-cyan">sentry status</span>                       Check native Sentry security watchdog
  <span class="t-cyan">ash who are you?</span>                    Query local Ash cognitive runtime
  <span class="t-cyan">clear</span>                               Clear terminal screen`
};

function runTerminalCmd(raw) {
  const cmd = raw.trim();
  if (!cmd) return;
  if (cmd === "clear") {
    termOutput.innerHTML = "";
    return;
  }
  const lower = cmd.toLowerCase();
  let html;
  if (COMMANDS[lower]) {
    html = COMMANDS[lower]();
  } else if (lower.startsWith("ash ")) {
    html = COMMANDS["ash who are you?"]();
  } else {
    html = `<div class="t-cmd"><span class="t-cyan">raksha@sovereign</span>:<span class="t-amber">~</span>$ ${escapeHtml(cmd)}</div><span class="t-dim">bash: ${escapeHtml(cmd.split(" ")[0])}: demo shell — type 'help' or click a command chip above.</span>`;
  }
  termOutput.innerHTML = html.trim();
  termOutput.scrollTop = 0;

  document.querySelectorAll(".terminal-presets .chip").forEach((btn) => {
    btn.classList.toggle("active", btn.dataset.cmd === lower);
  });
}

document.querySelectorAll(".terminal-presets .chip").forEach((btn) => {
  btn.addEventListener("click", () => runTerminalCmd(btn.dataset.cmd));
});

termForm.addEventListener("submit", (e) => {
  e.preventDefault();
  runTerminalCmd(termInput.value);
  termInput.value = "";
});

termReset.addEventListener("click", () => runTerminalCmd("rakshafetch"));
runTerminalCmd("rakshafetch");

// ── 2. Interactive Install Matrix ───────────────────────────────────────────
const INSTALL_DATA = {
  "win-nousb": {
    title: "Windows — Zero-USB Direct One-Time UEFI NetInstaller",
    desc: "Run in an Administrator PowerShell window. Downloads the SHA-256-verified Debian 13 + Raksha-branded Graphical NetInstaller with full Wi-Fi/Ethernet firmware and sets a safe one-time UEFI BootNext entry — no USB stick or Rufus needed.",
    specs: [
      ["Download", "~570 MB (w/ Wi-Fi firmware)"],
      ["USB Required", "None"],
      ["Secure Boot", "Supported (MS-signed Shim)"],
      ["Windows Boot", "Untouched (one-time BootNext)"]
    ],
    commands: [
      {
        label: "Administrator PowerShell (One-Liner)",
        code: "irm https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/netboot/install-from-windows-nousb.ps1 | iex"
      },
      {
        label: "Undo / Clean Up Anytime from Windows",
        code: "$env:RAKSHA_CLEANUP='1'; irm https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/netboot/install-from-windows-nousb.ps1 | iex"
      }
    ],
    notes: [
      ["BitLocker & Secure Boot Safe", "Uses your EFI partition (if >= 650 MB free) or asks confirmation to create a tiny removable 768 MB FAT32 staging partition."],
      ["Dual-Boot Preserved", "Interactive partitioning + os-prober enabled so your existing Windows installation stays bootable alongside Raksha OS."],
      ["Full Wi-Fi Firmware Bundled", "Pre-loads Intel, Realtek, MediaTek, Qualcomm, and Broadcom firmware before network setup starts."]
    ]
  },
  "win-usb": {
    title: "Windows — Bootable NetInstaller USB (Zero Rufus Required)",
    desc: "Plug in any FAT32 USB stick (>= 1 GB) and build a Microsoft UEFI Secure-Boot signed Raksha Graphical NetInstaller USB directly from PowerShell or built-in curl.exe.",
    specs: [
      ["Download", "~570 MB (w/ Wi-Fi firmware)"],
      ["USB Size", ">= 1 GB FAT32"],
      ["3rd-Party Tools", "None (no Rufus/Etcher)"],
      ["Safety", "Refuses C: & internal disks"]
    ],
    commands: [
      {
        label: "PowerShell One-Liner",
        code: "irm https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/netboot/make-raksha-netusb.ps1 | iex"
      },
      {
        label: "Or via Windows Built-In curl.exe",
        code: "curl.exe -fsSL https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/netboot/make-raksha-netusb.ps1 -o make-raksha-netusb.ps1 && powershell -ExecutionPolicy Bypass -File make-raksha-netusb.ps1"
      }
    ],
    notes: [
      ["No Wipe on FAT32", "If your USB is already formatted FAT32, Raksha adds its boot files cleanly without erasing existing files or needing Admin."],
      ["SHA-256 Verified", "Every Debian kernel, initrd, EFI bootloader, and firmware bundle is verified against official deb.debian.org checksums."],
      ["Linux / macOS Too", "curl -fsSL https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/netboot/make-raksha-netusb.sh | bash -s -- /mnt/usb"]
    ]
  },
  "linux-curl": {
    title: "Linux — Seamless Auto-Detect Online Installer (curl)",
    desc: "Auto-detects your host: converts native Debian 13 (Trixie) into full Raksha OS 5.2, or installs the universal Raksha Cognitive & Identity Layer cleanly on Ubuntu, Arch, Fedora, Kali, openSUSE, or Alpine.",
    specs: [
      ["Debian 13", "Full OS Conversion"],
      ["Other Linux", "Universal Ash + Sentry Layer"],
      ["Dry-Run", "Supported (--dry-run)"],
      ["Terminal Sigil", "Auto-configured on Bash & Zsh"]
    ],
    commands: [
      {
        label: "Auto-Detect Seamless Install",
        code: "curl -fsSL https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/install.sh | sudo bash"
      },
      {
        label: "Non-Mutating Dry-Run Preview",
        code: "curl -fsSL https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/install.sh | bash -s -- --dry-run"
      }
    ],
    notes: [
      ["Works Without Git", "Falls back cleanly to GitHub archive download via curl + tar if git isn't installed."],
      ["Smart Service Adaptation", "Automatically adapts systemd units to your real desktop username and installs fresh /var/lib/ash state."],
      ["Upgrade-Safe Branding", "Uses dpkg-divert on Debian 13 so future apt upgrades never clobber Raksha OS identity."]
    ]
  },
  "live-iso": {
    title: "Offline Bare-Metal Live USB + Calamares (Gemma 4 E2B Bundled)",
    desc: "Boot the complete scrubbed Raksha OS v5.2.0 desktop from USB with local Gemma 4 E2B pre-bundled, test everything live, then launch the branded Calamares graphical installer.",
    specs: [
      ["Size", "5.64 GiB (6.06 GB)"],
      ["Boot", "Hybrid UEFI + Legacy BIOS"],
      ["Local AI", "gemma-4-E2B_q4_0-it.gguf"],
      ["SHA-256", "80598b0e...d773065"]
    ],
    commands: [
      {
        label: "Auto-Download, Verify All 9 Parts & Reassemble ISO",
        code: "curl -fsSL https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/install.sh | bash -s -- --download-iso"
      },
      {
        label: "Manual Reassembly & Checksum Verification",
        code: "cat raksha-os-5.2.0-amd64.iso.part-* > raksha-os-5.2.0-amd64.iso\nsha256sum -c SHA256SUMS"
      }
    ],
    notes: [
      ["Verified ISO SHA-256", "80598b0e90a88a0db0dc9760a01e1c9811ec5383b94acac5fb3a234f3d773065"],
      ["100% Offline Ready", "Includes full KDE Plasma desktop, 27-frame Plymouth, llama.cpp runtime, Gemma 4 E2B, and Calamares."],
      ["Flash to USB", "Use Ventoy, Rufus (DD mode), BalenaEtcher, or dd if=raksha-os-5.2.0-amd64.iso of=/dev/sdX bs=4M status=progress oflag=sync."]
    ]
  },
  "sigil-only": {
    title: "Raksha Braille Sigil + Fastfetch on Bash & Zsh (5 Seconds)",
    desc: "Want just the sovereign terminal identity on any Linux laptop or server? Installs fastfetch, the high-density Raksha braille yantra sigil, the rakshafetch command, and a safe interactive-only Bash/Zsh hook.",
    specs: [
      ["Install Time", "~5 seconds"],
      ["Root Needed", "Optional (--user-only)"],
      ["Shells", "Bash & Zsh (TTY-guarded)"],
      ["Disable Anytime", "RAKSHA_NO_FETCH=1"]
    ],
    commands: [
      {
        label: "Install Terminal Identity Only (Works With or Without sudo)",
        code: "curl -fsSL https://raw.githubusercontent.com/PasanRS/Raksha-OS/main/install.sh | bash -s -- --identity-only"
      }
    ],
    notes: [
      ["Safe for SSH / SCP / Scripts", "Guarded with interactive + TTY + single-run checks so non-interactive scripts and file transfers never break."],
      ["Auto-Installs fastfetch", "Uses apt, pacman, dnf, zypper, apk — or fetches the official fastfetch .deb automatically on older Debian/Ubuntu."],
      ["Hosted Directly on GitHub", "Tracked in overlay/usr/share/raksha/raksha_sigil.txt and fastfetch/config.jsonc."]
    ]
  }
};

const installPanel = document.getElementById("install-panel");

function renderInstall(key) {
  const data = INSTALL_DATA[key];
  installPanel.innerHTML = `
    <div class="install-top">
      <div>
        <h3>${data.title}</h3>
        <p>${data.desc}</p>
      </div>
      <div class="spec-pills">
        ${data.specs.map(([k, v]) => `<span class="spec-pill"><b>${k}:</b> ${v}</span>`).join("")}
      </div>
    </div>
    ${data.commands.map((c, idx) => `
      <div class="cmd-card">
        <div class="cmd-card-head">
          <span>${c.label}</span>
          <button type="button" class="copy-btn" data-copy-target="cmd-${key}-${idx}">Copy</button>
        </div>
        <pre><code id="cmd-${key}-${idx}">${escapeHtml(c.code)}</code></pre>
      </div>
    `).join("")}
    <div class="install-notes">
      ${data.notes.map(([t, d]) => `<div class="install-note"><strong>${t}</strong>${d}</div>`).join("")}
    </div>
  `;
  bindCopyButtons(installPanel);
}

document.querySelectorAll(".install-tab").forEach((tab) => {
  tab.addEventListener("click", () => {
    document.querySelectorAll(".install-tab").forEach((t) => {
      t.classList.remove("active");
      t.setAttribute("aria-selected", "false");
    });
    tab.classList.add("active");
    tab.setAttribute("aria-selected", "true");
    renderInstall(tab.dataset.install);
  });
});
renderInstall("win-nousb");

// ── 3. Boot-to-Desktop Experience Viewer ────────────────────────────────────
const STAGES = {
  plymouth: {
    img: "assets/plymouth-boot.webp",
    tag: "LIVE 27-FRAME ANIMATION",
    title: "27-Frame Animated Plymouth Boot Sequence",
    desc: "Compiled directly from the 27 real PNG animation frames tracked in overlay/usr/share/plymouth/themes/raksha/. Smooth transition from GRUB into SDDM.",
    contain: false
  },
  grub: {
    img: "assets/grub.webp",
    tag: "UEFI + BIOS BOOTLOADER",
    title: "Custom Raksha GRUB Boot Identity (Sinhala 'රා' Logo)",
    desc: "Signature Naga Raksha cyber-vein mask paired with the stylized Sinhala 'රා' (Ra) emblem and os-prober dual-boot preservation so Windows and Raksha OS live peacefully side by side.",
    contain: false
  },
  netinst: {
    img: "assets/netinstaller-banner.png",
    tag: "48 KB INITRD OVERLAY",
    title: "Raksha-Branded Graphical NetInstaller",
    desc: "Custom 800×75 Raksha banner and obsidian/cyan dark GTK theme overlaid cleanly onto Debian 13's Graphical NetInstaller alongside full Wi-Fi/Ethernet firmware.",
    contain: true
  },
  sddm: {
    img: "assets/sddm.webp",
    tag: "SIGN-IN IDENTITY",
    title: "SDDM Vedic Display Manager",
    desc: "Custom SDDM login theme and Raksha Vedic background welcoming the host owner into the KDE Plasma session.",
    contain: false
  },
  desktop: {
    img: "assets/desktop.webp",
    tag: "KDE PLASMA 6",
    title: "Sovereign KDE Plasma Desktop",
    desc: "Curated KDE Plasma look-and-feel package (org.raksha.desktop), custom wallpapers, Discover integration, and instant rakshafetch terminal identity.",
    contain: false
  },
  calamares: {
    img: "assets/calamares.webp",
    tag: "BARE-METAL INSTALLER",
    title: "Calamares Live USB Graphical Installer",
    desc: "Branded Calamares installer bundled in the 5.64 GiB Live ISO for offline installations with interactive user creation and disk selection.",
    contain: false
  }
};

const stageImg = document.getElementById("stage-img");
const stageFrame = document.getElementById("stage-frame");
const stageTag = document.getElementById("stage-tag");
const stageTitle = document.getElementById("stage-title");
const stageDesc = document.getElementById("stage-desc");

document.querySelectorAll(".stage-btn").forEach((btn) => {
  btn.addEventListener("click", () => {
    const s = STAGES[btn.dataset.stage];
    document.querySelectorAll(".stage-btn").forEach((b) => b.classList.remove("active"));
    btn.classList.add("active");
    stageImg.src = s.img;
    stageImg.alt = s.title;
    stageFrame.classList.toggle("contain-mode", s.contain);
    stageTag.textContent = s.tag;
    stageTitle.textContent = s.title;
    stageDesc.textContent = s.desc;
  });
});

// ── 4. Interactive 3-Layer Architecture Inspector ─────────────────────────────
const ARCH_NODES = {
  debian: {
    layer: "Layer 1 • The Body",
    title: "Debian 13 (Trixie) + KDE Plasma Foundation",
    desc: "Built on Debian 13's rock-solid kernel, APT ecosystem, and systemd supervision, wrapped with custom GRUB, 27-frame Plymouth, SDDM, KDE Plasma branding, and dpkg-divert upgrade protection.",
    unit: "graphical.target • sddm.service",
    bind: "Local Desktop Session",
    path: "overlay/",
    security: "dpkg-divert protects Raksha identity across apt upgrades",
    url: "https://github.com/PasanRS/Raksha-OS/tree/main/overlay"
  },
  sentry: {
    layer: "Layer 1 • The Body",
    title: "Native Sentry Watchdog",
    desc: "Adapted directly from Sentry V2 to continuously monitor host sockets, firewall baselines, and system integrity right out of the box.",
    unit: "sentry-watchdog.service",
    bind: "System Daemon (root)",
    path: "src/sentry/watchdog.sh",
    security: "Monitors firewall & listening socket baselines under /opt/sentry/.baseline",
    url: "https://github.com/PasanRS/Raksha-OS/tree/main/src/sentry"
  },
  harness: {
    layer: "Layer 2 • The Nervous System",
    title: "Raksha Executive Harness",
    desc: "Deterministic routing, capability registry, permission policy enforcement, and JSONL audit log sitting between Ash and OS execution.",
    unit: "raksha-harness.service",
    bind: "http://127.0.0.1:8890",
    path: "src/harness/harness.py",
    security: "Loopback-only • 64-hex authority token • ProtectSystem=strict",
    url: "https://github.com/PasanRS/Raksha-OS/blob/main/src/harness/harness.py"
  },
  dashboard: {
    layer: "Layer 2 • The Nervous System",
    title: "Raksha Live Telemetry Dashboard",
    desc: "FastAPI + WebSocket local system dashboard tracking CPU, memory, active Ash services, Harness health, and local model routing.",
    unit: "raksha-dashboard.service",
    bind: "http://127.0.0.1:8889",
    path: "src/dashboard/main.py",
    security: "Runs unprivileged as host desktop user",
    url: "https://github.com/PasanRS/Raksha-OS/blob/main/src/dashboard/main.py"
  },
  trinity: {
    layer: "Layer 2 • The Nervous System",
    title: "Trinity Multi-Agent Room & CLI Chats",
    desc: "Local loopback multi-agent workspace and CLI chat tools allowing structured multi-perspective reasoning across local and optional configured routes.",
    unit: "raksha-trinity.service",
    bind: "127.0.0.1 (Loopback)",
    path: "src/chats/trinity/",
    security: "Zero cloud persistence • local session storage",
    url: "https://github.com/PasanRS/Raksha-OS/tree/main/src/chats/trinity"
  },
  reflexes: {
    layer: "Layer 2 • The Nervous System",
    title: "Heartbeat, Dreaming & Defibrillator Reflexes",
    desc: "Systemd timer-driven reflexes for periodic health checks, memory consolidation ('dreaming'), and supervised service recovery.",
    unit: "ash-heartbeat.timer • ash-dreaming.timer • ash-defibrillator.service",
    bind: "Systemd Timers",
    path: "src/reflexes/",
    security: "Schema-validated canonical config (/etc/raksha/config.yaml)",
    url: "https://github.com/PasanRS/Raksha-OS/tree/main/src/reflexes"
  },
  gemma: {
    layer: "Layer 3 • The Cognitive Layer",
    title: "Gemma 4 E2B Local Inference (llama.cpp)",
    desc: "Pinned local GGUF inference server (gemma-4-E2B_q4_0-it.gguf) with CUDA acceleration and automatic generic CPU fallback, serving OpenAI-compatible completions locally.",
    unit: "raksha-cognitive.service",
    bind: "http://127.0.0.1:8080/v1",
    path: "models/MODEL_LIST.txt",
    security: "100% offline capable • SHA-256 verified model weights",
    url: "https://github.com/PasanRS/Raksha-OS/blob/main/models/MODEL_LIST.txt"
  },
  memory: {
    layer: "Layer 3 • The Cognitive Layer",
    title: "SQLite FTS5 Memory & Ash Cortex",
    desc: "Transparent filesystem-based identity, session memory, task queue, and knowledge store under /var/lib/ash — readable, inspectable, and owned entirely by the user.",
    unit: "ash-memory.timer • ash-core.timer",
    bind: "/var/lib/ash",
    path: "src/ash/",
    security: "Fresh local state per installation • zero maintainer data shipped",
    url: "https://github.com/PasanRS/Raksha-OS/tree/main/src/ash"
  }
};

const archInspector = document.getElementById("arch-inspector");

function renderInspector(key) {
  const n = ARCH_NODES[key];
  archInspector.innerHTML = `
    <span class="insp-layer">${n.layer}</span>
    <h3>${n.title}</h3>
    <p>${n.desc}</p>
    <div class="insp-meta">
      <div class="insp-row"><span>Systemd Unit</span><strong>${n.unit}</strong></div>
      <div class="insp-row"><span>Endpoint / Location</span><strong>${n.bind}</strong></div>
      <div class="insp-row"><span>Source Path</span><strong>${n.path}</strong></div>
      <div class="insp-row"><span>Security Posture</span><strong>${n.security}</strong></div>
    </div>
    <a class="btn-secondary" href="${n.url}" target="_blank" rel="noopener">Inspect Source on GitHub →</a>
  `;
}

document.querySelectorAll(".arch-node").forEach((node) => {
  node.addEventListener("click", () => {
    document.querySelectorAll(".arch-node").forEach((b) => b.classList.remove("active"));
    node.classList.add("active");
    renderInspector(node.dataset.node);
  });
});
renderInspector("debian");

// ── 5. Copy-to-Clipboard Utility ────────────────────────────────────────────
function bindCopyButtons(scope = document) {
  scope.querySelectorAll(".copy-btn").forEach((btn) => {
    btn.addEventListener("click", async () => {
      const target = document.getElementById(btn.dataset.copyTarget);
      if (!target) return;
      const text = target.textContent.trim();
      try {
        await navigator.clipboard.writeText(text);
      } catch {
        const ta = document.createElement("textarea");
        ta.value = text;
        document.body.appendChild(ta);
        ta.select();
        document.execCommand("copy");
        ta.remove();
      }
      const prev = btn.textContent;
      btn.textContent = "Copied!";
      btn.classList.add("copied");
      setTimeout(() => {
        btn.textContent = prev;
        btn.classList.remove("copied");
      }, 1600);
    });
  });
}
bindCopyButtons();
