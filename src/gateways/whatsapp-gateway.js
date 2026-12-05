const { Client, LocalAuth, MessageMedia } = require('whatsapp-web.js');
const qrcode = require('qrcode-terminal');
const http = require('http');
const https = require('https');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const { spawnSync } = require('child_process');

const ASH_INTERFACE_HOST = process.env.ASH_INTERFACE_HOST || 'localhost';
const ASH_INTERFACE_PORT = Number(process.env.ASH_INTERFACE_PORT || 8891);

const ASH_CHAT_OPTIONS = {
    hostname: ASH_INTERFACE_HOST,
    port: ASH_INTERFACE_PORT,
    path: '/api/chat-stream',
    method: 'POST',
    headers: { 'Content-Type': 'application/json' }
};

const ASH_TRANSCRIBE_OPTIONS = {
    hostname: ASH_INTERFACE_HOST,
    port: ASH_INTERFACE_PORT,
    path: '/api/transcribe',
    method: 'POST',
    headers: { 'Content-Type': 'audio/wav' }
};

const LLAMA_CHAT_OPTIONS = {
    hostname: 'localhost',
    port: 8080,
    path: '/v1/chat/completions',
    method: 'POST',
    headers: { 'Content-Type': 'application/json' }
};

const LLAMA_MODEL = 'gemma-4-E2B_q4_0-it';
const GATEWAY_STATE_DIR = '/var/lib/ash/gateway';
const WHATSAPP_CONTEXT_FILE = path.join(GATEWAY_STATE_DIR, 'whatsapp-context.json');
const WHATSAPP_NOTIFY_FILE = path.join(GATEWAY_STATE_DIR, 'whatsapp-notify-targets.json');
const WHATSAPP_TMP_DIR = '/tmp/ash-whatsapp-voice';
const MAX_CONTEXT_TURNS = Number(process.env.WHATSAPP_CONTEXT_TURNS || 30);
const ENABLE_VOICE_REPLIES = process.env.WHATSAPP_SEND_VOICE === '1';
const VOICE_REPLY_FOR_VOICE = process.env.WHATSAPP_REPLY_VOICE !== '0';
const PIPER_CANDIDATES = [
    process.env.PIPER_BIN,
    '/opt/ash-core/voice/piper/piper',
    '/usr/local/bin/piper'
].filter(Boolean);
const VOICE_MODEL_CANDIDATES = [
    process.env.PIPER_VOICE_MODEL,
    '/opt/ash-core/voice/en_US-ryan-high.onnx'
].filter(Boolean);
const IDENTITY_CONTEXT_FILES = [
    ['Soul', '/var/lib/ash/identity/SOUL.md'],
    ['Identity', '/var/lib/ash/identity/IDENTITY.md'],
    ['User', '/var/lib/ash/memory/USER.md'],
    ['Warm Memory', '/var/lib/ash/memory/MEMORY.md'],
    ['Cortex Memory', '/var/lib/ash/identity/MEMORY.md']
];

let conversationContext = loadConversationContext();
let notifyTargets = loadNotifyTargets();
let clientReady = false;
let shuttingDown = false;

function logGateway(message) {
    const line = `[${new Date().toISOString()}] ${message}\n`;
    console.log(message);
    try {
        fs.mkdirSync(GATEWAY_STATE_DIR, { recursive: true });
        fs.appendFileSync(path.join(GATEWAY_STATE_DIR, 'whatsapp-gateway.log'), line);
    } catch (e) {}
    try {
        fs.appendFileSync('/tmp/ash-whatsapp-gateway.log', line);
    } catch (e) {}
}

function sleep(ms) {
    return new Promise(resolve => setTimeout(resolve, ms));
}

const client = new Client({
    authStrategy: new LocalAuth({ dataPath: '/var/lib/ash/identity/whatsapp_auth' }),
    puppeteer: { 
        args: ['--no-sandbox', '--disable-setuid-sandbox'],
        executablePath: process.env.PUPPETEER_EXECUTABLE_PATH || undefined
    }
});

