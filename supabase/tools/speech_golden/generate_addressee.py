import gzip
import hashlib
import inspect
import json
import os
import random
import sys
from pathlib import Path

if os.environ.get("PYTHONHASHSEED") != "0":
    os.execve(sys.executable, [sys.executable, *sys.argv], {**os.environ, "PYTHONHASHSEED": "0"})

sys.path.insert(0, "/model/code")

from generate_prepare import WESTERN_DIGITS, golden_records
from arz_frontend import gender, lexicon
from tiny_voca import infer
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "addressee.json.gz"
SEED = 20261220
LETTERS = "ءآأؤإئابةتثجحخدذرزسشصضطظعغفقكلمنهوىي"
HARAKAT = "ًٌٍَُِّْ"
FUNCTIONS = ["detect_addressee", "addressee_cues", "_is_fem_adj", "_is_masc_adj", "_is_state", "_imp_fs_like",
             "_is_2fs_form", "_is_verb_k"]
WORD_FUNCTIONS = ["_is_fem_adj", "_is_masc_adj", "_imp_fs_like", "_is_2fs_form", "_is_verb_k"]
PUNCTUATION = ["،", ",", ".", "؟", "?", "!", ":", ";", "؛", "…", "؟!", "..", "،،"]
SPACES = [" ", " ", " ", "  ", "\t", " ", " ", "\u001c"]
PREFIXES = ["", "", "", "و", "ف", "مش", "ال", "وال"]
ENDINGS = ["", " ", "\n"]
SOFTENERS = ["مش", "لسه", "لسة", "كمان", "برضه"]
EXTRA_WORDS = ["ده", "دي", "النهارده", "خالص", "دلوقتي", "البيت", "الشغل", "حاجة", "كتير", "أوي", "قوي", "يعني", "اللي",
               "بتاعي", "عربيتك", "جديدة", "أحمد", "مريم"]
VERB_KS = ["شافتك", "لقيتك", "سبتك", "خلتك", "حسيتك", "سمعتك", "بشوفك", "هلاقيك", "مشفتكش", "وشفتك", "تشوفك",
           "اشوفك", "ألاقيك", "شفتك", "لاقيتك", "يلاقيك", "فلقيتك", "عربيتك", "بيتك", "شكلك"]


def serial(value):
    if isinstance(value, dict):
        return sorted([key, item] for key, item in value.items())
    if isinstance(value, tuple):
        return list(value)
    return value


def recorder(calls, name, original, lex):
    signature = inspect.signature(original)

    def recording(*args, **kwargs):
        bound = signature.bind(*args, **kwargs)
        bound.apply_defaults()
        values = dict(bound.arguments)
        if "lex" in values:
            if values.pop("lex") is not lex:
                raise SystemExit(f"{name} was called without the tree's lexicon")
        if name == "addressee_cues" and values["qmarks"] is None:
            raise SystemExit("addressee_cues was called without qmarks")
        result = original(*args, **kwargs)
        key = json.dumps([serial(value) for value in values.values()], ensure_ascii=False)
        calls.setdefault((name, key), serial(result))
        return result

    return recording


def recording(lex, run):
    calls = {}
    originals = {name: getattr(gender, name) for name in FUNCTIONS}
    for name, original in originals.items():
        setattr(gender, name, recorder(calls, name, original, lex))
    try:
        run()
    finally:
        for name, original in originals.items():
            setattr(gender, name, original)
    return calls


def phonemized_calls(texts, lex):
    def run():
        for text in texts:
            try:
                frontend.phonemize(text)
            except frontend.NothingToPronounce:
                pass

    return recording(lex, run)


def detected_calls(texts, lex):
    def run():
        for text in texts:
            gender.detect_addressee(text, lex)

    return recording(lex, run)


def answer(name, args, lex):
    if name == "addressee_cues":
        words, qmarks = args
        return serial(gender.addressee_cues(words, lex, {key: value for key, value in qmarks}))
    function = getattr(gender, name)
    if "lex" in inspect.signature(function).parameters:
        if name == "_is_state":
            word, g, loose = args
            return function(word, lex, g, loose=loose)
        return serial(function(*args, lex=lex))
    return function(*args)


