# Turkmen text to speech with an ONNX export of Meta MMS-TTS (tuk-script_latin).
import json, os, re, numpy as np, onnxruntime as ort

_ONES = ["", "bir", "iki", "üç", "dört", "bäş", "alty", "ýedi", "sekiz", "dokuz"]
_TENS = ["", "on", "ýigrimi", "otuz", "kyrk", "elli", "altmyş", "ýetmiş", "segsen", "togsan"]

def _below_thousand(n):
    words = []
    h, rest = divmod(n, 100)
    if h: words += ([_ONES[h]] if h > 1 else []) + ["ýüz"]
    t, o = divmod(rest, 10)
    if t: words.append(_TENS[t])
    if o: words.append(_ONES[o])
    return words

def number_to_words(n):
    if n == 0: return "nol"
    words = []
    for value, name in ((10**9, "milliard"), (10**6, "million"), (1000, "müň")):
        q, n = divmod(n, value)
        if q: words += ([] if (q == 1 and name == "müň") else _below_thousand(q)) + [name]
    return " ".join(words + _below_thousand(n))

class TurkmenTTS:
    def __init__(self, model_dir):
        cfg = json.load(open(os.path.join(model_dir, "tokens.json"), encoding="utf-8"))
        self.vocab, self.pad = cfg["vocab"], cfg["pad_id"]
        self.add_blank, self.sr = cfg["add_blank"], cfg["sampling_rate"]
        so = ort.SessionOptions(); so.intra_op_num_threads = max(1, (os.cpu_count() or 2) // 2)
        self.sess = ort.InferenceSession(os.path.join(model_dir, "model.onnx"), so, providers=["CPUExecutionProvider"])

    def normalize(self, text):
        text = re.sub(r"\d+", lambda m: " " + number_to_words(int(m.group())) + " " if len(m.group()) < 13 else m.group(), text)
        text = text.replace("I", "i").lower()
        text = "".join(c for c in text if c in self.vocab).strip()
        return re.sub(r" +", " ", text)

    def encode(self, text):
        ids = [self.vocab[c] for c in self.normalize(text)]
        if self.add_blank:
            out = [self.pad] * (len(ids) * 2 + 1); out[1::2] = ids; ids = out
        return ids

    def synthesize(self, text, speed=1.0):
        """Returns float32 audio at self.sr. Long text is spoken sentence by sentence."""
        parts = [p for p in re.split(r"(?<=[.!?;:\n])\s*", text) if self.normalize(p)]
        audio = []
        for p in parts:
            ids = np.array([self.encode(p)], dtype=np.int64)
            wav = self.sess.run(None, {"input_ids": ids, "speed": np.array([speed], dtype=np.float32)})[0][0]
            audio += [wav, np.zeros(int(self.sr * 0.25), dtype=np.float32)]
        return np.concatenate(audio) if audio else np.zeros(int(self.sr * 0.1), dtype=np.float32)
