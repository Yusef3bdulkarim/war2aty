import gzip
import hashlib
import json
import random
import sys
from pathlib import Path

sys.path.insert(0, "/model/code")

from generate_dizione_tokens import lexicon_words
from generate_prepare import WESTERN_DIGITS, golden_records
from dizione import homographs as dizione_homographs
from dizione.homographs import Homographs
from tiny_voca import infer
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "dizione_homographs.json.gz"
DATA = Path("/model/phonemizer") / "homographs.json"
SEED = 20261215
RANDOM_PER_WORD = 40
MARKS = [".", ",", "?", "!", ";", ":", "'", '"', "(", ")", "—", "…"]
SHAPES = ["Paris", "John", "IBM", "running", "quickly", "played", "cats", "dog's", "glass", "bus", "led", "sly", "ring",
          "bed", "x", "1990", "3", "42", "he'll", "we've", "they'll", "I've", "can't", "it's", "Running", "Played",
          "Quickly", "Cats", "THE", "To", "A", "I"]


def variants(word):
    return sorted({word, word[:1].upper() + word[1:], word.upper()})


def rule_sentences(rules, fillers):
    out = []
    for word, word_rules in rules.items():
        for target in variants(word):
            for _, conditions in word_rules:
                for name, words in conditions:
                    for cue in sorted(words) or ["it"]:
                        if name == "aux":
                            out += [([cue, target], 1, False), ([cue, "not", target], 2, False),
                                    ([cue, "you", target], 2, False), ([cue, "really", "the", target], 3, False),
                                    ([cue, "quickly", "never", "it", "my", "a", target], 6, False),
                                    (["so", cue, "they", "very", target, "."], 4, False)]
                        elif name == "before":
                            out += [([cue, target], 1, False), ([cue, "very", target], 2, False),
                                    ([cue, "the", target], 2, False), ([cue, "not", "always", target], 3, False)]
                        elif name == "next":
                            out += [([target, cue], 0, False), (["we", target, cue, "."], 1, False),
                                    (["we", target, ".", cue], 1, False), (["the", target], 1, False),
                                    (["the", target, "."], 1, False)]
                        elif name == "near":
                            for gap in range(0, 9):
                                middle = fillers[:gap]
                                out += [([cue, *middle, target], gap + 1, False),
                                        ([target, *middle, cue], 0, False),
                                        ([cue, ".", *middle, target], gap + 2, False)]
                        elif name == "first":
                            out += [([target, "it"], 0, False), (["so", ".", target, "it"], 2, False),
                                    (["so", target, "it"], 1, False), (["(", target], 1, False)]
                        else:
                            out += [([cue, target], 1, True), ([cue, target], 1, False), (["x", cue, target], 2, True),
                                    ([cue, "x", target], 2, True), ([target], 0, True)]
    return out


def random_sentences(rng, targets, fillers):
    out = []
    for word in targets:
        for _ in range(RANDOM_PER_WORD):
            tokens = []
            for _ in range(rng.randint(0, 16)):
                pick = rng.random()
                if pick < 0.15:
                    tokens.append(rng.choice(MARKS))
                elif pick < 0.25:
                    tokens.append(rng.choice(SHAPES))
                elif pick < 0.3:
                    tokens.append(rng.choice(targets))
                else:
                    tokens.append(rng.choice(fillers))
            index = rng.randint(0, len(tokens))
            tokens.insert(index, rng.choice(variants(word)))
            out.append((tokens, index, rng.random() < 0.25))
    return out


def case_of(reference, word, tokens, index, joined, result):
    base = word if word in reference.words else word[:-1]
    return {
        "word": word,
        "tokens": list(tokens),
        "index": index,
        "joined": joined,
        "phones": result[0],
        "ending": result[1],
        "base": base,
        "sense": reference.choose(base, tokens, index, joined)["id"],
        "scores": reference.scores(base, tokens, index),
    }


def key_of(word, tokens, index, joined):
    return json.dumps([word, list(tokens), index, joined], ensure_ascii=False)


def main():
    import dizione
    reference = dizione.get().homographs
    original = Homographs.pronounce
    corpus = {}

    def recording(self, word, tokens, index, joined=False):
        result = original(self, word, tokens, index, joined)
        corpus[key_of(word, tokens, index, joined)] = case_of(self, word, tokens, index, joined, result)
        return result

    Homographs.pronounce = recording
    try:
        for record in golden_records():
            pieces = [utterance["text"] for utterance in record.get("utterances", [])]
            pieces += infer.sentences(infer.finished(record["text"].translate(WESTERN_DIGITS)))
            for piece in pieces:
                try:
                    frontend.phonemize(piece)
                except frontend.NothingToPronounce:
                    pass
    finally:
        Homographs.pronounce = original
    rng = random.Random(SEED)
    fillers = sorted(dizione_homographs._TAG) + lexicon_words(1_500, rng)
    targets = sorted(reference.words) + sorted(base + "s" for base in reference.plural_bases)
    extra = {}
    for tokens, index, joined in rule_sentences(reference.rules, fillers) + random_sentences(rng, targets, fillers):
        word = tokens[index].lower()
        if not reference.covers(word):
            raise SystemExit(f"not a homograph: {word!r}")
        key = key_of(word, tokens, index, joined)
        if key not in corpus:
            extra[key] = case_of(reference, word, tokens, index, joined,
                                 reference.pronounce(word, tokens, index, joined))
    fixture = {
        "meta": {
            "seed": SEED,
            "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
            "homographs_sha256": hashlib.sha256(DATA.read_bytes()).hexdigest(),
            "source": "dizione.homographs.Homographs of the engine's own phonemizer, at the golden image's model "
                      "revision: pronounce, then choose and scores on the word or its plural base",
            "corpus": "every call Homographs.pronounce receives while tiny_voca.text.phonemize reads each golden "
                      "utterance and each sentence of each golden text",
            "extra": "seeded sentences: every hand rule's cue words, and random sentences around every homograph "
                     "and every plural base",
        },
        "rules": {word: [[sense, [[name, sorted(words)] for name, words in conditions]]
                         for sense, conditions in word_rules]
                  for word, word_rules in reference.rules.items()},
        "corpus": [corpus[key] for key in sorted(corpus)],
        "extra": [extra[key] for key in sorted(extra)],
    }
    body = json.dumps(fixture, ensure_ascii=False, separators=(",", ":")) + "\n"
    with open(OUTPUT, "wb") as raw, gzip.GzipFile(fileobj=raw, mode="wb", compresslevel=9, mtime=0, filename="") as packed:
        packed.write(body.encode("utf-8"))
    print(f"corpus={len(fixture['corpus'])} extra={len(fixture['extra'])} -> {OUTPUT}")


if __name__ == "__main__":
    main()
