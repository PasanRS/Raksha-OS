import re
import os
import json
import sys
import time
import queue
import sounddevice as sd
import numpy as np
from faster_whisper import WhisperModel
from pynput import keyboard
import requests
import subprocess

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
LLAMA_API_URL = "http://127.0.0.1:8080/v1/chat/completions"

MODEL_PATH = os.path.join(BASE_DIR, "en_US-ryan-high.onnx") 
PIPER_BINARY = os.path.join(BASE_DIR, "piper/piper")
IPC_FILE = "/tmp/raksha_voice_ipc.json"

# --- Hardware Audio Config ---
HARDWARE_SAMPLE_RATE = 48000  
CHANNELS = 1
BLOCKSIZE = 4096 

# --- VAD Config (Optimized for Laptop Environment) ---
SILENCE_THRESHOLD = 0.003  # Detects typical physical microphone levels
SILENCE_TIMEOUT = 1.2      # Pauses longer than 1.2s trigger transcription

# --- Global State Machine ---
CURRENT_STATE = "SLEEP"
IS_SPEAKING = False
tts_process = None

audio_queue = queue.Queue()
print("Loading Whisper Speech-to-Text Engine onto CPU...")
whisper_model = WhisperModel("small.en", device="cpu", compute_type="int8")
print("Whisper ready.")

def update_gui_ipc(role, text):
    try:
        with open(IPC_FILE, "w") as f:
            json.dump({"role": role, "text": text}, f)
    except Exception:
        pass

def sanitize_text_for_tts(text):
    cleaned = text.replace("**", "").replace("*", "")
    cleaned = re.sub(r'#+\s', '', cleaned)
    cleaned = re.sub(r'^\s*[-+*]\s+', '', cleaned, flags=re.MULTILINE)
    cleaned = re.sub(r'^\s*\d+\.\s+', '', cleaned, flags=re.MULTILINE)
    cleaned = re.sub(r'\s+', ' ', cleaned).strip()
    return cleaned

def speak_text(raw_text):
    global tts_process, IS_SPEAKING
    if not raw_text.strip():
        return
    print(f"\n-> Ash: {raw_text}")
    update_gui_ipc("assistant", raw_text)
    
    vocal_text = sanitize_text_for_tts(raw_text)
    safe_text = vocal_text.replace("'", "'\\''")
    
    try:
        gen_cmd = f"echo '{safe_text}' | {PIPER_BINARY} -m {MODEL_PATH} --output_file /tmp/ash_speech.wav"
        subprocess.run(gen_cmd, shell=True, check=True, stderr=subprocess.DEVNULL)
        
        IS_SPEAKING = True
        tts_process = subprocess.Popen(["pw-play", "/tmp/ash_speech.wav"], stderr=subprocess.DEVNULL)
    except Exception as e:
        print(f"[AUDIO FAULT] Execution error: {e}")

def query_gemma(prompt):
    payload = {
        "messages": [
            {"role": "system", "content": "Your Name is Ash, you are communicating over a real-time voice interface. Never speak out formatting like lists, bullet points, asterisks, or markdown formatting over the real-time voice interface. Always use a conversational tone."},
            {"role": "user", "content": prompt}
        ],
        "temperature": 0.4 
    }
    try:
        response = requests.post(LLAMA_API_URL, json=payload, timeout=60)
        if response.status_code == 200:
            return response.json()['choices'][0]['message']['content']
        else:
            return f"Backend returned status code: {response.status_code}"
    except Exception as e:
        return f"System communication fault: {str(e)}"

def audio_callback(indata, frames, time_info, status):
    if CURRENT_STATE == "AWAKE":
        audio_queue.put(indata.copy())

def toggle_system_state():
    global CURRENT_STATE
    if CURRENT_STATE == "SLEEP":
        CURRENT_STATE = "AWAKE"
        print("\n[SYSTEM ALERT: NERVOUS SYSTEM ACTIVE - LISTENING]")
        speak_text("System online.")
    else:
        CURRENT_STATE = "SLEEP"
        print("\n[SYSTEM ALERT: CONTAINMENT ACTIVE - DORMANT]")
        speak_text("Going dark.")
        with audio_queue.mutex:
            audio_queue.queue.clear()

# --- HOTKEY TRACKER ---
current_keys = set()

def on_press(key):
    global IS_SPEAKING, tts_process
    current_keys.add(key)
    
    is_ctrl = keyboard.Key.ctrl in current_keys or keyboard.Key.ctrl_l in current_keys or keyboard.Key.ctrl_r in current_keys
    is_shift = keyboard.Key.shift in current_keys or keyboard.Key.shift_l in current_keys or keyboard.Key.shift_r in current_keys
    is_space = keyboard.Key.space in current_keys
    
    if is_ctrl and is_shift and is_space:
        if IS_SPEAKING:
            if tts_process and tts_process.poll() is None:
                tts_process.kill()
            IS_SPEAKING = False
            with audio_queue.mutex:
                audio_queue.queue.clear()
            print("\n[SYSTEM ALERT: ASH INTERRUPTED]")
        else:
            toggle_system_state()
            
        try:
            current_keys.remove(keyboard.Key.space)
        except KeyError:
            pass

