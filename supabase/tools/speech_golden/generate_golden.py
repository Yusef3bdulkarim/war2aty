import gzip
import json
import os
import platform
import re
import sys
from pathlib import Path

sys.path.insert(0, "/model/code")

import numpy
from tiny_voca import infer
from tiny_voca import text as frontend

TOOL_DIR = Path(__file__).resolve().parent
REPO_DIR = TOOL_DIR.parents[2]
VOICE_LINES = REPO_DIR / "docs" / "features" / "F37-voice-lines.md"
CORPUS = Path("/opt/espeak-arz/egyptian-tts/arz_100k.jsonl.gz")
OUTPUT = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech" / "golden.jsonl.gz"
CORPUS_ROWS = 2000
MAX_TOKENS = json.loads(Path("/model/config.json").read_text(encoding="utf-8"))["max_tokens"]
UTTERANCE_LIMIT = MAX_TOKENS - 12
WESTERN_DIGITS = str.maketrans("٠١٢٣٤٥٦٧٨٩", "0123456789")
VOICE_LINE_ROW = re.compile(r"^\|\s*\d+\s*\|\s*`([a-z_]+)`\s*\|\s*([^|]+?)\s*\|")


class WordTooLong(ValueError):
    pass


def lines_of(path):
    return [line.strip() for line in path.read_text(encoding="utf-8").splitlines() if line.strip()]


def voice_lines():
    found = [match.group(2) for line in VOICE_LINES.read_text(encoding="utf-8").splitlines()
             if (match := VOICE_LINE_ROW.match(line))]
    if not found:
        raise SystemExit(f"no voice lines found in {VOICE_LINES}")
    return found


def corpus_lines():
    taken = []
    with gzip.open(CORPUS, "rt", encoding="utf-8") as rows:
        for row in rows:
            if len(taken) == CORPUS_ROWS:
                break
            taken.append(json.loads(row)["raw"].strip())
    return taken


def inputs():
    yield from (("voice_line", text) for text in voice_lines())
    yield from (("app_line", text) for text in lines_of(TOOL_DIR / "app_lines.txt"))
    yield from (("case", text) for text in lines_of(TOOL_DIR / "cases.txt"))
    yield from (("corpus", text) for text in corpus_lines())


def utterances(text):
    folded = text.translate(WESTERN_DIGITS)
    addressee = frontend.passage_addressee(folded)
    spoken = []

    def read(piece):
        own = frontend.sentence_addressee(piece)
        try:
            phones = frontend.phonemize(piece, addressee=addressee if own is None else None)
        except frontend.NothingToPronounce:
            return
        if len(phones) <= UTTERANCE_LIMIT:
            spoken.append({
                "text": piece,
                "tokens": list(phones.ids),
                "stress": list(phones.stress),
                "ipa": list(phones.diacritized),
                "unknown": list(phones.unknown),
            })
            return
        pieces = infer.shorter(piece)
        if not pieces:
            raise WordTooLong(piece)
        for part in pieces:
            read(part)

    for sentence in infer.sentences(infer.finished(folded)):
        read(sentence)
    return spoken


def record(source, text):
    try:
        return {"source": source, "text": text, "utterances": utterances(text)}
    except WordTooLong:
        return {"source": source, "text": text, "error": "word_too_long"}


def meta(counts):
    return {
        "model_repo": os.environ["MODEL_REPO"],
        "model_revision": os.environ["MODEL_REVISION"],
        "frontend_fingerprint": frontend.frontend_fingerprint(),
        "frontend_runtime": frontend.frontend_runtime(),
        "utterance_limit": UTTERANCE_LIMIT,
        "digits_folded": "٠١٢٣٤٥٦٧٨٩ -> 0123456789",
        "corpus": f"first {CORPUS_ROWS} rows of egyptian-tts/arz_100k.jsonl.gz, column raw",
        "python": platform.python_version(),
        "numpy": numpy.__version__,
        "counts": counts,
    }


def main():
    records = [record(source, text) for source, text in inputs()]
    counts = {}
    for item in records:
        counts[item["source"]] = counts.get(item["source"], 0) + 1
    lines = [json.dumps({"meta": meta(counts)}, ensure_ascii=False, sort_keys=True)]
    lines += [json.dumps(item, ensure_ascii=False, separators=(",", ":")) for item in records]
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    with open(OUTPUT, "wb") as raw, gzip.GzipFile(fileobj=raw, mode="wb", compresslevel=9, mtime=0, filename="") as packed:
        packed.write(("\n".join(lines) + "\n").encode("utf-8"))
    errors = sum(1 for item in records if "error" in item)
    silent = sum(1 for item in records if item.get("utterances") == [])
    unknown = sum(1 for item in records for u in item.get("utterances", []) if u["unknown"])
    print(f"records={len(records)} {counts} errors={errors} nothing_to_read={silent} with_unknown={unknown} -> {OUTPUT}")


if __name__ == "__main__":
    main()