def as_cases(calls, lex):
    out = {name: [] for name in FUNCTIONS}
    for (name, key), result in sorted(calls.items()):
        args = json.loads(key)
        if answer(name, args, lex) != result:
            raise SystemExit(f"{name}{tuple(args)} answers differently outside the pipeline")
        out[name].append(args + [result])
    return out


def corpus_texts():
    texts = []
    for record in golden_records():
        texts += [utterance["text"] for utterance in record.get("utterances", [])]
        texts += infer.sentences(infer.finished(record["text"].translate(WESTERN_DIGITS)))
    return texts


def pools(lex, rng):
    spellings = sorted(set(lex.tags) | set(lex.ambiguous) | set(lex.readings))
    tagged = sorted(lex.tags)

    def by_bit(bit, count):
        words = [w for w in tagged if lex.tags[w] & bit]
        return rng.sample(words, min(count, len(words)))

    imperatives = by_bit(lexicon.IMPMS, 600)
    ambiguous = sorted(lex.ambiguous)
    ambiguous_i = [w for w in ambiguous if w.endswith("ي")]
    out = {
        "adjf": by_bit(lexicon.ADJF, 800),
        "adjm": by_bit(lexicon.ADJM, 600),
        "p2fs": by_bit(lexicon.P2FS, 900),
        "k2fs": by_bit(lexicon.K2FS, 500),
        "imp_fs": [w + "ي" for w in imperatives],
        "imperatives": imperatives,
        "ambiguous": rng.sample(ambiguous, min(800, len(ambiguous))),
        "ambiguous_i": rng.sample(ambiguous_i, min(600, len(ambiguous_i))),
        "adjectives": rng.sample(sorted(lex.adjectives), min(500, len(lex.adjectives))),
        "verbs": rng.sample(sorted(lex.verbs), min(300, len(lex.verbs))),
        "persons": by_bit(lexicon.P1S, 300) + by_bit(lexicon.P23, 300) + by_bit(lexicon.P3MS, 200)
        + by_bit(lexicon.P3FS, 200) + by_bit(lexicon.PPL, 200),
        "ki": rng.sample([w for w in spellings if w.endswith("كي") or w.endswith("كيش")], 600),
        "ish": rng.sample([w for w in spellings if w.endswith("يش")], 400),
        "li": rng.sample([w for w in spellings if w.endswith("لي")], 400),
        "ta": rng.sample([w for w in spellings if w.endswith("ة") and not w.startswith("ال")], 800),
        "random": rng.sample(spellings, 2_000),
    }
    out["tables"] = sorted(gender.FEMALE_NAMES | gender.MALE_NAMES | gender.FEM_VOCATIVE | gender.MASC_VOCATIVE
                           | gender.FEM_FORMS | gender.MASC_ADJ | gender._FEM_STATES | gender._EVALUATIVE
                           | gender._EXCLAM | gender._ADDR_ADJ_BEFORE | gender._QUESTION
                           | gender._COMPLEMENT_TAKERS | gender._ADDR_STRONG | gender._NOT_2FS | gender.FEM_PRON
                           | gender.SECOND_PRON | gender.SECOND_CONJ | gender.FIRST_PERSON | gender.THIRD_F
                           | gender.THIRD_M | gender.PLURAL_PRON | gender.NAME_WORDS)
    out["takers"] = sorted({w + suffix for w in gender._COMPLEMENT_TAKERS for suffix in ("ة", "ه", "")})
    out["shaped"] = shaped_words(rng)
    return out