client.on('qr', qr => {
    console.log('\n[WhatsApp] Scan this QR code in WhatsApp to link Ash:');
    qrcode.generate(qr, {small: true});
});

client.on('ready', () => {
    clientReady = true;
    logGateway('[WhatsApp] Gateway linked and ready!');
    logGateway(`[WhatsApp] Loaded ${conversationContext.length} persisted context messages`);
    client.sendPresenceAvailable();
    sendGatewayNotice('Ash WhatsApp gateway is back online.');
});

client.on('disconnected', reason => {
    clientReady = false;
    logGateway(`[WhatsApp] Gateway disconnected: ${reason}`);
});

function loadConversationContext() {
    try {
        const raw = fs.readFileSync(WHATSAPP_CONTEXT_FILE, 'utf8');
        const parsed = JSON.parse(raw);
        return Array.isArray(parsed.messages) ? parsed.messages.slice(-MAX_CONTEXT_TURNS) : [];
    } catch (e) {
        return [];
    }
}

function saveConversationContext() {
    try {
        fs.mkdirSync(GATEWAY_STATE_DIR, { recursive: true });
        fs.writeFileSync(WHATSAPP_CONTEXT_FILE, JSON.stringify({
            updated_at: new Date().toISOString(),
            messages: conversationContext.slice(-MAX_CONTEXT_TURNS)
        }, null, 2));
    } catch (e) {
        console.error('[WhatsApp] Failed to persist context:', e.message);
    }
}

function loadNotifyTargets() {
    const fromEnv = (process.env.WHATSAPP_NOTIFY_TO || '')
        .split(',')
        .map(target => target.trim())
        .filter(Boolean);
    try {
        const raw = fs.readFileSync(WHATSAPP_NOTIFY_FILE, 'utf8');
        const parsed = JSON.parse(raw);
        const fromFile = Array.isArray(parsed.targets) ? parsed.targets : [];
        return Array.from(new Set([...fromEnv, ...fromFile]));
    } catch (e) {
        return Array.from(new Set(fromEnv));
    }
}

function saveNotifyTargets() {
    try {
        fs.mkdirSync(GATEWAY_STATE_DIR, { recursive: true });
        fs.writeFileSync(WHATSAPP_NOTIFY_FILE, JSON.stringify({
            updated_at: new Date().toISOString(),
            targets: notifyTargets
        }, null, 2));
    } catch (e) {
        console.error('[WhatsApp] Failed to persist notify targets:', e.message);
    }
}

function rememberNotifyTarget(chatId) {
    if (!chatId || chatId.includes('@g.us') || chatId === 'status@broadcast') return;
    if (!notifyTargets.includes(chatId)) {
        notifyTargets.push(chatId);
        saveNotifyTargets();
    }
}

function rememberContext(role, content) {
    if (!content || !content.trim()) return;
    conversationContext.push({
        role,
        content: content.trim(),
        at: new Date().toISOString()
    });
    conversationContext = conversationContext.slice(-MAX_CONTEXT_TURNS);
    saveConversationContext();
}

function buildConversationContext() {
    if (!conversationContext.length) return '';
    return conversationContext
        .slice(-MAX_CONTEXT_TURNS)
        .map(item => `${item.role}: ${item.content}`)
        .join('\n');
}

async function sendGatewayNotice(text) {
    if (!clientReady || !notifyTargets.length) return;
    await Promise.allSettled(notifyTargets.map(target => client.sendMessage(target, text)));
}

async function shutdown(signal) {
    if (shuttingDown) return;
    shuttingDown = true;
    saveConversationContext();
    saveNotifyTargets();
    try {
        await Promise.race([
            sendGatewayNotice('Ash WhatsApp gateway is restarting now. I will message when I am back online.'),
            new Promise(resolve => setTimeout(resolve, 5000))
        ]);
    } catch (e) {
        console.error('[WhatsApp] Failed to send shutdown notice:', e.message);
    }
    console.log(`[WhatsApp] Saved ${conversationContext.length} context messages before ${signal}`);
    try {
        await client.destroy();
    } catch (e) {}
    process.exit(0);
}

