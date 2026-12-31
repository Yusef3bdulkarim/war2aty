import gzip
import hashlib
import json
import random
import sys
from collections import Counter
from pathlib import Path

sys.path.insert(0, "/model/code")

from generate_dizione_figures import digit_token, random_run as figures_run, templates as figures_templates
from generate_dizione_tokens import (ALPHABET, CAMEL, CAPITALS, lexicon_words, random_run as tokens_run,
                                     templates as tokens_templates)
from generate_prepare import WESTERN_DIGITS, golden_records
from dizione import engine as dizione_engine
from dizione import sentence as dizione_sentence
from dizione.convert import to_text
from dizione.symbols import VOWEL_SET
from tiny_voca import infer
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "dizione_pieces.json.gz"
SEED = 20261216
TOKEN_RUNS = 3_000
FIGURE_RUNS = 1_000
MIXED_RUNS = 6_000
JOIN_WORDS = 400
NAMES = ["tung tung tung sahur", "Tung Tung Tung Sahur", "TUNG TUNG TUNG SAHUR", "tung tung tung sahur's",
         "the tung tung tung sahur is here", "tung tung tung tung sahur", "tung tung tung", "tung tung sahur",
         "tung tung tung sahur tung tung tung sahur", "tung TUNG tung sahur", "tung tung tung SAHUR",
         "tung tung tung sahur 5", "Tung", "tung tung tung saHur", "tung tung tung sahur and it",
         "tungTung tung sahur", "tung tungTung sahur", "tung tung tungSahur", "myTung tung tung sahur",
         "myTung tung tung sahur it", "TungTung tung sahur"]
PREFIXED = ["reRun", "interCity", "reApply", "reUse", "interNet", "reRUN", "re run", "inter city", "reIPhone",
            "reTV", "interIOS", "reEnter", "interAct", "the reRun of it", "re", "inter", "re it", "RE run",
            "reOS", "interVIEW", "reiPhone"]
FOLLOWERS = ["and", "or", "if", "it", "all", "apple", "eat", "only", "in", "on", "at", "us", "the", "dog", "Uber",
             "IT", "ok", "a", "an", "I", "of", "up", "every", "after", "over"]


def spellable(words):
    return sorted(word for word in words if set(word) <= ALPHABET - {" ", ",", ":"})


def cased(word, pick):
    return [word, word[:1].upper() + word[1:], word.upper()][pick % 3]


def phrase_runs(phrases):
    runs = []
    for key in phrases:
        words = list(key)
        for pick in range(3):
            phrase = " ".join(cased(word, pick) for word in words)
            runs += [phrase, f"{phrase} it", f"{phrase} apple", f"we {phrase} end", f"I said {phrase}",
                     f"{phrase} and it", f"{phrase} or", f"{phrase} 5", f"it 5 {phrase}", f"{phrase} the end",
                     f"{phrase} {phrase}", " ".join(words[:-1]) + " it", f"{words[0]} x {' '.join(words[1:])}",
                     f"{phrase}'s"]
        camel = words[0] + "".join(word[:1].upper() + word[1:] for word in words[1:])
        glued = "my" + words[0][:1].upper() + words[0][1:] + " " + " ".join(words[1:])
        runs += [camel, f"{camel} it", f"we {camel} end", glued, f"{glued} apple", f"{glued} it"]
    return runs


def function_runs(functions):
    runs = []
    for word in functions:
        for form in sorted({word, word.upper(), word[:1].upper() + word[1:]}):
            runs += [form, f"{form} it", f"it {form}", f"{form} apple", f"the {form} end", f"{form} {form}",
                     f"I {form} you", f"{form} and", f"{form} if", f"{form} or", f"we saw {form}",
                     f"{form} 7", f"{form} the", f"{form} a", f"{form} of the", f"to {form}"]
    return runs


def join_runs(reference, rng, vocabulary):
    endings = set(dizione_sentence._SPLIT) | set(dizione_sentence._RHOTIC) | {"t", "ə"}
    picked = []
    for word in vocabulary:
        phones, _ = reference.word(word)
        if phones and phones[-1][0] in endings:
            picked.append(word)
        if len(picked) == JOIN_WORDS:
            break
    runs = []
    for word in picked + ["it", "at", "the", "to", "for", "after", "her", "car", "here", "there", "your", "fire",
                          "better", "were", "or", "four", "more", "tour", "air", "far", "Peter", "sir"]:
        for follower in rng.sample(FOLLOWERS, 6):
            runs.append(f"{word} {follower}")
        runs.append(f"{word} {rng.choice(FOLLOWERS)} {rng.choice(FOLLOWERS)}")
    return runs


def homograph_runs(reference, rng, vocabulary):
    homographs = reference.homographs
    targets = sorted(homographs.words) + sorted(base + "s" for base in homographs.plural_bases)
    fillers = spellable(reference.functions) + vocabulary[:500]
    runs = []
    for target in targets:
        for _ in range(4):
            words = [rng.choice(fillers) for _ in range(rng.randint(0, 6))]
            words.insert(rng.randint(0, len(words)), cased(target, rng.randint(0, 2)))
            runs.append(" ".join(words))
    for word in sorted(reference.exceptions):
        if homographs.covers(word) and set(word) <= ALPHABET:
            runs += [word, f"I {word} it", f"the {word} is"]
    return runs