def on_release(key):
    try:
        current_keys.remove(key)
    except KeyError:
        pass

listener = keyboard.Listener(on_press=on_press, on_release=on_release)
listener.start()

def main():
    global IS_SPEAKING, tts_process
    print("\n=============================================")
    print("  RAKSHA OS VOICE DAEMON RUNNING OVER BARE METAL")
    print("  Hotkey: Ctrl + Shift + Space to Toggle State")
    print("  Barge-in: Hit the hotkey while Ash is speaking to interrupt him.")
    print("=============================================")
    
    # --- AUTOMATED MICROPHONE ROUTING MATRIX ---
    devices = sd.query_devices()
    try:
        system_default_input = sd.default.device[0]
    except Exception:
        system_default_input = 0
        
    print("\n[AUDIO SCAN] Available input hardware profiles found:")
    mic_device_id = system_default_input
    
    for idx, dev in enumerate(devices):
        if dev['max_input_channels'] > 0:
            is_def_str = " (OS DEFAULT)" if idx == system_default_input else ""
            print(f"  [{idx}] {dev['name']}{is_def_str}")
            
    # Shield logic: If OS default is a monitor/loopback output, find a physical mic
    if mic_device_id is not None and mic_device_id < len(devices):
        initial_name = devices[mic_device_id]['name'].lower()
        if "monitor" in initial_name or "loopback" in initial_name:
            print("  ! Warning: System default is a loopback/monitor device. Scanning for physical microphone...")
            for idx, dev in enumerate(devices):
                if dev['max_input_channels'] > 0:
                    dev_name = dev['name'].lower()
                    if "monitor" not in dev_name and "loopback" not in dev_name:
                        mic_device_id = idx
                        break
                        
    if mic_device_id is not None and mic_device_id < len(devices):
        print(f"\n[SUCCESS] Script binding tightly to input device: [{mic_device_id}] {devices[mic_device_id]['name']}\n")
    else:
        mic_device_id = None
        print("\n[WARNING] No explicit audio inputs identified. Falling back to default sink.\n")
    
    # --- MAIN AUDIO PROCESSING STREAM ---
    with sd.InputStream(device=mic_device_id, samplerate=HARDWARE_SAMPLE_RATE, channels=CHANNELS, blocksize=BLOCKSIZE, callback=audio_callback):
        audio_buffer = []
        user_is_speaking = False
        silence_duration = 0.0
        
        while True:
            if CURRENT_STATE == "AWAKE":
                
                # Echo shield
                if IS_SPEAKING:
                    if tts_process and tts_process.poll() is not None:
                        IS_SPEAKING = False
                        with audio_queue.mutex:
                            audio_queue.queue.clear()
                    else:
                        with audio_queue.mutex:
                            audio_queue.queue.clear()
                    time.sleep(0.1)
                    continue

                while not audio_queue.empty():
                    data = audio_queue.get()
                    audio_buffer.append(data)
                    
                    rms_volume = np.sqrt(np.mean(np.square(data)))
                    
                    if rms_volume > SILENCE_THRESHOLD:
                        user_is_speaking = True
                        silence_duration = 0.0
                    elif user_is_speaking:
                        silence_duration += (BLOCKSIZE / HARDWARE_SAMPLE_RATE)
                
                if user_is_speaking and silence_duration > SILENCE_TIMEOUT:
                    recording = np.concatenate(audio_buffer, axis=0)
                    
                    audio_buffer = []
                    user_is_speaking = False
                    silence_duration = 0.0
                    
                    audio_data = recording.flatten().astype(np.float32)
                    audio_data = audio_data[::3] 
                    
                    segments, info = whisper_model.transcribe(
                        audio_data, 
                        beam_size=3, 
                        language="en", 
                        condition_on_previous_text=False
                    )
                    transcription = " ".join([segment.text for segment in segments]).strip()
                    
                    if transcription:
                        if len(transcription) <= 2 or transcription.lower() in [".", "..", "...", "you", "to me.", "thank you."]:
                            continue
                            
                        print(f"\n-> Heard: '{transcription}'")
                        update_gui_ipc("user", transcription)
                        
                        if "raksha sleep" in transcription.lower() or "go dark" in transcription.lower():
                            toggle_system_state()
                            continue
                        
                        response_text = query_gemma(transcription)
                        speak_text(response_text)
            else:
                time.sleep(0.1)

if __name__ == "__main__":
    main()
