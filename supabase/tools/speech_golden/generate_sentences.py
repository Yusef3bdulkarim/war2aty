import gzip
import hashlib
import json
import sys
from pathlib import Path

sys.path.insert(0, "/model/code")

from tiny_voca import infer
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "sentences.jsonl.gz"
WESTERN_DIGITS = str.maketrans("٠١٢٣٤٥٦٧٨٩", "0123456789")


def golden_records():
    with gzip.open(GOLDEN, "rt", encoding="utf-8") as rows:
        next(rows)
        return [json.loads(row) for row in rows]


def stages(record):
    folded = record["text"].translate(WESTERN_DIGITS)
    found = infer.sentences(infer.finished(folded))
    spoken = [utterance["text"] for utterance in record.get("utterances", [])]
    unread = [piece for piece in spoken if not any(piece in sentence for sentence in found)]
    if unread:
        raise SystemExit(f"golden utterance outside every sentence: {unread[0][:40]!r}")
    return {"sentences": found, "clean": [frontend.normalize(sentence) for sentence in found]}


def main():
    records = golden_records()
    meta = {
        "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
        "records": len(records),
        "stages": "sentences = infer.sentences(infer.finished(fold(text))); clean = tiny_voca.text.normalize(sentence)",
    }
    lines = [json.dumps({"meta": meta}, ensure_ascii=False, sort_keys=True)]
    lines += [json.dumps(stages(record), ensure_ascii=False, separators=(",", ":")) for record in records]
    with open(OUTPUT, "wb") as raw, gzip.GzipFile(fileobj=raw, mode="wb", compresslevel=9, mtime=0, filename="") as packed:
        packed.write(("\n".join(lines) + "\n").encode("utf-8"))
    sentences = sum(len(json.loads(line)["sentences"]) for line in lines[1:])
    print(f"records={len(records)} sentences={sentences} -> {OUTPUT}")


if __name__ == "__main__":
    main()