process.on('SIGINT', () => shutdown('SIGINT'));
process.on('SIGTERM', () => shutdown('SIGTERM'));
process.on('beforeExit', saveConversationContext);

function appendChunk(response, payload) {
    try {
        const data = JSON.parse(payload);
        if (data.reasoning) response.reasoning += data.reasoning;
        if (data.token) response.content += data.token;
        else if (data.text) response.content += data.text;

        const choices = data.choices || [];
        if (choices.length) {
            const choice = choices[0];
            const delta = choice.delta || {};
            const message = choice.message || {};
            response.reasoning += (
                delta.reasoning_content ||
                delta.reasoning ||
                message.reasoning_content ||
                message.reasoning ||
                ''
            );
            response.content += (delta.content || message.content || '');
        }
    } catch (e) {}
    return response;
}

function formatThinkingResponse(response) {
    const reasoning = response.reasoning.trim();
    const content = response.content.trim();
    if (!reasoning) return content;
    return `*Ash's thinking*\n${reasoning}\n\n*Ash*\n${content}`.trim();
}

function postStreamingJson(options, payload) {
    return new Promise((resolve, reject) => {
        const body = Buffer.from(JSON.stringify(payload));
        const req = http.request({
            ...options,
            headers: {
                ...options.headers,
                'Content-Length': body.length
            }
        }, res => {
            if (res.statusCode === 404) {
                res.resume();
                reject(new Error('Ash interface endpoint is not available'));
                return;
            }
            if (res.statusCode < 200 || res.statusCode >= 300) {
                res.resume();
                reject(new Error(`HTTP ${res.statusCode}`));
                return;
            }

            const response = { reasoning: '', content: '' };
            let buffer = '';

            res.on('data', chunk => {
                buffer += chunk.toString();
                let newlineIndex;
                while ((newlineIndex = buffer.indexOf('\n')) >= 0) {
                    const line = buffer.substring(0, newlineIndex).trim();
                    buffer = buffer.substring(newlineIndex + 1);

                    if (line.startsWith('data: ')) {
                        const data = line.substring(6).trim();
                        if (data === '[DONE]') {
                            resolve(formatThinkingResponse(response));
                            return;
                        }
                        appendChunk(response, data);
                    } else if (line.startsWith('{')) {
                        appendChunk(response, line);
                    }
                }
            });

            res.on('end', () => resolve(formatThinkingResponse(response)));
        });

        req.on('error', reject);
        req.setTimeout(120000, () => {
            req.destroy(new Error('Request timed out'));
        });
        req.write(body);
        req.end();
    });
}

function postJson(options, payload) {
    return new Promise((resolve, reject) => {
        const body = Buffer.from(JSON.stringify(payload));
        const req = http.request({
            ...options,
            headers: {
                ...options.headers,
                'Content-Length': body.length
            }
        }, res => {
            if (res.statusCode < 200 || res.statusCode >= 300) {
                res.resume();
                reject(new Error(`HTTP ${res.statusCode}`));
                return;
            }

            let body = '';
            res.on('data', chunk => {
                body += chunk.toString();
            });
            res.on('end', () => {
                try {
                    resolve(JSON.parse(body));
                } catch (e) {
                    reject(e);
                }
            });
        });

        req.on('error', reject);
        req.setTimeout(120000, () => {
            req.destroy(new Error('Request timed out'));
        });
        req.write(body);
        req.end();
    });
}

