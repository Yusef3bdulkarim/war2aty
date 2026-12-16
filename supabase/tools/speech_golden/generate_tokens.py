import gzip
import hashlib
import itertools
import json
import os
import random
import sys
from pathlib import Path

if os.environ.get("PYTHONHASHSEED") != "0":
    os.execve(sys.executable, [sys.executable, *sys.argv], {**os.environ, "PYTHONHASHSEED": "0"})

sys.path.insert(0, "/model/code")

from generate_construct_state import lexicon_pool
from generate_postprocess import corpus_texts
from generate_runs import mixed_sentences
from arz_frontend import lexicon
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "tokens.json.gz"
SEED = 20261228
TATWEEL = "ـ"
EMOJI = "\U0001F600"
STRESS_MARKS = "ˈˌ"
LONG = "ː"
MARKS = list(frontend.PAUSE_PUNCT)
IPA_ALPHABET = ["a", "ɑ", "b", "ʔ", "x", "ə", "ɹ", LONG, "ˈ", "ˌ", " "]
IPA_WORDS = ["ʔilkitaːb", "ʔˈistanna", "ʔa", "ʔ", "ʔː", "ʔːa", "ʔʔa", "wi", "fa", "w", "ˈ", "ˌa", "kitˈaːb", "mudˈɑrris", "ħadˌd", "bːaː",
             "aːː", "ɹaː", "tʃa", "ə", "əː", EMOJI, "aʔ", "ʔəʔ", "ʔ" + EMOJI + "a", "jˈoːm", "ˈʔiktib", "ˈbab", "ˈəa", "ʔilˈeː", "ɡaː", "gaː", "ɑːɹ"]
IPA_LINES = ["", " ", "ˈ", LONG, "\tʔa\n", " wi  fa "]
ENGLISH_WORDS = [[], [("ə", 0)], [("m", 0), ("iː", 1), ("t", 0)], [("t", 0), ("iː", 1), ("m", 0)], [("ɹ", 0), ("ʌ", 1)], [("iː", 2)],
                 [("tʃ", 0), ("æ", 1)], [("??", 1), ("b", 0)], [("ʔ", 0), ("a", 1)], [("θ", 0)], [("l", 2)]]
PIECES = ["كتاب", "و", "ف", "ا", "ال", "الكتاب", "اكتب", "استنى", "أكتب", "إيه", "آه", "ٱلله", "5", "2.5", "1,500", "٥", "5:30", "كَتَب", "وا",
          "فا", "ب", "ـ", "email", "5G", "a.b", "don't", "الـ", "بالـ", "للـ", "بـ", "وـ", "%", EMOJI, "پ", "-", "&", "x"]
SPLIT_ALPHABET = ["ك", "a", "5", " ", "ٱ", "پ", "%", ".", "،", "؟", "…", "\xa0", "\ufeff"]
TEXT_ALPHABET = ["س", "a", "Z", "9", "'", ".", TATWEEL, " ", "\xa0", "é", "-"]


def answered(phones):
    return None if phones is None else [list(phones.ids), "".join(map(str, phones.stress)),
                                        [i for i, flag in enumerate(phones.optional) if flag]]


def phonemized(text):
    try:
        return answered(frontend.phonemize(text))
    except (frontend.NothingToPronounce, ValueError):
        return None


def recorded(texts, seen):
    original, calls, cases = frontend._egyptian, [], []

    def record(runs, addressee=None, text=None):
        ipa = original(runs, addressee, text)
        calls.append([list(runs), frontend._arabic_text(text), [line or "" for line in ipa]])
        return ipa

    frontend._egyptian = record
    try:
        for text in texts:
            if text in seen:
                continue
            seen.add(text)
            calls.clear()
            answer = phonemized(text)
            cases.append([text, *(calls[0] if calls and calls[0][0] else [[], "", []]), answer])
    finally:
        frontend._egyptian = original
    return cases


def synthetic_texts(rng):
    out = set(PIECES) | {" ".join(pair) for pair in itertools.product(PIECES, repeat=2)}
    for mark in MARKS:
        for left, right in itertools.product(["كتاب", "اكتب", "email", "و", "الـ", "%", ""], repeat=2):
            out |= {f"{left}{mark} {right}", f"{left}{mark}{right}{mark}", f"{left} {mark}{rng.choice(MARKS)} {right}"}
    for one, two in itertools.product(["و", "ف", "اكتب", "email", "كتاب", "%"], ["email", "الـ email", "بـ team", "5", "و"]):
        out |= {f"{one} {two} اكتب", f"كتاب، {one} {two}", f"email {one} {two}", f"email، {one} {two}", f"{one} {two}، ا email"}
    while len(out) < 9_000:
        words = [rng.choice(PIECES) + (rng.choice(MARKS) if rng.random() < 0.2 else "") for _ in range(rng.randint(3, 8))]
        out.add(" ".join(words))
    return sorted(out)


