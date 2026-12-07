#!/usr/bin/env python3
"""
Build Raksha OS 5.2 Graphical NetInstaller branding overlay (raksha-branding.cpio.gz).

Overlays Debian 13 GTK NetInstaller in RAM at boot time (like Kali NetInstaller):
  - usr/share/graphics/logo_debian.png         (800x75 Raksha OS 5.2 Sovereign Banner)
  - usr/share/graphics/logo_debian_dark.png    (800x75 Raksha OS 5.2 High-Contrast Banner)
  - usr/share/graphics/logo_installer.png      -> logo_debian.png
  - usr/share/graphics/logo_installer_dark.png -> logo_debian_dark.png
  - usr/share/themes/Clearlooks/gtk-2.0/gtkrc  (Raksha Dark Obsidian + Cyan GTK2 theme)
  - etc/lsb-release                            (Raksha OS 5.2 identity, preserving trixie codename)
"""
from __future__ import annotations

import base64
import gzip
import os
import subprocess
import tempfile
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
LOGO_PATH = REPO_ROOT / "overlay/etc/calamares/branding/raksha/logo.png"
OUT_CPIO_GZ = REPO_ROOT / "netboot/raksha-branding.cpio.gz"
PREVIEW_PNG = REPO_ROOT / "netboot/raksha-netinstaller-banner.png"


def make_banner_svg(logo_data_uri: str, dark_high_contrast: bool = False) -> str:
    bg_left = "#02050c" if dark_high_contrast else "#040916"
    bg_mid = "#071022" if dark_high_contrast else "#0b162c"
    bg_right = "#050d1c" if dark_high_contrast else "#071326"
    logo_block = (
        f'<image x="18" y="9" width="56" height="56" preserveAspectRatio="xMidYMid meet" href="{logo_data_uri}"/>'
        if logo_data_uri
        else ""
    )
    text_x = 88 if logo_data_uri else 24

    return f"""<?xml version="1.0" encoding="UTF-8"?>
<svg xmlns="http://www.w3.org/2000/svg" width="800" height="75" viewBox="0 0 800 75">
  <defs>
    <linearGradient id="bg" x1="0" y1="0" x2="1" y2="0">
      <stop offset="0%" stop-color="{bg_left}"/>
      <stop offset="55%" stop-color="{bg_mid}"/>
      <stop offset="100%" stop-color="{bg_right}"/>
    </linearGradient>
    <linearGradient id="cyanRule" x1="0" y1="0" x2="1" y2="0">
      <stop offset="0%" stop-color="#00f5ff"/>
      <stop offset="65%" stop-color="#0284c7"/>
      <stop offset="100%" stop-color="#f59e0b"/>
    </linearGradient>
    <radialGradient id="glow" cx="12%" cy="50%" r="35%">
      <stop offset="0%" stop-color="#00f5ff" stop-opacity="0.18"/>
      <stop offset="100%" stop-color="#00f5ff" stop-opacity="0"/>
    </radialGradient>
  </defs>

  <rect width="800" height="75" fill="url(#bg)"/>
  <rect width="800" height="75" fill="url(#glow)"/>

  <!-- Subtle sovereign circuit grid on right -->
  <g stroke="#0e3a5c" stroke-width="1" opacity="0.75">
    <line x1="510" y1="16" x2="782" y2="16"/>
    <line x1="548" y1="29" x2="782" y2="29"/>
    <line x1="524" y1="44" x2="782" y2="44"/>
    <line x1="566" y1="58" x2="782" y2="58"/>
  </g>
  <g fill="#00f5ff" opacity="0.65">
    <circle cx="510" cy="16" r="2.2"/>
    <circle cx="548" cy="29" r="2.2"/>
    <circle cx="524" cy="44" r="2.2"/>
    <circle cx="566" cy="58" r="2.2"/>
  </g>

  <!-- Top amber accent and bottom cyan-to-amber sovereignty bar -->
  <rect x="0" y="0" width="800" height="2" fill="#f59e0b" opacity="0.85"/>
  <rect x="0" y="72" width="800" height="3" fill="url(#cyanRule)"/>

  <!-- Raksha Emblem -->
  {logo_block}

  <!-- Title -->
  <text x="{text_x}" y="38" fill="#f8fafc" font-family="DejaVu Sans, Noto Sans, Liberation Sans, sans-serif" font-size="27" font-weight="700" letter-spacing="2">RAKSHA OS</text>

  <!-- Version pill -->
  <rect x="{text_x + 210}" y="17" width="132" height="21" rx="4" fill="#082f49" stroke="#00f5ff" stroke-width="1"/>
  <text x="{text_x + 276}" y="31.5" text-anchor="middle" fill="#00f5ff" font-family="DejaVu Sans, Noto Sans, sans-serif" font-size="11" font-weight="700" letter-spacing="0.8">v5.2 AWAKENING</text>

  <!-- Motto -->
  <text x="{text_x}" y="58" fill="#94a3b8" font-family="DejaVu Sans, Noto Sans, sans-serif" font-size="12" letter-spacing="1.1">AWARENESS, NOT PERMISSION.  &#x2022;  SOVEREIGN NETINSTALLER</text>

  <!-- Right-side badge -->
  <rect x="622" y="23" width="158" height="28" rx="4" fill="#0b1220" stroke="#f59e0b" stroke-width="1" opacity="0.95"/>
  <text x="701" y="41" text-anchor="middle" fill="#f59e0b" font-family="DejaVu Sans, Noto Sans, sans-serif" font-size="12" font-weight="700" letter-spacing="1.2">COGNITIVE LINUX</text>
</svg>
"""


