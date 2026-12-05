import requests
import json
import time
import os

TELEGRAM_TOKEN = os.environ.get("TELEGRAM_BOT_TOKEN", "").strip()
if not TELEGRAM_TOKEN:
    raise SystemExit("[Telegram] TELEGRAM_BOT_TOKEN is not set. Configure /var/lib/ash/identity/.env before enabling ash-telegram.service.")
TELEGRAM_API = f"https://api.telegram.org/bot{TELEGRAM_TOKEN}"
ASH_API = os.environ.get("ASH_INTERFACE_URL", "http://localhost:8891/api/chat-stream")

def send_message(chat_id, text):
    try:
        requests.post(f"{TELEGRAM_API}/sendMessage", json={
            "chat_id": chat_id,
            "text": text
        })
    except Exception as e:
        print(f"[Telegram] Error sending reply: {e}")

def send_typing(chat_id):
    try:
        requests.post(f"{TELEGRAM_API}/sendChatAction", json={
            "chat_id": chat_id,
            "action": "typing"
        })
    except Exception as e:
        print(f"[Telegram] Error sending typing action: {e}")

def process_message(chat_id, text, username):
    print(f"[Telegram] Received from {username}: {text}")
    send_typing(chat_id)

    payload = {"message": f"[Telegram | {username}]: {text}"}
    
    try:
        response = requests.post(ASH_API, json=payload, stream=True)
        response_text = ""
        
        for line in response.iter_lines():
            if line:
                decoded_line = line.decode('utf-8')
                if decoded_line.startswith('data: '):
                    data_str = decoded_line[6:].strip()
                    if data_str == '[DONE]':
                        break
                    try:
                        data_json = json.loads(data_str)
                        if 'token' in data_json:
                            response_text += data_json['token']
                        elif 'text' in data_json:
                            response_text += data_json['text']
                    except Exception:
                        pass

        if response_text.strip():
            send_message(chat_id, response_text.strip())

    except Exception as e:
        print(f"[Ash API] Error connecting to Ash: {e}")

def main():
    print("[Telegram] Gateway linked and polling...")
    offset = None
    while True:
        try:
            req_url = f"{TELEGRAM_API}/getUpdates"
            params = {"timeout": 30}
            if offset:
                params["offset"] = offset

            resp = requests.get(req_url, params=params, timeout=40)
            data = resp.json()

            if data.get("ok"):
                for update in data["result"]:
                    offset = update["update_id"] + 1
                    
                    if "message" in update and "text" in update["message"]:
                        chat_id = update["message"]["chat"]["id"]
                        text = update["message"]["text"]
                        username = update["message"]["from"].get("first_name", "User")
                        
                        process_message(chat_id, text, username)
        except Exception as e:
            print(f"[Telegram] Polling error: {e}")
            time.sleep(5)

if __name__ == "__main__":
    main()
