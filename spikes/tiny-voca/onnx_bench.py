import json
import sys
import time
from pathlib import Path

import numpy as np
import onnxruntime as ort
import soundfile as sf

MODEL_DIR = Path("/model")
sys.path.insert(0, str(MODEL_DIR / "code"))

from tiny_voca import text as frontend

SAMPLE_RATE = 24000
HOP = 256
VOICES = {"arzcs_male": 0, "arzcs_female": 1}
WESTERN_DIGITS = str.maketrans("٠١٢٣٤٥٦٧٨٩", "0123456789")


def main() -> None:
    out_dir = Path("/work/out")
    out_dir.mkdir(exist_ok=True)
    sentences = [line.strip().translate(WESTERN_DIGITS) for line in Path("/work/sentences.txt").read_text(encoding="utf-8").splitlines() if line.strip()]

    options = ort.SessionOptions()
    options.intra_op_num_threads = 1
    options.inter_op_num_threads = 1
    session = ort.InferenceSession(str(MODEL_DIR / "tiny-voca-neural-egyptian-fp32.onnx"), options, providers=["CPUExecutionProvider"])
    print("inputs", [(i.name, i.type, i.shape) for i in session.get_inputs()])
    print("outputs", [(o.name, o.type, o.shape) for o in session.get_outputs()])

    utterances = []
    for index, sentence in enumerate(sentences, start=1):
        phones = frontend.phonemize(sentence)
        utterances.append({"index": index, "text": sentence, "tokens": list(phones.ids), "stress": list(phones.stress)})

    first = utterances[0]
    session.run(None, {
        "tokens": np.array([first["tokens"]], dtype=np.int64),
        "stress": np.array([first["stress"]], dtype=np.int64),
        "voice": np.array([1], dtype=np.int64),
        "speed": np.array([1.0], dtype=np.float32),
    })

    total_audio = 0.0
    total_compute = 0.0
    for voice_name, voice_id in VOICES.items():
        for utterance in utterances:
            started = time.perf_counter()
            audio, durations = session.run(None, {
                "tokens": np.array([utterance["tokens"]], dtype=np.int64),
                "stress": np.array([utterance["stress"]], dtype=np.int64),
                "voice": np.array([voice_id], dtype=np.int64),
                "speed": np.array([1.0], dtype=np.float32),
            })
            compute = time.perf_counter() - started
            samples = audio[0]
            total_audio += len(samples) / SAMPLE_RATE
            total_compute += compute
            peak = float(np.max(np.abs(samples)))
            if peak > 0.95:
                samples = samples * (0.95 / peak)
            sf.write(out_dir / f"onnx_{voice_name}_{utterance['index']:02d}.wav", samples, SAMPLE_RATE)
            if voice_name == "arzcs_female":
                utterance["frames_per_token"] = durations[0].tolist()

    (out_dir / "utterances.json").write_text(json.dumps({"sample_rate": SAMPLE_RATE, "hop": HOP, "voices": VOICES, "utterances": utterances}, ensure_ascii=False), encoding="utf-8")
    print(f"onnx files={2 * len(utterances)} audio={total_audio:.1f}s compute={total_compute:.2f}s rtf={total_compute / total_audio:.4f}")


if __name__ == "__main__":
    main()
