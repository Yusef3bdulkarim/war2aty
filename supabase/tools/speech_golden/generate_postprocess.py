import gzip
import hashlib
import inspect
import itertools
import json
import os
import random
import sys
from pathlib import Path

if os.environ.get("PYTHONHASHSEED") != "0":
    os.execve(sys.executable, [sys.executable, *sys.argv], {**os.environ, "PYTHONHASHSEED": "0"})

sys.path.insert(0, "/model/code")

from generate_prepare import WESTERN_DIGITS, golden_records
from arz_frontend import lexicon, pipeline, postprocess
from tiny_voca import infer
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "postprocess.json.gz"
SEED = 20261224
FUNCTIONS = ["strip_markup", "prepare_word", "finish_word", "shorten_unstressed", "cairene_stress"]
VOWELS = list("aeiouɑ")
CONSONANTS = list("bdfɡhjklmnpqrstvwzʃʒʔʕħxɣ")
STRIPPED = list("ˤ̪()[]{}.ˈˌ˞̃ʰʲʷ")
LANGUAGE_MARKS = ["(en)", "(arz)", "(en-us)", "(a)", "(abcdefgh)", "(abcdefghi)", "(EN)", "()", "(e n)", "(x-)"]
PROCLITICS = ["wi", "bi", "li", "fi", "wu", "bu", "lu", "fu", "ki", "ka", "ha", "ʕa", "wa", "wo", "mi"]
SUFFIXES = ["hu", "hum", "huːʃ", "kum", "ku", "ha", "haːʃ", "hi", "k", "ʃ", "na", "ni", "t", "ta", ""]


def recorder(calls, name, original):
    signature = inspect.signature(original)

    def recording(*args, **kwargs):
        bound = signature.bind(*args, **kwargs)
        bound.apply_defaults()
        result = original(*args, **kwargs)
        calls[(name, json.dumps(list(bound.arguments.values()), ensure_ascii=False))] = result
        return result

    return recording


def recorded_calls(texts):
    calls = {}
    originals = {name: getattr(pipeline, name) for name in FUNCTIONS}
    for name, original in originals.items():
        if original is not getattr(postprocess, name):
            raise SystemExit(f"the pipeline's {name} is not postprocess's")
        setattr(pipeline, name, recorder(calls, name, original))
    try:
        for text in texts:
            try:
                frontend.phonemize(text)
            except frontend.NothingToPronounce:
                pass
    finally:
        for name, original in originals.items():
            setattr(pipeline, name, original)
    return calls


def corpus_texts():
    texts = []
    for record in golden_records():
        texts += [utterance["text"] for utterance in record.get("utterances", [])]
        texts += infer.sentences(infer.finished(record["text"].translate(WESTERN_DIGITS)))
    return texts


def lexicon_sentences(rng):
    lex = lexicon.for_root(os.environ["ARZ_ESPEAK_ROOT"])
    if lex.source != "tree":
        raise SystemExit(f"the lexicon came from {lex.source!r}, not the tree")
    words = rng.sample(sorted(set(lex.tags) | set(lex.ambiguous) | set(lex.readings)), 12_000)
    return [" ".join(words[i:i + 6]) for i in range(0, len(words), 6)]


def stray_words(rng):
    out = set()
    for symbol in postprocess._STRAY:
        out |= {symbol, symbol + "ː", symbol + symbol, "b" + symbol + "t", "b" + symbol + "ːt", symbol + "a",
                "ba" + symbol, "bi" + symbol + "n", "t" + symbol + "aː", "wi" + symbol, "ba" + symbol + "ːa"}
        out |= {"b" + symbol + other for other in rng.sample(sorted(postprocess._STRAY), 12)}
    return out


def markup_words(rng, words):
    out = set(STRIPPED) | set(LANGUAGE_MARKS)
    out |= {"ba" + mark + "t" + mark for mark in STRIPPED + LANGUAGE_MARKS}
    out |= {mark + "ba" + mark + "ː" for mark in STRIPPED}
    for word in rng.sample(words, min(4_000, len(words))):
        position = rng.randint(0, len(word))
        out.add(word[:position] + rng.choice(STRIPPED + LANGUAGE_MARKS) + word[position:])
    return out


def vowel_runs():
    out = set()
    pieces = [vowel + length for vowel in VOWELS for length in ("", "ː")]
    for first, second in itertools.product(pieces, repeat=2):
        out |= {first + second, "b" + first + second + "t", "j" + first + second, "ba" + "t" + first + second}
    for triple in itertools.product(["a", "aː", "ɑ", "ɑː", "i", "iː", "u"], repeat=3):
        out.add("b" + "".join(triple) + "t")
    return out


def consonant_runs(rng):
    out = set()
    for count in range(1, 6):
        for consonant in CONSONANTS:
            out |= {"a" + consonant * count + "a", consonant * count + "a", "a" + consonant * count,
                    "aː" + consonant * count, "eː" + consonant * count + "a", "a" + consonant + "ː" * count + "a"}
    for proclitic in PROCLITICS:
        out |= {proclitic + tail for tail in ["a", "aːh", "ʔa", "ʔʔamrak", "ʔʔʔa", "ʔ", "ʔʔ", "na", ""]}
    for _ in range(6_000):
        cluster = "".join(rng.choice(CONSONANTS) for _ in range(rng.randint(1, 3)))
        vowel = rng.choice(VOWELS) + rng.choice(["", "ː", "ː"])
        out.add(rng.choice(["", "b", "ʔ", "ka", "kaː"]) + vowel + rng.choice(["", "", "ˈ", "ˌ"]) + cluster
                + rng.choice(SUFFIXES))
    for vowel, consonant, other in itertools.product(VOWELS, "bl", "bl"):
        out |= {vowel + "ː" + consonant + other + tail for tail in ["", "a", "t", "ta", "ː", "ˈa"]}
    return out


