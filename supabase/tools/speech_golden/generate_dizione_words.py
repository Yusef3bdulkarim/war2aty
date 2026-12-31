import gzip
import hashlib
import json
import random
import string
import sys
from pathlib import Path

sys.path.insert(0, "/model/code")

from generate_prepare import WESTERN_DIGITS, golden_records
from dizione.convert import convert, to_text
from tiny_voca import infer
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
G2P_FIXTURE = FIXTURES / "g2p.json.gz"
OUTPUT = FIXTURES / "dizione_words.json.gz"
SEED = 20261212
LEXICON_SAMPLE = 2_000
ENDING_BASES = 400
COMPOUNDS = 1_500
PART_STEMS = 300
MODEL_KEPT = 700
CONVERT_WORDS = 8_000
UNALIGNED = 1_000
SPELLINGS = 2_000
IS_WORD = 1_000
SUFFIXES = ["s", "es", "'s", "s'", "ed", "d", "ing", "ly", "ily", "ness", "less", "lessly", "ful", "fully", "ment",
            "ments", "ship", "hood", "like", "dom", "ish", "able", "ism", "ist", "ward", "wards", "age", "er", "ers",
            "est", "y", "ies", "ied", "ves", "es's"]
PREFIXES = ["under", "over", "anti", "semi", "non", "out", "dis", "mis", "un", "in", "re", "pre"]
BRITISH = [("isation", "ization"), ("ising", "izing"), ("ised", "ized"), ("ises", "izes"), ("ise", "ize"),
           ("yse", "yze"), ("our", "or"), ("ourable", "orable"), ("ours", "ors"), ("oured", "ored"),
           ("ouring", "oring"), ("tre", "ter"), ("tres", "ters"), ("bre", "ber"), ("ence", "ense"), ("ogue", "og"),
           ("mme", "m"), ("lled", "led"), ("lling", "ling"), ("ller", "ler"), ("oul", "ol"), ("ae", "e"),
           ("enqui", "inqui")]
EDGE_WORDS = ["", "'", "''", "'s", "s'", "x's", "a's", "ab's", "abc'", "abc123", "123", "4x4", "1080p", "o'neil",
              "rock'n'roll", "leigh", "aleigh", "ableigh", "ableighs", "ableigh's", "virus", "viruses", "abvirus",
              "abcvirus", "abcviruses", "abcvirus's", "coronavirus", "coronaviruses", "kayleigh", "ryleighs",
              "zzzz", "q", "x", "brrr", "hmm", "shh", "pfft", "tsk", "nth", "rhythm", "'em", "'cause", "y'all",
              "ain't", "don't", "o'clock", "a" * 30, "ss", "us", "is", "es", "ies", "ves", "ing", "ed", "ly"]


def word_case(phonemizer, word):
    phonemizer._cache.clear()
    try:
        phones, source = phonemizer.word(word)
    except Exception as error:
        return {"input": word, "error": type(error).__name__}
    return {"input": word, "phones": to_text(phones), "source": source}


def corpus_words(records, phonemizer):
    seen = set()
    original = type(phonemizer).word

    def recording(self, word):
        seen.add(word)
        return original(self, word)

    type(phonemizer).word = recording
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
        type(phonemizer).word = original
    return seen


def ending_variants(word):
    out = [word + suffix for suffix in SUFFIXES]
    out += [prefix + word for prefix in PREFIXES]
    if word.endswith("y"):
        out += [word[:-1] + ending for ending in ("ies", "ied", "ily", "ier", "iness", "iful", "ies'")]
    if word.endswith("e"):
        out += [word[:-1] + ending for ending in ("ing", "ed", "er", "able", "y")]
    if word[-1] in "bcdfgklmnprstvz":
        out += [word + word[-1] + ending for ending in ("ed", "ing", "er", "y")]
    if word.endswith("f"):
        out.append(word[:-1] + "ves")
    if word.endswith("fe"):
        out.append(word[:-2] + "ves")
    if word.endswith("le"):
        out.append(word[:-2] + "ly")
    for old, new in BRITISH:
        if new in word:
            out.append(word.replace(new, old, 1))
    return out


def model_flags(phonemizer, word):
    model = phonemizer.model
    calls = []
    original = type(phonemizer).guess

    def recording(self, spelling):
        symbols = model.predict(model.spellable(spelling))
        bare = [k for k, symbol in enumerate(symbols)
                if symbol == "R" and not any(0 <= j < len(symbols) and symbols[j][-1] in "012" for j in (k - 1, k + 1))]
        calls.append({"bare_r": bool(bare), "no_vowel": not any(s[-1] in "012" for s in symbols)})
        return original(self, spelling)

    type(phonemizer).guess = recording
    try:
        phonemizer._cache.clear()
        phonemizer.word(word)
    except Exception:
        pass
    finally:
        type(phonemizer).guess = original
    return any(call["bare_r"] or call["no_vowel"] for call in calls)


def kept_words(rng, phonemizer, cases):
    model = [case for case in cases if case.get("source") == "model"]
    rest = [case for case in cases if case.get("source") != "model"]
    flagged = [case for case in model if model_flags(phonemizer, case["input"])]
    plain = [case for case in model if case not in flagged]
    sample = rng.sample(plain, max(0, min(len(plain), MODEL_KEPT - len(flagged))))
    return sorted(rest + flagged + sample, key=lambda case: case["input"]), len(flagged)