def mixed_run(rng, pools):
    words = []
    for _ in range(rng.randint(1, 10)):
        pick = rng.random()
        if pick < 0.06 and words:
            words.append(digit_token(rng))
            continue
        for limit, pool in pools:
            if pick < limit:
                words.append(cased(rng.choice(pool), 0 if rng.random() < 0.7 else rng.randint(1, 2)))
                break
    return " ".join(words)


def case_of(reference, run, result):
    clauses = reference.analyse(run)
    return {
        "input": run,
        "pieces": [[True, value] if is_punct else [False, [to_text(group) for group in value]]
                   for is_punct, value in result],
        "units": [None if kind == "punct" else [[unit.word, unit.source, unit.kind, unit.attach] for unit in value]
                  for kind, value in clauses],
    }


def main():
    import dizione
    reference = dizione.get()
    original = dizione_engine.Phonemizer.pieces
    corpus = {}

    def recording(self, text):
        result = original(self, text)
        corpus[text] = case_of(self, text, result)
        return result

    dizione_engine.Phonemizer.pieces = recording
    try:
        for record in golden_records():
            texts = [utterance["text"] for utterance in record.get("utterances", [])]
            texts += infer.sentences(infer.finished(record["text"].translate(WESTERN_DIGITS)))
            for text in texts:
                try:
                    frontend.phonemize(text)
                except frontend.NothingToPronounce:
                    pass
    finally:
        dizione_engine.Phonemizer.pieces = original
    rng = random.Random(SEED)
    vocabulary = lexicon_words(4_000, rng)
    vowel_first = [word for word in vocabulary if reference.word(word)[0][:1] and
                   reference.word(word)[0][0][0] in VOWEL_SET]
    phrase_words = spellable({word for key in reference.phrases for word in key})
    homograph_words = spellable(reference.homographs.words)
    functions = spellable(reference.functions)
    pools = [(0.35, functions), (0.45, phrase_words), (0.5, homograph_words), (0.65, vowel_first),
             (0.85, vocabulary), (0.9, CAPITALS), (0.93, CAMEL), (0.95, ["tung", "sahur", "re", "inter"]),
             (1.0, ["it", "at", "the", "to", "and", "or", "if", "for", "after", "her"])]
    token_rng = random.Random(SEED + 1)
    figure_rng = random.Random(SEED + 2)
    runs = phrase_runs(reference.phrases) + NAMES + PREFIXED + function_runs(functions)
    runs += join_runs(reference, rng, vocabulary) + homograph_runs(reference, rng, vocabulary)
    runs += [mixed_run(rng, pools) for _ in range(MIXED_RUNS)]
    runs += tokens_templates(token_rng, vocabulary) + [tokens_run(token_rng, vocabulary) for _ in range(TOKEN_RUNS)]
    runs += figures_templates(figure_rng) + [figures_run(figure_rng) for _ in range(FIGURE_RUNS)]
    extra = {}
    for run in runs:
        if run and run not in corpus and run not in extra:
            extra[run] = case_of(reference, run, reference.pieces(run))
    outside = sorted({char for key in list(corpus) + list(extra) for char in key} - ALPHABET)
    if outside:
        raise SystemExit(f"runs hold characters outside the alphabet: {outside!r}")
    sources = Counter(unit[1] for case in list(corpus.values()) + list(extra.values())
                      for clause in case["units"] if clause for unit in clause)
    fixture = {
        "meta": {
            "seed": SEED,
            "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
            "source": "dizione.engine.Phonemizer.pieces of the engine's own phonemizer, at the golden image's model "
                      "revision; a group is to_text of its phones; units are [word, source, kind, attach] per clause "
                      "from analyse, null for a mark",
            "corpus": "every run Phonemizer.pieces receives while tiny_voca.text.phonemize reads each golden "
                      "utterance and each sentence of each golden text",
            "extra": "seeded runs over the alphabet an English run can hold: A-Z a-z 0-9 ' , : and the space",
            "sources": dict(sorted(sources.items())),
        },
        "phrases": {" ".join(key): [kind, [to_text(form) for form in forms], to_text(final) if final is not None else None]
                    for key, (kind, forms, final) in reference.phrases.items()},
        "names": {" ".join(key): [to_text(reference._entry(word, entry)) for word, entry in zip(key, entries)]
                  for key, entries in reference.names.items()},
        "corpus": [corpus[key] for key in sorted(corpus)],
        "extra": [extra[key] for key in sorted(extra)],
    }
    body = json.dumps(fixture, ensure_ascii=False, separators=(",", ":")) + "\n"
    with open(OUTPUT, "wb") as raw, gzip.GzipFile(fileobj=raw, mode="wb", compresslevel=9, mtime=0, filename="") as packed:
        packed.write(body.encode("utf-8"))
    print(f"corpus={len(fixture['corpus'])} extra={len(fixture['extra'])} sources={dict(sorted(sources.items()))} "
          f"-> {OUTPUT}")


if __name__ == "__main__":
    main()
