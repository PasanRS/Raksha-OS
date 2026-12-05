import { makeWASocket, useMultiFileAuthState, fetchLatestBaileysVersion } from '@whiskeysockets/baileys';
import express from 'express';
import pino from 'pino';
import qrcode from 'qrcode-terminal';
import fs from 'fs';

const SESSION_DIR = '/var/lib/ash/identity/whatsapp_baileys';
const PORT = 3000;
const OWNER_IDS = [
    ...(process.env.ASH_OWNER_WHATSAPP_NUMBER || '').split(','),
    ...(process.env.ASH_OWNER_WHATSAPP_LID || '').split(',')
].map((s) => s.trim()).filter(Boolean);
const OWNER_NAME = (process.env.ASH_OWNER_NAME || 'Owner').trim();

const logger = pino({ level: 'warn' });
const app = express();
app.use(express.json());

const messageQueue = [];
let sock = null;
let socketGeneration = 0;
let reconnectTimer = null;

async function startSocket() {
    const generation = ++socketGeneration;
    fs.mkdirSync(SESSION_DIR, { recursive: true });
    const { state, saveCreds } = await useMultiFileAuthState(SESSION_DIR);
    const { version } = await fetchLatestBaileysVersion();

    sock = makeWASocket({
        version,
        auth: state,
        logger,
        printQRInTerminal: false,
        browser: ['Ash OS', 'Chrome', '1.0.0']
    });

    sock.ev.on('creds.update', saveCreds);

    sock.ev.on('connection.update', (update) => {
        const { connection, lastDisconnect, qr } = update;
        if (generation !== socketGeneration) return;
        if (qr) {
            console.log('\n[WhatsApp] Scan this QR code to link Ash:');
            qrcode.generate(qr, { small: true });
        }
        if (connection === 'close') {
            const reason = lastDisconnect?.error?.message || 'unknown reason';
            console.log(`[WhatsApp] Connection closed (${reason}). Reconnecting in 3s...`);
            sock = null;
            if (!reconnectTimer) {
                reconnectTimer = setTimeout(() => {
                    reconnectTimer = null;
                    startSocket().catch((error) => {
                        console.error('[WhatsApp] Reconnect failed:', error.message);
                        if (!reconnectTimer) {
                            reconnectTimer = setTimeout(() => {
                                reconnectTimer = null;
                                startSocket().catch((nextError) => {
                                    console.error('[WhatsApp] Reconnect retry failed:', nextError.message);
                                });
                            }, 3000);
                        }
                    });
                }, 3000);
            }
        } else if (connection === 'open') {
            console.log('[WhatsApp] Baileys bridge connected natively to Ash!');
            sock.sendPresenceUpdate('available');
        }
    });

    sock.ev.on('messages.upsert', async ({ messages, type }) => {
        if (type !== 'notify' && type !== 'append') return;

        for (const msg of messages) {
            console.log('[DEBUG-RAW]', JSON.stringify({
                fromMe: msg.key.fromMe,
                remoteJid: msg.key.remoteJid,
                participant: msg.key.participant || null,
                hasMessage: !!msg.message
            }));

            if (!msg.message || msg.key.fromMe) continue;

            const chatId = msg.key.remoteJid;
            const senderId = msg.key.participant || chatId;
            
            // Allowlist logic (opt-in via ASH_OWNER_WHATSAPP_NUMBER / ASH_OWNER_WHATSAPP_LID)
            if (OWNER_IDS.length === 0 || !OWNER_IDS.some((id) => senderId.includes(id) || chatId.includes(id))) {
                continue;
            }

            let body = '';
            if (msg.message.conversation) {
                body = msg.message.conversation;
            } else if (msg.message.extendedTextMessage?.text) {
                body = msg.message.extendedTextMessage.text;
            }

            if (!body) continue;

            const senderName = OWNER_NAME;
            messageQueue.push({
                chatId,
                body,
                senderName,
            });
        }
    });
}

app.get('/messages', (req, res) => {
    const msgs = messageQueue.splice(0, messageQueue.length);
    res.json(msgs);
});

app.post('/send', async (req, res) => {
    if (!sock) return res.status(503).json({ error: 'Not connected' });
    const { chatId, message } = req.body;
    try {
        await sock.sendMessage(chatId, { text: message });
        res.json({ success: true });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

app.post('/typing', async (req, res) => {
    if (!sock) return res.status(503).json({ error: 'Not connected' });
    const { chatId } = req.body;
    try {
        await sock.sendPresenceUpdate('composing', chatId);
        res.json({ success: true });
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

const httpServer = app.listen(PORT, '127.0.0.1', () => {
    console.log(`[Ash] Bridge active on port ${PORT}`);
    startSocket().catch((error) => {
        console.error('[WhatsApp] Initial connection failed:', error.message);
    });
});

httpServer.on('error', (error) => {
    console.error('[Ash] Bridge HTTP server error:', error);
    process.exitCode = 1;
});