function postBinary(options, buffer) {
    return new Promise((resolve, reject) => {
        const req = http.request({
            ...options,
            headers: {
                ...options.headers,
                'Content-Length': buffer.length
            }
        }, res => {
            if (res.statusCode < 200 || res.statusCode >= 300) {
                res.resume();
                reject(new Error(`HTTP ${res.statusCode}`));
                return;
            }

            let body = '';
            res.on('data', chunk => {
                body += chunk.toString();
            });
            res.on('end', () => {
                try {
                    resolve(JSON.parse(body));
                } catch (e) {
                    reject(e);
                }
            });
        });

        req.on('error', reject);
        req.setTimeout(120000, () => {
            req.destroy(new Error('Request timed out'));
        });
        req.write(buffer);
        req.end();
    });
}

function httpGetBuffer(url, redirects = 0) {
    return new Promise((resolve, reject) => {
        const req = https.get(url, {
            headers: {
                'User-Agent': 'WhatsApp/2.25.1 Mozilla/5.0'
            }
        }, res => {
            if ([301, 302, 303, 307, 308].includes(res.statusCode) && res.headers.location && redirects < 5) {
                res.resume();
                resolve(httpGetBuffer(new URL(res.headers.location, url).toString(), redirects + 1));
                return;
            }
            if (res.statusCode < 200 || res.statusCode >= 300) {
                res.resume();
                reject(new Error(`media CDN HTTP ${res.statusCode}`));
                return;
            }

            const chunks = [];
            res.on('data', chunk => chunks.push(chunk));
            res.on('end', () => resolve(Buffer.concat(chunks)));
        });

        req.on('error', reject);
        req.setTimeout(60000, () => {
            req.destroy(new Error('media CDN request timed out'));
        });
    });
}

function readContextFile(path, maxChars = 40000) {
    try {
        return fs.readFileSync(path, 'utf8').slice(0, maxChars).trim();
    } catch (e) {
        return '';
    }
}

function buildIdentityContext() {
    return IDENTITY_CONTEXT_FILES
        .map(([label, path]) => {
            const text = readContextFile(path);
            return text ? `## ${label}\n${text}` : '';
        })
        .filter(Boolean)
        .join('\n\n');
}

async function askAsh(text) {
    const lowerText = text.toLowerCase();
    const needsLiveTool = [
        'tool',
        'service',
        'systemd',
        'heartbeat',
        'gateway',
        'search online',
        'web search',
        'look online',
        'port',
        'listening',
        '/var/lib/ash',
        'skills'
    ].some(term => lowerText.includes(term));
    try {
        const response = await postStreamingJson(ASH_CHAT_OPTIONS, {
            message: text,
            mute: true,
            source: 'whatsapp',
            thinking: 'high',
            show_thinking: true
        });
        if (response) return response;
        if (needsLiveTool) {
            return 'I tried to use the live Ash tool interface, but it returned an empty response. I will not guess from memory.';
        }
        logGateway('[Ash API] Empty response from interface; falling back to local llama');
    } catch (e) {
        if (needsLiveTool) {
            logGateway(`[Ash API] Tool request could not reach interface: ${e.message}`);
            return `I tried to use the live Ash tool interface, but it is unavailable: ${e.message}. I will not guess from memory.`;
        }
        logGateway(`[Ash API] Interface unavailable: ${e.message}; falling back to local llama`);
    }

    const identityContext = buildIdentityContext();
    const contextSections = [identityContext].filter(Boolean).join('\n\n');
    const messages = contextSections
        ? [
            { role: 'system', content: contextSections },
            { role: 'user', content: text }
        ]
        : [
            { role: 'user', content: text }
        ];

    const data = await postJson(LLAMA_CHAT_OPTIONS, {
        model: LLAMA_MODEL,
        messages,
        max_tokens: 2048,
        temperature: 0.7,
        stream: false
    });
    const choices = data.choices || [];
    return choices[0]?.message?.content?.trim() || '';
}

function firstExisting(paths) {
    return paths.find(candidate => candidate && fs.existsSync(candidate));
}