def repeated_rewrites():
    out = {"bːadːakː", "bbbaddda", "bɑatɑat", "baɑtaɑt", "aːːbaːː", "ˈbˌaːt", "ˈbˌaːtaː", "ˈˌaːb"}
    out |= {"b" + symbol + "ːː" + tail for symbol in postprocess._STRAY for tail in ("a", "")}
    out |= {"ba" + "ː" * count + tail for count in range(2, 9) for tail in ("", "t", "ta")}
    out |= {head + "ˤ" + tail for head in ["at", "aːt", "atb", "aːtt", "tibat", "tibaːt"]
            for tail in ["", "a", "ta", "na", "tna"]}
    return out


def random_words(rng, count, stress):
    out = set()
    while len(out) < count:
        word = ""
        for _ in range(rng.randint(1, 6)):
            onset = "".join(rng.choice(CONSONANTS) for _ in range(rng.choice([0, 1, 1, 1, 1, 2])))
            vowel = rng.choice(VOWELS) + ("ː" if rng.random() < 0.35 else "")
            coda = "".join(rng.choice(CONSONANTS) for _ in range(rng.choice([0, 0, 0, 1, 1, 2])))
            word += (rng.choice("ˈˌ") if rng.random() < stress else "") + onset + vowel + coda
        out.add(word)
    return out


def syllable_patterns(rng):
    shapes = ["CV", "CVː", "CVC", "CVːC", "CVCC"]
    out = {"", "b", "bt", "ː", "ˈ", "ˌb"}
    for count in range(1, 6):
        for pattern in itertools.product(shapes, repeat=count):
            out.add("".join(rng.choice(CONSONANTS) if c == "C" else rng.choice(VOWELS) if c == "V" else c
                            for c in "".join(pattern)))
    for count in range(6, 10):
        for _ in range(400):
            out.add("".join(rng.choice(CONSONANTS) if c == "C" else rng.choice(VOWELS) if c == "V" else c
                            for c in "".join(rng.choices(shapes, weights=[6, 1, 1, 1, 1], k=count))))
    return out


def synthetic_calls(rng, recorded):
    arguments = [json.loads(key) for _, key in sorted(recorded)]
    raw = sorted({args[0] for args in arguments})
    words = sorted(stray_words(rng) | repeated_rewrites() | vowel_runs() | consonant_runs(rng)
                   | random_words(rng, 12_000, 0.1) | syllable_patterns(rng))
    marked = sorted(markup_words(rng, raw))
    calls = {}

    def call(name, *args):
        calls[(name, json.dumps(list(args), ensure_ascii=False))] = getattr(postprocess, name)(*args)

    for word in marked + words:
        call("strip_markup", word)
        call("prepare_word", word)
    prepared = sorted({postprocess.prepare_word(word) for word in words} | set(words))
    finished = set()
    for word in prepared:
        for repair, keep in itertools.product([True, False], repeat=2):
            call("finish_word", word, repair, keep)
        finished.add(postprocess.finish_word(word))
    stressed = set()
    for word in sorted(finished | syllable_patterns(rng) | random_words(rng, 4_000, 0.3)):
        call("cairene_stress", word)
        stressed |= {word, postprocess.cairene_stress(word)}
    for word in sorted(stressed | random_words(rng, 4_000, 0.5)):
        call("shorten_unstressed", word)
    return calls


def without(calls, seen):
    out = {key: value for key, value in calls.items() if key not in seen}
    seen |= set(out)
    return out


def as_cases(calls):
    out = {name: [] for name in FUNCTIONS}
    for (name, key), result in sorted(calls.items()):
        args = json.loads(key)
        if getattr(postprocess, name)(*args) != result:
            raise SystemExit(f"{name}{tuple(args)} answers differently outside the pipeline")
        out[name].append(args + [result])
    return out


def main():
    rng = random.Random(SEED)
    seen = set()
    corpus = without(recorded_calls(corpus_texts()), seen)
    sentences = without(recorded_calls(lexicon_sentences(rng)), seen)
    synthetic = without(synthetic_calls(rng, set(corpus) | set(sentences)), seen)
    sections = {"corpus": as_cases(corpus), "sentences": as_cases(sentences), "synthetic": as_cases(synthetic)}
    counts = {section: {name: len(cases) for name, cases in calls.items()} for section, calls in sections.items()}
    fixture = {
        "meta": {
            "seed": SEED,
            "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
            "source": "arz_frontend.postprocess, at the golden image's model revision",
            "corpus": "every call the pipeline makes to " + ", ".join(FUNCTIONS) + " while tiny_voca.text.phonemize "
                      "reads each golden record, its utterances and its infer.sentences pieces",
            "sentences": "the same calls recorded while phonemizing seeded sentences of lexicon spellings",
            "synthetic": "direct calls on IPA built around every step: stray symbols, espeak markup, vowel and "
                         "consonant runs, proclitics, suffixes, every syllable pattern up to five syllables",
            "counts": counts,
        },
        **sections,
    }
    payload = json.dumps(fixture, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with OUTPUT.open("wb") as out:
        with gzip.GzipFile(fileobj=out, mode="wb", mtime=0, filename="") as packed:
            packed.write(payload)
    print(json.dumps(counts), OUTPUT.stat().st_size, hashlib.sha256(OUTPUT.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
