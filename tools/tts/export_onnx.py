# Export Meta MMS-TTS Turkmen (facebook/mms-tts-tuk-script_latin, CC-BY-NC 4.0) to ONNX
# with a speed input, plus the character table the server needs.
import json, sys, pathlib, torch
from transformers import VitsModel, AutoTokenizer
mid = "facebook/mms-tts-tuk-script_latin"
out = pathlib.Path(sys.argv[1]); out.mkdir(parents=True, exist_ok=True)
tok = AutoTokenizer.from_pretrained(mid)
model = VitsModel.from_pretrained(mid).eval()

class Wrap(torch.nn.Module):
    def __init__(self, m):
        super().__init__(); self.m = m
    def forward(self, input_ids, speed):
        self.m.speaking_rate = speed          # length_scale = 1 / speed inside the model
        return self.m(input_ids=input_ids).waveform

w = Wrap(model).eval()
ids = tok("salam dünýä", return_tensors="pt").input_ids
torch.onnx.export(w, (ids, torch.tensor([1.0])), str(out / "model.onnx"),
                  input_names=["input_ids", "speed"], output_names=["waveform"],
                  dynamic_axes={"input_ids": {1: "chars"}, "waveform": {1: "samples"}},
                  opset_version=17, do_constant_folding=True, dynamo=False)
cfg = {"model": mid, "license": "CC-BY-NC-4.0", "sampling_rate": model.config.sampling_rate,
       "vocab": tok.get_vocab(), "pad_id": 0, "add_blank": bool(tok.add_blank),
       "lower_case": True}
json.dump(cfg, open(out / "tokens.json", "w", encoding="utf-8"), ensure_ascii=False, indent=1)
# Check our own tokenisation matches the reference tokenizer
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from turkmen_tts import TurkmenTTS
t = TurkmenTTS(str(out))
for s in ["Salam! Meniň adym Aman.", "Agyrym bar, lukmany çagyryň.", "Žurnal, ýüz we ňňň?"]:
    ref = tok(s).input_ids
    mine = t.encode(s)
    assert ref == mine, (s, ref, mine)
print("export ok, tokenizer matches;", (out / "model.onnx").stat().st_size // 1048576, "MB")