function mediaExtension(mimetype = '') {
    if (mimetype.includes('ogg')) return '.ogg';
    if (mimetype.includes('mpeg') || mimetype.includes('mp3')) return '.mp3';
    if (mimetype.includes('mp4')) return '.mp4';
    if (mimetype.includes('wav')) return '.wav';
    return '.audio';
}

function decodeMediaKey(mediaKey) {
    if (Buffer.isBuffer(mediaKey)) return mediaKey;
    if (Array.isArray(mediaKey)) return Buffer.from(mediaKey);
    if (mediaKey?.data && Array.isArray(mediaKey.data)) return Buffer.from(mediaKey.data);
    return Buffer.from(String(mediaKey || ''), 'base64');
}

function hkdf(mediaKey, length, info) {
    const salt = Buffer.alloc(32);
    const prk = crypto.createHmac('sha256', salt).update(mediaKey).digest();
    const blocks = [];
    let previous = Buffer.alloc(0);
    let counter = 1;

    while (Buffer.concat(blocks).length < length) {
        previous = crypto
            .createHmac('sha256', prk)
            .update(Buffer.concat([previous, Buffer.from(info), Buffer.from([counter])]))
            .digest();
        blocks.push(previous);
        counter += 1;
    }

    return Buffer.concat(blocks).slice(0, length);
}

function mediaKeyInfoForMessage(msg) {
    const mimetype = String(msg._data?.mimetype || '').toLowerCase();
    if (mimetype.startsWith('audio/')) return 'WhatsApp Audio Keys';
    if (mimetype.startsWith('image/')) return 'WhatsApp Image Keys';
    if (mimetype.startsWith('video/')) return 'WhatsApp Video Keys';
    return 'WhatsApp Document Keys';
}

async function downloadMediaDirectly(msg) {
    const directPath = msg._data?.directPath || msg.directPath;
    const mediaKey = msg.mediaKey || msg._data?.mediaKey;
    if (!directPath || !mediaKey) {
        throw new Error('missing directPath or mediaKey');
    }

    const mediaKeyBuffer = decodeMediaKey(mediaKey);
    if (mediaKeyBuffer.length !== 32) {
        throw new Error(`unexpected mediaKey length ${mediaKeyBuffer.length}`);
    }

    const url = directPath.startsWith('http')
        ? directPath
        : `https://mmg.whatsapp.net${directPath}`;
    const encrypted = await httpGetBuffer(url);
    if (encrypted.length <= 10) {
        throw new Error(`encrypted media too small: ${encrypted.length}`);
    }

    const expanded = hkdf(mediaKeyBuffer, 112, mediaKeyInfoForMessage(msg));
    const iv = expanded.subarray(0, 16);
    const cipherKey = expanded.subarray(16, 48);
    const macKey = expanded.subarray(48, 80);
    const encryptedBody = encrypted.subarray(0, -10);
    const expectedMac = encrypted.subarray(-10);
    const actualMac = crypto.createHmac('sha256', macKey)
        .update(Buffer.concat([iv, encryptedBody]))
        .digest()
        .subarray(0, 10);

    if (!crypto.timingSafeEqual(expectedMac, actualMac)) {
        throw new Error('media MAC verification failed');
    }

    const decipher = crypto.createDecipheriv('aes-256-cbc', cipherKey, iv);
    return Buffer.concat([decipher.update(encryptedBody), decipher.final()]);
}

function describeMessage(msg) {
    return JSON.stringify({
        from: msg.from,
        type: msg.type,
        hasMedia: msg.hasMedia,
        bodyLength: (msg.body || '').length,
        id: msg.id?._serialized,
        mimetype: msg._data?.mimetype,
        dataType: msg._data?.type,
        directPath: Boolean(msg._data?.directPath),
        mediaKey: Boolean(msg._data?.mediaKey),
        size: msg._data?.size,
        duration: msg._data?.duration
    });
}

function isVoiceLikeMessage(msg) {
    const mimetype = String(msg._data?.mimetype || '').toLowerCase();
    const type = String(msg.type || '').toLowerCase();
    return Boolean(msg.hasMedia && (
        type === 'ptt' ||
        type === 'audio' ||
        mimetype.startsWith('audio/')
    ));
}

