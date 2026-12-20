# Synthesise Turkmen samples with Meta MMS-TTS (facebook/mms-tts-tuk-script_latin, CC-BY-NC 4.0).
import sys, pathlib, torch, numpy as np, scipy.io.wavfile as wav
from transformers import VitsModel, AutoTokenizer
model_id = "facebook/mms-tts-tuk-script_latin"
tok = AutoTokenizer.from_pretrained(model_id)
model = VitsModel.from_pretrained(model_id).eval()
out = pathlib.Path(sys.argv[2]); out.mkdir(parents=True, exist_ok=True)
lines = [l.strip() for l in open(sys.argv[1], encoding="utf-8") if l.strip()]
torch.manual_seed(1)
pieces = []
sr = model.config.sampling_rate
for i, text in enumerate(lines, 1):
    inputs = tok(text, return_tensors="pt")
    with torch.no_grad():
        audio = model(**inputs).waveform[0].numpy()
    wav.write(out / f"mms_{i:02d}.wav", sr, (audio * 32767).clip(-32768, 32767).astype(np.int16))
    pieces += [audio, np.zeros(int(sr * 0.6), dtype=audio.dtype)]
all_audio = np.concatenate(pieces)
wav.write(out / "mms_turkmen_sample.wav", sr, (all_audio * 32767).clip(-32768, 32767).astype(np.int16))
print("sampling rate", sr, "tokens unknown check:", [tok.convert_ids_to_tokens(tok(l).input_ids) for l in lines[:1]])
