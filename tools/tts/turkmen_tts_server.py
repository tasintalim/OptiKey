# Local Turkmen voice for OptiKey. Speaks the small part of the MaryTTS HTTP API that
# OptiKey uses (GET /voices, GET /process), on 127.0.0.1:59125, so OptiKey's existing
# MaryTTS option can use it without code changes.
import io, os, sys, time, wave, threading, urllib.parse, numpy as np
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler
from turkmen_tts import TurkmenTTS

VOICE = "mms-tuk tk_TM female vits"
base = os.path.dirname(sys.executable if getattr(sys, "frozen", False) else os.path.abspath(__file__))
model_dir = os.path.join(base, "model")
tts = TurkmenTTS(model_dir)
lock = threading.Lock()
# OptiKey asks twice for each phrase: first OUTPUT_TYPE=REALISED_DURATIONS (to learn how
# long the sound is), then OUTPUT_TYPE=AUDIO. Keep the last result so it is made only once.
cache = {"key": None, "audio": None}

def synth_cached(text, speed):
    with lock:
        key = (text, round(speed, 3))
        if cache["key"] != key:
            cache["audio"] = tts.synthesize(text, speed)
            cache["key"] = key
        return cache["audio"]

def durations_text(seconds):
    # MaryTTS REALISED_DURATIONS: "#" line, then "<end time> 125 <phone>" lines.
    # OptiKey reads the first number of the last line with Convert.ToSingle in the
    # PC's own culture, where the decimal mark may be a comma. Milliseconds with an
    # exponent ("1234E-3") parse the same way in every culture.
    ms = max(1, int(round(seconds * 1000)))
    return "#\n%dE-3 125 _\n" % ms

def to_wav(audio, sr, volume=1.0):
    pcm = np.clip(audio * volume, -1.0, 1.0)
    pcm = (pcm * 32767).astype("<i2")
    buf = io.BytesIO()
    with wave.open(buf, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes(pcm.tobytes())
    return buf.getvalue()

def param(qs, name, key, default):
    # e.g. effect_Rate_parameters=durScale:1.5;
    v = qs.get(name, [""])[0]
    for item in v.split(";"):
        if item.startswith(key + ":"):
            try: return float(item.split(":", 1)[1].replace(",", "."))
            except ValueError: pass
    return default

class Handler(BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def send(self, code, body, ctype):
        self.send_response(code); self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body))); self.end_headers(); self.wfile.write(body)
    def do_GET(self):
        url = urllib.parse.urlsplit(self.path)
        if url.path == "/voices":
            return self.send(200, (VOICE + "\r\n").encode("utf-8"), "text/plain; charset=UTF-8")
        if url.path == "/version":
            return self.send(200, b"Turkmen voice for OptiKey (MMS-TTS)\r\n", "text/plain")
        if url.path == "/process":
            qs = urllib.parse.parse_qs(url.query, keep_blank_values=True, encoding="utf-8", errors="replace")
            text = qs.get("INPUT_TEXT", [""])[0]
            dur = param(qs, "effect_Rate_parameters", "durScale", 1.0)   # OptiKey: 0.1 .. 3.0, 1.5 = normal
            vol = param(qs, "effect_Volume_parameters", "amount", 1.0)
            speed = max(0.5, min(2.0, 1.5 / dur if dur > 0 else 1.0))
            audio = synth_cached(text, speed)
            out = qs.get("OUTPUT_TYPE", ["AUDIO"])[0].upper()
            if out == "REALISED_DURATIONS":
                body = durations_text(len(audio) / float(tts.sr)).encode("ascii")
                return self.send(200, body, "text/plain; charset=UTF-8")
            return self.send(200, to_wav(audio, tts.sr, vol), "audio/x-wav")
        self.send(404, b"not found", "text/plain")

if __name__ == "__main__":
    tts.synthesize("salam")  # warm up
    try:
        srv = ThreadingHTTPServer(("127.0.0.1", 59125), Handler)
    except OSError:
        print("Port 59125 is busy: another voice server is already running.")
        time.sleep(3)
        sys.exit(0)
    print("Turkmen voice for OptiKey is running on http://127.0.0.1:59125 (close this window to stop)")
    srv.serve_forever()