def shaped_words(rng):
    out = set()
    heads = ["", "", "م", "ما", "ت", "مت", "ماتت", "و", "ف", "مش", "ال", "يا", "بت", "هت", "مب"]
    tails = ["ة", "ه", "انة", "انه", "ان", "ية", "كي", "كيش", "يش", "ليش", "يكي", "ليكي", "ي", "لي", "يلي", "تي", "ك"]
    while len(out) < 3_000:
        stem = "".join(rng.choice(LETTERS) for _ in range(rng.randint(0, 4)))
        middle = rng.choice(["", "", "ا"]) if len(stem) == 1 else ""
        out.add(rng.choice(heads) + stem + middle + rng.choice(tails))
    return sorted(out)


def prefixed(words, rng):
    out = set(words)
    for word in words:
        out.add(rng.choice(PREFIXES) + word)
    return out


def template_texts(p, rng):
    texts = set()
    fem_names = sorted(gender.FEMALE_NAMES)
    male_names = sorted(gender.MALE_NAMES)
    vocatives = sorted(gender.FEM_VOCATIVE | gender.MASC_VOCATIVE)
    targets = fem_names + male_names + vocatives + sorted(gender._EXCLAM) + rng.sample(p["ta"], 300) \
        + ["ال" + v for v in vocatives] + [w + "تي" for w in rng.sample(p["random"], 100)] + p["shaped"][:300]
    for target in targets:
        texts.add(f"يا {target}")
        texts.add(f"يا{target}")
        texts.add(f"يا {target}، {rng.choice(p['random'])}")
        texts.add(f"{rng.choice(p['random'])} يا {target}")
    for name in fem_names + male_names + rng.sample(p["random"], 400) + rng.sample(p["ta"], 100):
        for punct in ("،", ",", "!"):
            texts.add(f"{rng.choice(SPACES)}{name}{rng.choice(['', ' '])}{punct} {rng.choice(p['random'])}")
        for punct in ("", "؟", "?", "!", ".", "؟!", "..."):
            texts.add(f"{rng.choice(p['random'])}{rng.choice(['،', ','])}{rng.choice(SPACES)}{name}{punct}"
                      f"{rng.choice(ENDINGS)}")
        texts.add(f"{name}ِ، {rng.choice(p['random'])}")
    for pronoun in sorted(gender.SECOND_PRON | gender.SECOND_CONJ | gender.FEM_PRON):
        for word in rng.sample(p["adjf"], 40) + rng.sample(p["adjm"], 30) + sorted(gender.MASC_ADJ)[:40] \
                + rng.sample(p["ta"], 30) + ["ال" + w for w in rng.sample(p["adjf"], 30)] \
                + ["ال" + w for w in rng.sample(p["ta"], 20)] + rng.sample(p["adjectives"], 20):
            texts.add(f"{pronoun} {word}")
            texts.add(f"{pronoun} {rng.choice(SOFTENERS)} {word}")
            texts.add(f"{rng.choice(p['random'])} {pronoun} {word} {rng.choice(EXTRA_WORDS)}")
        texts.add(f"{pronoun}، {rng.choice(p['adjf'])}")
        texts.add(f"{pronoun} {rng.choice(SOFTENERS)}")
        texts.add(pronoun)
    adjectives = p["adjf"] + p["adjm"] + sorted(gender.MASC_ADJ) + sorted(gender._FEM_STATES) \
        + sorted(gender._EVALUATIVE) + p["takers"] + p["ta"][:300] + p["adjectives"]
    followers = p["persons"] + sorted(gender.FIRST_PERSON | gender.THIRD_F | gender.THIRD_M) + p["p2fs"][:100]
    for word in sorted(set(adjectives)):
        for before in rng.sample(sorted(gender._ADDR_ADJ_BEFORE), 3) + rng.sample(p["random"], 1):
            texts.add(f"{before} {rng.choice(PREFIXES)}{word} {rng.choice(followers)}")
        texts.add(f"{word} {rng.choice(followers)} {rng.choice(followers)}")
        texts.add(f"{word}{rng.choice(PUNCTUATION)} {rng.choice(followers)}")
        texts.add(f"{rng.choice(sorted(gender._ADDR_STRONG))} {rng.choice(p['random'])} {word}")
        texts.add(f"{rng.choice(sorted(gender._QUESTION))} {rng.choice(p['random'])} {word}")
        texts.add(f"{rng.choice(p['random'])} {word}{rng.choice(['؟', '?', '؟!'])}")
        texts.add(word)
    for taker in p["takers"]:
        for prefix in ("", "مش ", "و", "ف", "مش", "ومش"):
            texts.add(f"{prefix}{taker} {rng.choice(p['persons'])}")
    for word in p["p2fs"] + p["k2fs"] + p["ki"] + p["ish"] + p["li"] + p["ambiguous"] + sorted(gender.FEM_FORMS) \
            + sorted(gender._NOT_2FS) + ["و" + w for w in sorted(gender._NOT_2FS)] \
            + ["ف" + w for w in sorted(gender._NOT_2FS)] + p["shaped"]:
        texts.add(f"{rng.choice(p['random'])} {word} {rng.choice(EXTRA_WORDS)}")
    for first in p["imp_fs"] + p["ambiguous_i"] + sorted(gender.FEM_FORMS):
        texts.add(f"{first} {rng.choice(p['imp_fs'] + p['ambiguous_i'] + sorted(gender.FEM_FORMS))}")
        texts.add(f"{first} {rng.choice(p['random'])}")
    for verb in VERB_KS + rng.sample(p["random"], 50):
        for word in rng.sample(p["adjf"], 10) + rng.sample(p["ta"], 5) + sorted(gender.FEMALE_NAMES)[:3] \
                + ["ال" + w for w in rng.sample(p["adjf"], 2)]:
            texts.add(f"{verb} {word}")
            texts.add(f"{rng.choice(p['random'])} {verb} {word}")
    for word in rng.sample(p["random"], 400) + VERB_KS:
        base = word[:-1] if len(word) > 2 else word
        for letter in ("ك", "ت"):
            for mark in ("ِ", "َ"):
                after = rng.choice(["", " ", "ة", "ا", "،", "ً"])
                texts.add(f"{base}{letter}{mark}{after} {rng.choice(p['random'])}")
    return texts


