import csv
import sys
import time
from pathlib import Path

import soundfile as sf
import torch

MODEL_DIR = Path("/model")
sys.path.insert(0, str(MODEL_DIR / "code"))

import tiny_voca_neural as tvn
from tiny_voca import text as frontend

SAMPLE_RATE = 24000
VOICES = ["arzcs_female", "arzcs_male"]
WESTERN_DIGITS = str.maketrans("٠١٢٣٤٥٦٧٨٩", "0123456789")


def main() -> None:
    torch.set_num_threads(1)
    out_dir = Path("/work/out")
    out_dir.mkdir(exist_ok=True)
    sentences = [line.strip().translate(WESTERN_DIGITS) for line in Path("/work/sentences.txt").read_text(encoding="utf-8").splitlines() if line.strip()]
    model = tvn.load(str(MODEL_DIR / "tiny-voca-neural-egyptian-code-switching.pt"))
    tvn.speak(model, sentences[0], VOICES[0])

    rows = []
    for voice in VOICES:
        for index, sentence in enumerate(sentences, start=1):
            started = time.perf_counter()
            phonemes = frontend.phonemize(sentence)
            frontend_seconds = time.perf_counter() - started
            started = time.perf_counter()
            audio = tvn.speak(model, sentence, voice)
            total_seconds = time.perf_counter() - started
            audio_seconds = len(audio) / SAMPLE_RATE
            name = f"{voice}_{index:02d}.wav"
            sf.write(out_dir / name, audio, SAMPLE_RATE)
            rows.append({
                "file": name,
                "audio_s": round(audio_seconds, 2),
                "frontend_s": round(frontend_seconds, 3),
                "speak_s": round(total_seconds, 3),
                "rtf": round(total_seconds / audio_seconds, 4),
                "phonemes": str(phonemes)[:400],
                "text": sentence,
            })

    with open(out_dir / "timings.csv", "w", newline="", encoding="utf-8-sig") as handle:
        writer = csv.DictWriter(handle, fieldnames=list(rows[0].keys()))
        writer.writeheader()
        writer.writerows(rows)

    total_audio = sum(row["audio_s"] for row in rows)
    total_speak = sum(row["speak_s"] for row in rows)
    print(f"files={len(rows)} audio={total_audio:.1f}s speak={total_speak:.1f}s rtf={total_speak / total_audio:.4f}")


if __name__ == "__main__":
    main()