def render_png(svg_text: str, out_png: Path) -> None:
    with tempfile.NamedTemporaryFile("w", suffix=".svg", delete=False, encoding="utf-8") as tf:
        tf.write(svg_text)
        svg_path = Path(tf.name)
    try:
        subprocess.run(
            ["rsvg-convert", "-w", "800", "-h", "75", str(svg_path), "-o", str(out_png)],
            check=True,
        )
        # Ensure standard 8-bit non-interlaced RGB PNG (exact match for GTK2 installer)
        subprocess.run(
            ["convert", str(out_png), "-background", "#040916", "-alpha", "remove", "-alpha", "off",
             "-depth", "8", "-interlace", "none", f"PNG24:{out_png}"],
            check=True,
        )
    finally:
        svg_path.unlink(missing_ok=True)


RAKSHA_GTKRC = """\
# Raksha OS 5.2 (Awakening Edition) — Graphical NetInstaller Dark Sovereign Theme

style "clearlooks-default"
{
\tGtkButton\t::default_border\t= { 0, 0, 0, 0 }
\tGtkRange\t::trough_border\t\t= 0
\tGtkPaned\t::handle_size\t\t= 6
\tGtkRange\t::slider_width\t\t= 15
\tGtkRange\t::stepper_size\t\t= 15

\tGtkScrollbar\t::min_slider_length\t= 30
\tGtkCheckButton\t::indicator_size\t= 14
\tGtkMenuBar\t::internal-padding\t= 0
\tGtkTreeView\t::expander_size\t\t= 14
\tGtkExpander\t::expander_size\t\t= 16
\tGtkScale\t::slider-length\t\t= 27

\tGtkButton\t::child-displacement-x = 1
\tGtkButton\t::child-displacement-y = 1
\tGtkEntry\t::cursor_color\t\t= "#00f5ff"

\tWnckTasklist\t::fade-overlay-rect = 0

\txthickness = 1
\tythickness = 1

\tfg[NORMAL]\t\t= "#e2e8f0"
\tfg[PRELIGHT]\t\t= "#ffffff"
\tfg[SELECTED]\t\t= "#030712"
\tfg[ACTIVE]\t\t= "#f8fafc"
\tfg[INSENSITIVE]\t\t= "#64748b"

\tbg[NORMAL]\t\t= "#0b1120"
\tbg[PRELIGHT]\t\t= "#16243b"
\tbg[SELECTED]\t\t= "#00b8d4"
\tbg[INSENSITIVE]\t\t= "#0f172a"
\tbg[ACTIVE]\t\t= "#1e293b"

\tbase[NORMAL]\t\t= "#111827"
\tbase[PRELIGHT]\t\t= "#1e293b"
\tbase[ACTIVE]\t\t= "#0e7490"
\tbase[SELECTED]\t\t= "#00b8d4"
\tbase[INSENSITIVE]\t= "#0f172a"

\ttext[NORMAL]\t\t= "#f1f5f9"
\ttext[PRELIGHT]\t\t= "#ffffff"
\ttext[ACTIVE]\t\t= "#ffffff"
\ttext[SELECTED]\t\t= "#030712"
\ttext[INSENSITIVE]\t= "#64748b"

\tengine "clearlooks"
\t{
\t\tmenubarstyle\t\t= 2
\t\tprogressbarstyle\t= 1
\t\tanimation\t\t= FALSE
\t}
}

style "clearlooks-wide" = "clearlooks-default"
{
\txthickness = 2
\tythickness = 2
}

style "clearlooks-wider" = "clearlooks-default"
{
\txthickness = 3
\tythickness = 3
}

style "clearlooks-button" = "clearlooks-wider"
{
\tbg[NORMAL]\t= "#16243b"
\tbg[INSENSITIVE]\t= "#0f172a"
\tbg[PRELIGHT]\t= "#0e7490"
\tbg[ACTIVE]\t= "#00b8d4"
\tfg[NORMAL]\t= "#f8fafc"
\tfg[PRELIGHT]\t= "#ffffff"
}

style "clearlooks-notebook" = "clearlooks-wide"
{
\tbg[NORMAL]\t= "#0f172a"
\tbg[INSENSITIVE]\t= "#0f172a"
}

style "clearlooks-tasklist" = "clearlooks-default"
{
\txthickness = 5
\tythickness = 3
}

style "clearlooks-menu" = "clearlooks-default"
{
\txthickness = 2
\tythickness = 1
\tbg[NORMAL] = "#111827"
}

style "clearlooks-menubar-item" = "clearlooks-button"
{
\tfg[PRELIGHT] = "#ffffff"
}

style "clearlooks-menu-item" = "clearlooks-default"
{
\txthickness\t= 2
\tythickness\t= 3
\tfg[PRELIGHT]\t= "#030712"
\ttext[PRELIGHT]\t= "#030712"
}

style "clearlooks-tree" = "clearlooks-default"
{
\txthickness = 2
\tythickness = 2
}

style "clearlooks-frame-title" = "clearlooks-default"
{
\tfg[NORMAL] = "#00f5ff"
}

style "clearlooks-tooltips" = "clearlooks-default"
{
\txthickness = 4
\tythickness = 4
\tbg[NORMAL] = "#1e293b"
\tfg[NORMAL] = "#f8fafc"
}

style "clearlooks-progressbar" = "clearlooks-wide"
{
\txthickness = 1
\tythickness = 1
\tbg[SELECTED] = "#00f5ff"
\tfg[PRELIGHT] = "#030712"
}

style "clearlooks-combo" = "clearlooks-button"
{
}

class "GtkWidget"\tstyle "clearlooks-default"
class "GtkButton"\tstyle "clearlooks-button"
class "GtkScale"\tstyle "clearlooks-button"
class "GtkCombo"\tstyle "clearlooks-button"
class "GtkRange"\tstyle "clearlooks-wide"
class "GtkFrame"\tstyle "clearlooks-wide"
class "GtkMenu"\t\tstyle "clearlooks-menu"
class "GtkEntry"\tstyle "clearlooks-wider"
class "GtkMenuItem"\tstyle "clearlooks-menu-item"
class "GtkNotebook"\tstyle "clearlooks-notebook"
class "GtkProgressBar"\tstyle "clearlooks-progressbar"

widget_class "*MenuItem.*"\t\t\tstyle "clearlooks-menu-item"
widget_class "*.GtkComboBox.GtkButton"\t\tstyle "clearlooks-combo"
widget_class "*.GtkCombo.GtkButton"\t\tstyle "clearlooks-combo"
widget_class "*.tooltips.*.GtkToggleButton"\tstyle "clearlooks-tasklist"
widget "gtk-tooltips"\t\t\t\tstyle "clearlooks-tooltips"
widget_class "*.GtkTreeView.GtkButton"\t\tstyle "clearlooks-tree"
widget_class "*.GtkCTree.GtkButton"\t\tstyle "clearlooks-tree"
widget_class "*.GtkList.GtkButton"\t\tstyle "clearlooks-tree"
widget_class "*.GtkCList.GtkButton"\t\tstyle "clearlooks-tree"
"""

