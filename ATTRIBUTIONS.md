# Attributions & Third-Party Licenses

Original **Raksha OS** source code, scripts, configuration schemas, Ash cognitive layer modules, and branding assets in this repository are licensed under the **Apache License 2.0** (see [`LICENSE`](LICENSE)), except where individual files carry an explicit SPDX header (for example, Calamares QML slideshow slides under `GPL-2.0-or-later` and Sentry watchdog modules under `MIT`).

Raksha OS builds upon and interoperates with the following upstream open-source projects and model ecosystems. All third-party software, fonts, and weights remain subject to their respective licenses and trademarks:

| Component | Purpose in Raksha OS | License / Project |
| :--- | :--- | :--- |
| **Linux Kernel & Debian 13 (Trixie) Base** | Base system libraries, kernel, systemd, APT ecosystem | GPL-2.0 / DFSG |
| **KDE Plasma, SDDM & Discover** | Desktop environment, display manager, software center | GPL / LGPL / MIT |
| **GRUB 2 & Plymouth** | UEFI/BIOS boot loader and animated boot splash | GPL-3.0 / GPL-2.0 |
| **Calamares** | Live graphical system installer | GPL-3.0-or-later |
| **llama.cpp** | Local GGUF inference server (CPU & CUDA) | MIT |
| **Google Gemma 4 / NVIDIA Nemotron / UI-TARS** | Optional locally run open-weights GGUF models (downloaded separately or distributed under model terms) | Respective model licenses (Gemma Terms of Use, NVIDIA Open Model License, Apache-2.0) |
| **Sentry V2** (`PasanRS/Sentry-V2`) | Native Linux hardening & watchdog integration | MIT ([DOI: 10.5281/zenodo.24814337](https://doi.org/10.5281/zenodo.24814337)) |
| **FastAPI / Uvicorn / Node.js / Baileys** | Local dashboard, Trinity chat room, and optional opt-in gateways | MIT |
