import requests
import json
import time
import os
import threading
from concurrent.futures import ThreadPoolExecutor

BRIDGE_API = "http://localhost:3000"
ASH_API = os.environ.get("ASH_INTERFACE_URL", "http://localhost:8891/api/chat-stream")
STREAM_TIMEOUT = float(os.environ.get("ASH_WHATSAPP_STREAM_TIMEOUT", "3600"))
MAX_IN_FLIGHT = max(1, int(os.environ.get("ASH_WHATSAPP_MAX_IN_FLIGHT", "2")))
executor = ThreadPoolExecutor(max_workers=MAX_IN_FLIGHT, thread_name_prefix="ash-whatsapp")

def send_typing(chat_id):
    try:
        requests.post(f"{BRIDGE_API}/typing", json={"chatId": chat_id})
    except:
        pass

def send_message(chat_id, text):
    try:
        requests.post(f"{BRIDGE_API}/send", json={"chatId": chat_id, "message": text})
    except Exception as e:
        print(f"[Poller] Error sending message to bridge: {e}")

def process_message(msg):
    chat_id = msg.get("chatId")
    text = msg.get("body", "").strip()
    sender_name = msg.get("senderName", "User")
    
    if not text:
        return
        
    print(f"[WhatsApp] Received from {sender_name}: {text}")
    send_typing(chat_id)
    
    payload = {"message": text, "mute": True, "source": "whatsapp"}
    
    finished = threading.Event()

    def progress_update():
        if not finished.wait(20):
            send_message(chat_id, "Ash is still working on this and will send the result when it is complete.")

    threading.Thread(target=progress_update, name="ash-whatsapp-progress", daemon=True).start()

    try:
        response = requests.post(
            ASH_API,
            json=payload,
            stream=True,
            timeout=(10, STREAM_TIMEOUT),
        )
        response.raise_for_status()
        response_text = ""
        
        try:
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
        finally:
            response.close()
        
        if response_text.strip():
            send_message(chat_id, response_text.strip())
            
    except Exception as e:
        print(f"[Ash API] Error connecting: {e}")
        send_message(chat_id, f"Ash could not complete that task: {e}")
    finally:
        finished.set()

def main():
    print("[Poller] Starting native Ash WhatsApp Poller...")
    while True:
        try:
            resp = requests.get(f"{BRIDGE_API}/messages", timeout=10)
            if resp.status_code == 200:
                messages = resp.json()
                for msg in messages:
                    executor.submit(process_message, msg)
        except Exception as e:
            print(f"[Poller] Bridge polling error: {e}")
        
        time.sleep(1)

if __name__ == "__main__":
    main()
