# Round-trip intelligibility check: transcribe TTS output with Meta MMS ASR (Turkmen adapter)
# and report character error rate against the input sentences.
import sys, glob, numpy as np, torch, scipy.io.wavfile as wav, scipy.signal as sig, unicodedata, re
from transformers import Wav2Vec2ForCTC, AutoProcessor
mid = "facebook/mms-1b-all"
proc = AutoProcessor.from_pretrained(mid); model = Wav2Vec2ForCTC.from_pretrained(mid)
proc.tokenizer.set_target_lang("tuk-script_latin"); model.load_adapter("tuk-script_latin"); model.eval()
def load(path):
    sr, a = wav.read(path); a = a.astype(np.float32) / 32768.0
    if a.ndim > 1: a = a.mean(1)
    if sr != 16000: a = sig.resample_poly(a, 16000, sr)
    return a
def asr(a):
    inp = proc(a, sampling_rate=16000, return_tensors="pt")
    with torch.no_grad(): ids = model(**inp).logits.argmax(-1)[0]
    return proc.decode(ids)
def norm(s): return re.sub(r"[^\w ]", "", unicodedata.normalize("NFC", s.lower())).strip()
def cer(r, h):
    d = list(range(len(h)+1))
    for i, rc in enumerate(r, 1):
        p, d[0] = d[0], i
        for j, hc in enumerate(h, 1):
            p, d[j] = d[j], min(d[j]+1, d[j-1]+1, p + (rc != hc))
    return d[len(h)] / max(1, len(r))
sents = [l.strip() for l in open(sys.argv[1], encoding="utf-8") if l.strip()]
for name, files in (("MMS-TTS", sorted(glob.glob(sys.argv[2] + "/mms_0*.wav"))), ("eSpeak NG", sorted(glob.glob(sys.argv[2] + "/espeak_0*.wav"))), ("ONNX server", sorted(glob.glob(sys.argv[2] + "/onnx_0*.wav")))):
    if not files: continue
    tot = 0
    for ref, f in zip(sents, files):
        hyp = asr(load(f)); c = cer(norm(ref), norm(hyp)); tot += c
        print(f"{name} | CER {c:.0%} | {ref} | heard: {hyp}")
    print(f"== {name}: average CER {tot/len(files):.0%}")