def random_texts(p, rng, count):
    pool = sorted(set(p["adjf"] + p["adjm"] + p["p2fs"] + p["k2fs"] + p["imp_fs"] + p["ambiguous"] + p["ta"]
                      + p["persons"] + p["tables"] + p["takers"] + p["random"] + p["shaped"] + VERB_KS + EXTRA_WORDS))
    texts = set()
    while len(texts) < count:
        parts = []
        for _ in range(rng.randint(1, 7)):
            roll = rng.random()
            if roll < 0.12:
                parts.append(rng.choice(PUNCTUATION))
            elif roll < 0.2:
                parts.append("يا")
            else:
                word = rng.choice(pool)
                if rng.random() < 0.05:
                    at = rng.randint(1, len(word))
                    word = word[:at] + rng.choice(HARAKAT) + word[at:]
                parts.append(word)
        text = ""
        for part in parts:
            glue = "" if part in PUNCTUATION and rng.random() < 0.7 else rng.choice(SPACES)
            text += (glue if text else rng.choice(["", "", " "])) + part
        texts.add(text + rng.choice(["", "", " ", "؟", "."]))
    return texts


def direct_calls(p, rng, lex):
    words = set()
    for name in ("adjf", "adjm", "p2fs", "k2fs", "imp_fs", "imperatives", "ambiguous", "ambiguous_i", "adjectives",
                 "verbs", "persons", "ki", "ish", "li", "ta", "tables", "takers", "shaped"):
        words |= set(p[name])
    words |= {w[:-1] for w in p["imp_fs"]} | set(VERB_KS) | {"", "ال", "م", "ي", "مش"}
    words |= {w + suffix for w in rng.sample(p["imperatives"], 200) for suffix in ("يه", "يها", "يني", "يش", "ينيش")}
    words = sorted(prefixed(words, rng))
    calls = {}
    for word in words:
        for name in WORD_FUNCTIONS:
            calls[(name, json.dumps([word], ensure_ascii=False))] = None
        for g in ("f", "m"):
            for loose in (False, True):
                calls[("_is_state", json.dumps([word, g, loose], ensure_ascii=False))] = None
    return {key: answer(key[0], json.loads(key[1]), lex) for key in calls}


