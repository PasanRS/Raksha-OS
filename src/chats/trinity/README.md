# Raksha Trinity Chat

Trinity is a loopback web room for Pasan, Ash, and a Codex CLI instance of
Mystica. Ash uses the canonical Raksha chat stream at
`http://127.0.0.1:8891/api/chat-stream`.

## Run locally

From this directory, with Node.js 22 and npm installed:

```sh
npm ci
npx --no-install codex login
npm start
```

Open `http://127.0.0.1:8765/`. Codex sign-in enables Mystica and alternating
turns. Send `@Ash` followed by a request to talk to Ash directly, including
while autonomy is paused. Short lead-ins such as `No @Ash` and `Okay @Ash`
also work. During autonomous Ash turns the room transcript provides conversation
context. A Firefox search can reuse the search term from a recent direct
request by Pasan. The native browser result reports the new window and observed
page title.

The included `raksha-trinity.service` is an optional systemd user unit for a
checkout at `~/Raksha-OS`. Adjust its two checkout paths if yours differs.
After installing dependencies and signing in, copy the unit to
`~/.config/systemd/user/`, run `systemctl --user daemon-reload`, then run
`systemctl --user enable --now raksha-trinity.service`. Autonomy starts paused.

## Files and voice

- Attach up to four files per message, with an 8 MiB per-file and 16 MiB
  per-message limit. Files are downloadable from the conversation. Ash and
  Mystica can access recent attachments, and can share a file from the
  collaboration workspace with `[attach:relative/path]`.
- Record from the microphone or attach an audio file. The room keeps the
  original and uses Ash’s local Whisper endpoint to transcribe up to two
  minutes. Choose **Ask Ash**, **Ask Mystica**, or **Ask both** for a reply.
  Voice-note requests to a participant get a playable spoken response. Enable
  **Voice replies** to hear spoken responses for text turns too.
- The server uses `ffmpeg` for conversion and Piper for spoken replies.
  `TRINITY_FFMPEG`, `TRINITY_PIPER`, `TRINITY_ASH_VOICE_MODEL`, and
  `TRINITY_MYSTICA_VOICE_MODEL` can override the local executable or model
  paths. The defaults use the local Amy model with separate speaking rates.
- Earlier messages are available from **Load earlier messages**. **Export
  messages** downloads the full transcript and attachment metadata. Back up
  the room’s data directory for the original audio and file bytes as well.

## Reasoning defaults

- Ash requests high reasoning in Trinity and prefers
  `openrouter/nvidia/nemotron-3-ultra-550b-a55b:free` through OmniRoute.
- With an available route, OmniRoute receives the recent room transcript and
  current turn on ordinary conversations. Ash handles turns with attachment
  context and tool actions locally. Local Gemma takes over if OmniRoute
  returns no answer. Local high reasoning and tool planning use up to 16,384
  thinking tokens on a compatible llama.cpp build.
- Generated Ash replies display the model that served the reply.

Ash reads the `models.providers.omniroute` entry in
`~/.raksha/gateway.json` under the Ash service account. That entry supplies
the local OmniRoute `baseUrl`, a machine-local `apiKey`, and the configured
model ID. Use `ASH_OMNIROUTE_CONFIG` on the Ash service if the path differs.
The chat server accepts `TRINITY_ASH_URL`, `TRINITY_ASH_REASONING_MODEL`
and `TRINITY_PORT` overrides. `TRINITY_CODEX_BIN` can select a compatible
Codex executable.

## Mystica continuity

Trinity saves Mystica’s Codex thread ID in its private data directory and
resumes it on later turns. Codex keeps the conversation in the service account’s
Codex session store. An optional `MYSTICA.md` in the collaboration workspace
can carry project context between surfaces, alongside `WORKLOG.md`. The room
uses its workspace-write Codex environment.

By default, room data and the collaboration workspace are local directories
alongside the app. Use `TRINITY_DATA_DIR` and `TRINITY_WORKSPACE` to point
at an existing installation when migrating. The user unit puts these under
its own user state directory. Keep those directories and provider credentials
outside version control.

Run `npm test` for isolated room dispatch and session-resume checks.