RAKSHA_LSB_RELEASE = """\
DISTRIB_ID="Raksha OS"
DISTRIB_DESCRIPTION="Raksha OS 5.2 (Awakening Edition) NetInstaller"
DISTRIB_RELEASE="5.2.0 (Awakening Edition)"
DISTRIB_CODENAME=trixie
X_INSTALLATION_MEDIUM=netboot-gtk
"""


def main() -> None:
    logo_data_uri = ""
    if LOGO_PATH.exists():
        b64 = base64.b64encode(LOGO_PATH.read_bytes()).decode("ascii")
        logo_data_uri = f"data:image/png;base64,{b64}"

    with tempfile.TemporaryDirectory(prefix="raksha-branding-") as td:
        root = Path(td)
        gfx = root / "usr/share/graphics"
        theme = root / "usr/share/themes/Clearlooks/gtk-2.0"
        etc = root / "etc"
        gfx.mkdir(parents=True)
        theme.mkdir(parents=True)
        etc.mkdir(parents=True)

        render_png(make_banner_svg(logo_data_uri, dark_high_contrast=False), gfx / "logo_debian.png")
        render_png(make_banner_svg(logo_data_uri, dark_high_contrast=True), gfx / "logo_debian_dark.png")
        os.symlink("logo_debian.png", gfx / "logo_installer.png")
        os.symlink("logo_debian_dark.png", gfx / "logo_installer_dark.png")

        PREVIEW_PNG.write_bytes((gfx / "logo_debian.png").read_bytes())

        (theme / "gtkrc").write_text(RAKSHA_GTKRC, encoding="utf-8")
        (etc / "lsb-release").write_text(RAKSHA_LSB_RELEASE, encoding="utf-8")

        files = sorted(str(p.relative_to(root)) for p in root.rglob("*"))
        cpio_bytes = subprocess.run(
            ["cpio", "--create", "--format=newc", "--owner=0:0", "--quiet"],
            input=("\n".join(files) + "\n").encode("utf-8"),
            stdout=subprocess.PIPE,
            cwd=root,
            check=True,
        ).stdout

        with gzip.GzipFile(OUT_CPIO_GZ, "wb", compresslevel=9, mtime=0) as gz:
            gz.write(cpio_bytes)

    size_kb = OUT_CPIO_GZ.stat().st_size / 1024
    print(f"Built {OUT_CPIO_GZ} ({size_kb:.1f} KiB)")
    print(f"Preview saved at {PREVIEW_PNG}")


if __name__ == "__main__":
    main()