def synthetic_phonemize(rng):
    original, cases = (frontend._egyptian, frontend._english), []
    arabic, english = [], []

    def fake_egyptian(runs, addressee=None, text=None):
        for _ in runs:
            count = rng.choice([0, 1, 1, 1, 2, 3])
            line = " ".join(rng.choice(IPA_WORDS) for _ in range(count)) if count else rng.choice(IPA_LINES)
            arabic.append(line)
        return list(arabic)

    def fake_english(run):
        words = [rng.choice(ENGLISH_WORDS) for _ in range(rng.choice([0, 1, 1, 1, 2, 3]))]
        english.append(words)
        return words

    frontend._egyptian, frontend._english = fake_egyptian, fake_english
    try:
        for text in synthetic_texts(rng):
            for _ in range(3):
                arabic.clear()
                english.clear()
                answer = phonemized(text)
                cases.append([text, list(arabic), list(english), answer])
    finally:
        frontend._egyptian, frontend._english = original
    return cases


def ipa_lines(rng):
    out = set(IPA_LINES) | set(IPA_WORDS)
    for length in range(1, 5):
        out |= {"".join(chosen) for chosen in itertools.product(IPA_ALPHABET, repeat=length)}
    for phone in [*frontend.PHONES, *"ˤ.͡gr", "r͡", "̩", EMOJI, "é"]:
        out |= {phone, phone + LONG, phone + LONG * 2, "ˈ" + phone, "ˌ" + phone + LONG, "ˈ" + LONG + phone, "ˈb" + phone + "a",
                phone + "ˈ", "a" + phone + LONG + "a"}
    while len(out) < 22_000:
        out.add("".join(rng.choice(IPA_ALPHABET) for _ in range(rng.randint(5, 12))))
    return sorted(out)


def strings_over(alphabet, limit, total, rng):
    out = {"".join(chosen) for length in range(limit + 1) for chosen in itertools.product(alphabet, repeat=length)}
    while len(out) < total:
        out.add("".join(rng.choice(alphabet) for _ in range(rng.randint(limit + 1, 14))))
    return sorted(out)


def characters():
    found = {name: [] for name in ("phrase_alone", "pauses", "context_space", "context_dropped", "ipa_vowels", "ipa_doubled",
                                   "ipa_spaces", "ipa_silent")}
    for code in itertools.chain(range(0xD800), range(0xE000, 0x20000)):
        char = chr(code)
        context, long = frontend._arabic_text(f"س{char}س"), frontend.tokenize_ipa(char + LONG)
        shapes = {
            "phrase_alone": bool(frontend.split_phrases(char)),
            "pauses": len(frontend.split_phrases(f"س{char}س")) == 2,
            "context_space": context == "س س",
            "context_dropped": frontend._arabic_text(f"س a{char}س") == "س س",
            "ipa_vowels": long == [[(char + LONG, 0, 0)]],
            "ipa_doubled": long == [[(char, 0, 0), (char, 0, 0)]],
            "ipa_spaces": len(frontend.tokenize_ipa(f"b{char}b")) == 2,
            "ipa_silent": not long,
        }
        for name, holds in shapes.items():
            if holds:
                found[name].append(code)
    return found


def main():
    rng = random.Random(SEED)
    pool = lexicon_pool(lexicon.for_root(os.environ["ARZ_ESPEAK_ROOT"]), rng)
    seen = set()
    corpus = recorded(corpus_texts(), seen)
    sentences = recorded(mixed_sentences(pool, rng), seen)
    synthetic = synthetic_phonemize(rng)
    direct = {
        "tokenize": [[ipa, [[[phone, stress] for phone, stress, _ in word] for word in frontend.tokenize_ipa(ipa)]]
                     for ipa in ipa_lines(rng)],
        "split": [[text, frontend.split_phrases(text)] for text in strings_over(SPLIT_ALPHABET, 3, 12_000, rng)],
        "context": [[text, frontend._arabic_text(text)] for text in strings_over(TEXT_ALPHABET, 3, 8_000, rng)],
    }
    silent = lambda cases: sum(1 for case in cases if case[-1] is None)
    counts = {**{name: [len(cases), silent(cases)] for name, cases in
                 (("corpus", corpus), ("sentences", sentences), ("synthetic", synthetic))},
              **{name: len(cases) for name, cases in direct.items()}}
    meta = {
        "seed": SEED,
        "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
        "source": "tiny_voca.text.phonemize, split_phrases, tokenize_ipa and _arabic_text, at the golden image's model revision",
        "corpus": "[text, arabic runs, context, their IPA, answer]; answer = [token ids, stress digits, optional positions], "
                  "null when there is nothing to pronounce; English comes from dizione",
        "sentences": "the same for seeded sentences that mix Arabic, English, figures and الـ",
        "synthetic": "[text, IPA of each arabic run, words of each english run, answer], with made-up IPA and words",
        "characters": "code points up to U+1FFFF by what each function does with them",
        "counts": counts,
    }
    payload = json.dumps({"meta": meta, "symbols": frontend.SYMBOLS, "corpus": corpus, "sentences": sentences, "synthetic": synthetic,
                          **direct, "characters": characters()}, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with OUTPUT.open("wb") as out:
        with gzip.GzipFile(fileobj=out, mode="wb", mtime=0, filename="") as packed:
            packed.write(payload)
    print(json.dumps(counts), OUTPUT.stat().st_size, hashlib.sha256(OUTPUT.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