async function transcribeWhatsAppAudio(msg) {
    fs.mkdirSync(WHATSAPP_TMP_DIR, { recursive: true });
    logGateway(`[WhatsApp Voice] media received ${describeMessage(msg)}`);

    let media;
    let lastError = '';
    for (let attempt = 1; attempt <= 3; attempt += 1) {
        try {
            media = await msg.downloadMedia();
            if (media && media.data) break;
            logGateway(`[WhatsApp Voice] media download empty on attempt ${attempt}; type=${msg.type} hasMedia=${msg.hasMedia} directPath=${Boolean(msg._data?.directPath)}`);
        } catch (e) {
            lastError = e.stack || e.message || String(e);
            logGateway(`[WhatsApp Voice] media download error on attempt ${attempt}: ${lastError}`);
        }
        await sleep(1500 * attempt);
    }

    if (!media || !media.data) {
        try {
            logGateway('[WhatsApp Voice] trying direct CDN media download fallback');
            const directBuffer = await downloadMediaDirectly(msg);
            media = {
                data: directBuffer.toString('base64'),
                mimetype: msg._data?.mimetype || 'audio/ogg'
            };
            logGateway(`[WhatsApp Voice] direct CDN fallback downloaded ${directBuffer.length} bytes`);
        } catch (e) {
            lastError = e.stack || e.message || String(e);
            logGateway(`[WhatsApp Voice] direct CDN fallback failed: ${lastError}`);
        }
    }

    if (!media || !media.data) {
        throw new Error(`voice media download returned empty data after retries${lastError ? `; last error: ${lastError}` : ''}`);
    }

    const stamp = `${Date.now()}-${Math.random().toString(16).slice(2)}`;
    const inputPath = path.join(WHATSAPP_TMP_DIR, `${stamp}${mediaExtension(media.mimetype)}`);
    const wavPath = path.join(WHATSAPP_TMP_DIR, `${stamp}.wav`);

    fs.writeFileSync(inputPath, Buffer.from(media.data, 'base64'));
    logGateway(`[WhatsApp Voice] saved ${media.mimetype || 'unknown'} media to ${inputPath}`);
    const converted = spawnSync('ffmpeg', [
        '-y',
        '-i', inputPath,
        '-ac', '1',
        '-ar', '16000',
        wavPath
    ], { timeout: 60000, stdio: ['ignore', 'ignore', 'pipe'] });

    if (converted.status !== 0) {
        throw new Error(`ffmpeg failed: ${converted.stderr.toString().slice(0, 200)}`);
    }

    const result = await postBinary(ASH_TRANSCRIBE_OPTIONS, fs.readFileSync(wavPath));
    const transcript = (result.text || '').trim();
    logGateway(`[WhatsApp Voice] transcript chars=${transcript.length}`);
    return transcript;
}

function synthesizeVoice(text) {
    const piper = firstExisting(PIPER_CANDIDATES);
    const voiceModel = firstExisting(VOICE_MODEL_CANDIDATES);
    if (!piper || !voiceModel) return '';

    fs.mkdirSync(WHATSAPP_TMP_DIR, { recursive: true });
    const stamp = `${Date.now()}-${Math.random().toString(16).slice(2)}`;
    const wavPath = path.join(WHATSAPP_TMP_DIR, `${stamp}.wav`);
    const oggPath = path.join(WHATSAPP_TMP_DIR, `${stamp}.ogg`);

    const spoken = spawnSync(piper, [
        '-m', voiceModel,
        '--output_file', wavPath
    ], {
        input: text.slice(0, 1800),
        encoding: 'utf8',
        timeout: 90000,
        stdio: ['pipe', 'ignore', 'pipe']
    });

    if (spoken.status !== 0 || !fs.existsSync(wavPath)) {
        console.error('[WhatsApp Voice] Piper failed:', spoken.stderr.toString().slice(0, 200));
        return '';
    }

    const converted = spawnSync('ffmpeg', [
        '-y',
        '-i', wavPath,
        '-c:a', 'libopus',
        '-b:a', '32k',
        '-vbr', 'on',
        oggPath
    ], { timeout: 60000, stdio: ['ignore', 'ignore', 'pipe'] });

    if (converted.status !== 0 || !fs.existsSync(oggPath)) {
        console.error('[WhatsApp Voice] ffmpeg failed:', converted.stderr.toString().slice(0, 200));
        return '';
    }

    return oggPath;
}

