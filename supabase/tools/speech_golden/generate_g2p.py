import gzip
import hashlib
import json
import random
import string
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, "/model/code")

from generate_prepare import WESTERN_DIGITS, golden_records
from tiny_voca import infer
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "g2p.json.gz"
SEED = 20261211
LEXICON_SAMPLE = 6_000
RANDOM_SPELLINGS = 4_000
NEAR_TIE = 0.01
KEPT_EXTRA = 3_000
EDGE_WORDS = ["", "'", "''", "'a'", "a", "z", "x'", "'s", "AbC", "O'Neil", "rock'n'roll", "café", "naïve", "Zoë",
              "ﬁsh", "a" * 60, "qwrtpsdfghjklzxcvbnm", "aeiouaeiou", "q", "xx", "zzz", "yyyy", "pneumonoultra"]


def corpus_words(records, model):
    runs, predicted = set(), set()
    original_english, original_predict = frontend._english, type(model).predict

    def recording_english(run):
        runs.add(run)
        return original_english(run)

    def recording_predict(self, word):
        predicted.add(word)
        return original_predict(self, word)

    frontend._english = recording_english
    type(model).predict = recording_predict
    try:
        for record in records:
            pieces = [utterance["text"] for utterance in record.get("utterances", [])]
            pieces += infer.sentences(infer.finished(record["text"].translate(WESTERN_DIGITS)))
            for piece in pieces:
                try:
                    frontend.phonemize(piece)
                except frontend.NothingToPronounce:
                    pass
    finally:
        frontend._english = original_english
        type(model).predict = original_predict
    words = {word for run in runs for word in run.split()}
    return runs, predicted, words


def random_spelling(rng):
    letters = rng.choice([string.ascii_lowercase, "etaoinshrdlucmfwypvbgkjqxz", "aeiou", "bcdfghjklmnpqrstvwxyz"])
    word = "".join(rng.choice(letters) for _ in range(rng.randint(1, 25)))
    if rng.random() < 0.15:
        place = rng.randint(0, len(word))
        word = word[:place] + "'" + word[place:]
    if rng.random() < 0.2:
        word = word.capitalize() if rng.random() < 0.5 else word.upper()
    return word


def case(model, word):
    spelling = model.spellable(word)
    entry = {"input": word, "spellable": spelling, "symbols": model.predict(word)}
    if spelling:
        top = np.sort(model.log_probabilities(spelling), axis=1)[:, -2:]
        entry["margin"] = round(float((top[:, 1] - top[:, 0]).min()), 6)
    return entry


def kept_extra(rng, cases):
    near = [entry for entry in cases if entry.get("margin", NEAR_TIE) < NEAR_TIE]
    rest = [entry for entry in cases if entry.get("margin", NEAR_TIE) >= NEAR_TIE]
    return sorted(near + rng.sample(rest, KEPT_EXTRA), key=lambda entry: entry["input"])


def main():
    import dizione
    model = dizione.get().model
    records = golden_records()
    runs, predicted, words = corpus_words(records, model)
    rng = random.Random(SEED)
    lexicon = sorted(dizione.get().lexicon)
    extra = set(EDGE_WORDS) | set(rng.sample(lexicon, LEXICON_SAMPLE))
    extra |= {random_spelling(rng) for _ in range(RANDOM_SPELLINGS)}
    corpus = sorted(words | predicted)
    fixture = {
        "meta": {
            "seed": SEED,
            "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
            "g2p_npz_sha256": hashlib.sha256((Path(dizione.get().directory) / "g2p.npz").read_bytes()).hexdigest(),
            "source": "dizione.g2p.Model.predict at the golden image's model revision",
            "corpus": "every word of every English run tiny_voca.text._english hands dizione while "
                      "tiny_voca.text.phonemize reads each golden utterance and each sentence of each golden text, "
                      "and every spelling dizione's guess hands the model on that run",
            "corpus_runs": len(runs),
            "corpus_model_calls": len(predicted),
            "extra_kept": f"every synthetic case with a top-two margin under {NEAR_TIE}, and {KEPT_EXTRA} of the rest",
        },
        "corpus": [case(model, word) for word in corpus],
        "extra": kept_extra(rng, [case(model, word) for word in sorted(extra - set(corpus))]),
    }
    body = json.dumps(fixture, ensure_ascii=False, separators=(",", ":")) + "\n"
    with open(OUTPUT, "wb") as raw, gzip.GzipFile(fileobj=raw, mode="wb", compresslevel=9, mtime=0, filename="") as packed:
        packed.write(body.encode("utf-8"))
    print(f"runs={len(runs)} model_calls={len(predicted)} corpus={len(fixture['corpus'])} "
          f"extra={len(fixture['extra'])} -> {OUTPUT}")


if __name__ == "__main__":
    main()
