# Security Policy

## Security Model

Raksha OS is engineered around local-first sovereignty (**"Awareness, Not Permission"**):

- **Loopback by Default:** Local inference (`llama-server`), the Executive Harness (`127.0.0.1:8890`), Ash Interface (`127.0.0.1:8891`), and Trinity Room bind to loopback unless explicitly changed by the machine owner.
- **Fresh Local State:** Every clean install initializes empty local memory, identity, and SQLite FTS5 session databases. No maintainer credentials, memory archives, or paired sessions are shipped in public releases.
- **Opt-In External Gateways:** Telegram and WhatsApp bridges are disabled by default and fail closed unless explicit owner environment variables (`TELEGRAM_BOT_TOKEN`, `ASH_OWNER_WHATSAPP_NUMBER`, `ASH_OWNER_WHATSAPP_LID`) are configured locally in `/var/lib/ash/identity/.env`.
- **Native Watchdog:** Raksha OS integrates [Sentry V2](https://github.com/PasanRS/Sentry-V2) watchdog protection (`sentry-watchdog.service`) to guard system integrity and firewall policy.

## Reporting a Vulnerability

If you discover a security vulnerability in Raksha OS, please report it privately rather than opening a public issue:

- **GitHub Security Advisories:** [Report a vulnerability on GitHub](https://github.com/PasanRS/Raksha-OS/security/advisories/new)
- **Maintainer Contact:** Pasan Rathsara Senanayake — `prs.vid@gmail.com` (ORCID: [`0009-0005-0722-9814`](https://orcid.org/0009-0005-0722-9814))

Please include steps to reproduce, affected version/commit, and potential impact.