def convert_case(phonemizer, word, symbols):
    runs = phonemizer.aligner.align(word, symbols)
    case = {"word": word, "arpabet": " ".join(symbols), "runs": runs}
    try:
        case["phones"] = to_text(convert(word, symbols, runs))
    except Exception as error:
        case["error"] = type(error).__name__
    return case


def restressed(rng, symbols):
    return [symbol[:-1] + rng.choice("012") if symbol[-1] in "012" else symbol for symbol in symbols]


def convert_cases(rng, phonemizer, lexicon):
    model = phonemizer.model
    words = rng.sample([word for word in lexicon if word.isalpha() and word.isascii()], CONVERT_WORDS)
    cases = []
    for word in words:
        spelling = model.spellable(word)
        symbols = model.predict(spelling)
        if not symbols:
            continue
        cases.append(convert_case(phonemizer, spelling, symbols))
        cases.append(convert_case(phonemizer, spelling, restressed(rng, symbols)))
    long_words = [word for word in words if len(word) >= 9][:UNALIGNED]
    for word in long_words:
        spelling = model.spellable(word)
        symbols = model.predict(spelling)
        if symbols:
            cases.append(convert_case(phonemizer, spelling, symbols[:max(1, len(spelling) // 5 - 1)]))
    return cases


def random_letters(rng):
    letters = string.ascii_letters + string.digits + "'"
    word = "".join(rng.choice(letters) for _ in range(rng.randint(0, 8)))
    return word + "'s" if rng.random() < 0.2 else word


def spell_cases(rng, phonemizer):
    inputs = sorted({random_letters(rng) for _ in range(SPELLINGS)} | {"", "'s", "A's", "ABC'S", "x", "W"})
    return [{"input": word, "phones": to_text(phonemizer.spell(word))} for word in inputs]


def is_word_cases(rng, phonemizer, lexicon):
    words = set(rng.sample(lexicon, IS_WORD // 2)) | set(phonemizer.functions) | set(phonemizer.exceptions)
    words |= {"".join(rng.choice(string.ascii_lowercase) for _ in range(rng.randint(1, 6))) for _ in range(IS_WORD // 2)}
    words |= {"constructor", "__proto__", "toString", "hasOwnProperty", ""}
    return [{"input": word, "value": phonemizer.is_word(word)} for word in sorted(words)]


def synthetic_words(rng, phonemizer, lexicon):
    plain = [word for word in lexicon if word.isalpha() and word.isascii() and len(word) >= 3]
    words = set(EDGE_WORDS) | set(rng.sample(lexicon, LEXICON_SAMPLE))
    words |= set(phonemizer.exceptions) | set(phonemizer.functions) | set(string.ascii_lowercase)
    for word in rng.sample(plain, ENDING_BASES):
        words.update(ending_variants(word))
    long_parts = [word for word in plain if len(word) >= 4]
    for _ in range(COMPOUNDS):
        left, right = rng.choice(long_parts), rng.choice(long_parts)
        words.add(left + right)
        words.add(left + right + "s")
    for stem in rng.sample(plain, PART_STEMS):
        words.update(stem + tail for tail in ("leigh", "leighs", "leigh's", "virus", "viruses", "virus's"))
    with gzip.open(G2P_FIXTURE, "rt", encoding="utf-8") as handle:
        spellings = json.load(handle)
    words |= {case["input"].lower() for case in spellings["corpus"] + spellings["extra"]}
    return words


def main():
    import dizione
    phonemizer = dizione.get()
    records = golden_records()
    corpus = sorted(corpus_words(records, phonemizer))
    rng = random.Random(SEED)
    lexicon = sorted(phonemizer.lexicon)
    extra = synthetic_words(rng, phonemizer, lexicon) - set(corpus)
    extra_cases, flagged = kept_words(rng, phonemizer, [word_case(phonemizer, word) for word in sorted(extra)])
    fixture = {
        "meta": {
            "seed": SEED,
            "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
            "lexicon_sha256": hashlib.sha256((Path(phonemizer.directory) / "lexicon.tsv").read_bytes()).hexdigest(),
            "source": "dizione.engine.Phonemizer.word / spell / is_word and dizione.convert.convert "
                      "at the golden image's model revision",
            "corpus": "every spelling Phonemizer.word receives while tiny_voca.text.phonemize reads each golden "
                      "utterance and each sentence of each golden text",
            "extra_kept": f"every synthetic word not read by the model, every model word whose prediction has a bare R "
                          f"or no vowel ({flagged}), and seeded others up to {MODEL_KEPT} model words",
            "lexicon_words": len(lexicon),
        },
        "corpus": [word_case(phonemizer, word) for word in corpus],
        "extra": extra_cases,
        "convert": convert_cases(rng, phonemizer, lexicon),
        "spell": spell_cases(rng, phonemizer),
        "is_word": is_word_cases(rng, phonemizer, lexicon),
    }
    body = json.dumps(fixture, ensure_ascii=False, separators=(",", ":")) + "\n"
    with open(OUTPUT, "wb") as raw, gzip.GzipFile(fileobj=raw, mode="wb", compresslevel=9, mtime=0, filename="") as packed:
        packed.write(body.encode("utf-8"))
    sources = {}
    for case in fixture["corpus"] + fixture["extra"]:
        key = case.get("source", case.get("error"))
        sources[key] = sources.get(key, 0) + 1
    print(f"corpus={len(fixture['corpus'])} extra={len(fixture['extra'])} sources={sources} flagged={flagged} "
          f"convert={len(fixture['convert'])} spell={len(fixture['spell'])} is_word={len(fixture['is_word'])} -> {OUTPUT}")


if __name__ == "__main__":
    main()