async function replyWithTextAndMaybeVoice(msg, responseText, shouldSendVoice) {
    await msg.reply(responseText.trim());
    if (!shouldSendVoice) return;

    const voicePath = synthesizeVoice(responseText);
    if (!voicePath) return;

    const media = MessageMedia.fromFilePath(voicePath);
    await client.sendMessage(msg.from, media, { sendAudioAsVoice: true });
}

client.on('message', async msg => {
    if(msg.from === 'status@broadcast') return;
    logGateway(`[WhatsApp Debug] incoming ${describeMessage(msg)}`);
    
    // STRICT WHITELIST (opt-in via environment variables)
    const allowedNumbers = (process.env.ASH_OWNER_WHATSAPP_NUMBER || '')
        .split(',')
        .map(s => s.trim())
        .filter(Boolean);
    const allowedLids = (process.env.ASH_OWNER_WHATSAPP_LID || '')
        .split(',')
        .map(s => s.trim())
        .filter(Boolean);
    const isOwner = allowedNumbers.some(n => msg.from.includes(n)) ||
        allowedLids.some(l => msg.from.includes(l));
    if (!isOwner) {
        logGateway(`[WhatsApp] Ignored unauthorized message from ${msg.from}`);
        return;
    }
    
    logGateway(`[WhatsApp] Received from ${msg.from}: ${(msg.body || '').slice(0, 500)}`);
    if (msg.hasMedia) {
        logGateway(`[WhatsApp] Media message ${describeMessage(msg)}`);
    }
    rememberNotifyTarget(msg.from);
    
    // Send typing indicator
    msg.getChat().then(chat => {
        chat.sendStateTyping();
    }).catch(()=>{});

    let senderName = process.env.ASH_OWNER_NAME || 'Owner';

    try {
        let bodyText = msg.body || '';
        let fromVoice = false;
        if (isVoiceLikeMessage(msg)) {
            fromVoice = true;
            try {
                bodyText = await transcribeWhatsAppAudio(msg);
                logGateway(`[WhatsApp Voice] Transcript: ${bodyText}`);
            } catch (e) {
                logGateway(`[WhatsApp Voice] Transcription failed: ${e.stack || e.message}`);
                await msg.reply("I couldn't read that voice note yet. Send it as text for now.");
                return;
            }
        }

        if (!bodyText.trim()) {
            logGateway('[WhatsApp] Empty message body after media handling');
            if (fromVoice) {
                await msg.reply("I got the voice note, but the transcription came back empty. Send it once more or as text.");
            }
            return;
        }

        const userText = `[WhatsApp${fromVoice ? ' voice' : ''} | ${senderName}]: ${bodyText}`;
        rememberContext('Pasan', userText);
        const responseText = await askAsh(userText);
        if (responseText.trim()) {
            console.log(`[WhatsApp -> Ash] Replying with ${responseText.trim().length} chars`);
            await replyWithTextAndMaybeVoice(
                msg,
                responseText,
                ENABLE_VOICE_REPLIES || (fromVoice && VOICE_REPLY_FOR_VOICE)
            );
            rememberContext('Ash', responseText.trim());
        } else {
            console.error('[WhatsApp -> Ash] Empty response from all routes');
        }
    } catch (e) {
        console.error('[WhatsApp -> Ash] Error:', e);
    }
});

client.initialize();