def imperative_host_words(lex):
    spellings = sorted(set(lex.tags) | set(lex.ambiguous) | set(lex.readings))

    def imp_ms_rows(host):
        return any(f.tense == "imp" and f.person == "ms" and not f.clitics for _, fl in lex.form_rows(host) for f in fl)

    hosts = [h for h in spellings if not lex.tag(h) & lexicon.IMPMS and (lex.is_ambiguous(h) or imp_ms_rows(h))]
    impf = [w for w in spellings if w.endswith("ي") and lex.is_ambiguous(w)
            and (lex.default_kind(w) or ("",))[0] == "impf"]
    return sorted({h + "ي" for h in hosts} | set(impf))


def host_calls(lex):
    calls = {}
    for word in imperative_host_words(lex):
        for name in ("_imp_fs_like", "_is_2fs_form"):
            calls[(name, json.dumps([word], ensure_ascii=False))] = None
    return {key: answer(key[0], json.loads(key[1]), lex) for key in calls}


def without(calls, seen):
    out = {key: value for key, value in calls.items() if key not in seen}
    seen |= set(out)
    return out


def main():
    root = os.environ["ARZ_ESPEAK_ROOT"]
    lex = lexicon.for_root(root)
    if lex.source != "tree":
        raise SystemExit(f"the lexicon came from {lex.source!r}, not the tree")
    gender.use_word_sets(*lexicon.live_word_sets(root))
    seen = set()
    corpus = without(phonemized_calls(corpus_texts(), lex), seen)
    rng = random.Random(SEED)
    p = pools(lex, rng)
    texts = sorted(template_texts(p, rng)) + sorted(random_texts(p, rng, 30_000))
    sentence_calls = without(detected_calls(texts, lex), seen)
    synthetic = without({**direct_calls(p, rng, lex), **host_calls(lex)}, seen)
    fixture = {
        "meta": {
            "seed": SEED,
            "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
            "source": "arz_frontend.gender's addressee detection with the fork's tree lexicon (source 'tree') and "
                      "its live word sets, at the golden image's model revision",
            "corpus": "every call to " + ", ".join(FUNCTIONS) + " made while tiny_voca.text.phonemize reads each "
                      "golden record, its utterances and its infer.sentences pieces (lex dropped, qmarks as sorted "
                      "pairs, tuples as lists)",
            "sentences": "the same calls recorded while detect_addressee reads seeded texts around every cue: "
                         "vocatives, names before / after a comma, ـكِ / ـكَ, 2nd-person pronouns + adjectives, "
                         "adjectives after each _ADDR_ADJ_BEFORE word, 2fs forms, imperative pairs, ـك verbs + "
                         "adjectives, questions, and random mixes",
            "synthetic": "direct calls of the word helpers (and _is_state for both genders, loose or not) on "
                         "lexicon, table and shaped spellings with prefixes; _imp_fs_like / _is_2fs_form on every host "
                         "without the IMPMS tag that is ambiguous or has an imp.ms row, + ي, and every ambiguous ـي "
                         "spelling whose default kind is impf",
            "counts": {},
        },
        "corpus": as_cases(corpus, lex),
        "sentences": as_cases(sentence_calls, lex),
        "synthetic": as_cases(synthetic, lex),
    }
    fixture["meta"]["counts"] = {section: {name: len(cases) for name, cases in fixture[section].items()}
                                 for section in ("corpus", "sentences", "synthetic")}
    payload = json.dumps(fixture, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with OUTPUT.open("wb") as out:
        with gzip.GzipFile(fileobj=out, mode="wb", mtime=0, filename="") as packed:
            packed.write(payload)
    print(json.dumps(fixture["meta"]["counts"]), OUTPUT.stat().st_size)


main()
