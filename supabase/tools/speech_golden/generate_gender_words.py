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
OUTPUT = FIXTURES / "gender_words.json.gz"
SEED = 20261219
LETTERS = "ءآأؤإئابةتثجحخدذرزسشصضطظعغفقكلمنهوىي"
FUNCTIONS = ["is_k_suffix", "k_gender_written", "t_perfect", "is_t_target", "dative_li_host", "fem_k", "fem_t",
             "third_f", "fem_inta"]
WORD_FUNCTIONS = ["is_k_suffix", "k_gender_written", "dative_li_host"]
PREFIXES = ["", "", "", "و", "ف", "ب", "ل", "ك", "ال", "بال", "وال", "لل", "فال", "ما", "م", "مب", "وب"]
CONSONANTS = list("bdfɡhjklmnrstwzʃʔʕħxɣ")
IPA_VOWELS = list("aeiouɑ")
IPA_HEADS = ["", "", "", "wi", "wu", "wo", "w", "fa", "fi", "ˈ", "ˌ", "ˌwi", "il", "bi"]
IPA_STRESS = ["ˈ", "ˌ"]
SYNCOPE_CHUNKS = ["ihimit", "akatit", "ufuʃit", "iriħit", "aːbirit"]
IPA_TAILS = ["t", "t", "t", "it", "iːt", "eːt", "aːt", "ːt", "tu", "taha", "tuhum", "tini", "tina", "tukum", "tak",
             "tik", "tili", "tilu", "tilha", "tilak", "tilik", "tilna", "tilhum", "tilkum", "ak", "ak", "ɑk", "ek",
             "aːk", "uːk", "iːk", "akʃ", "ɑkʃ", "aːkʃ", "k", "kʃ", "tʃ", "tiʃ", "inta", "inti", "ta", "ħak", "ʕak",
             "ħit", "ʕit", "tˈit", "ˈak", "ˈtu", "ˈtaha", "ˈtilha", "ˌtini", "ˈtak", "ˌt", ""]
FEMININE_OPENERS = ["يا مريم،", "إنتي", "انتي", "يا حبيبتي", "يا مدام", "يا ست الكل،", "شكلك تعبانة و", "عليكي"]
OTHER_OPENERS = ["", "", "إنت", "هي", "أنا", "البنت", "مامتي", "يا أحمد،", "هو", "احنا"]
CLOSERS = ["", "", "", "؟", "يا مريم", "يا حبيبتي", "خالص", "النهارده", "دلوقتي"]


def recorder(calls, name, original, lex):
    signature = inspect.signature(original)

    def recording(*args, **kwargs):
        bound = signature.bind(*args, **kwargs)
        bound.apply_defaults()
        values = dict(bound.arguments)
        if "lex" in values:
            if values.pop("lex") is not lex:
                raise SystemExit(f"{name} was called without the tree's lexicon")
        result = original(*args, **kwargs)
        calls.setdefault((name, json.dumps(list(values.values()), ensure_ascii=False)), result)
        return result

    return recording


def recorded_calls(texts, lex):
    calls = {}
    originals = {name: getattr(gender, name) for name in FUNCTIONS}
    for name, original in originals.items():
        setattr(gender, name, recorder(calls, name, original, lex))
    try:
        for text in texts:
            try:
                frontend.phonemize(text)
            except frontend.NothingToPronounce:
                pass
    finally:
        for name, original in originals.items():
            setattr(gender, name, original)
    return calls


def answer(name, args, lex):
    function = getattr(gender, name)
    if "lex" in inspect.signature(function).parameters:
        return function(*args, lex=lex)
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


def lexicon_words(lex, rng):
    spellings = sorted(set(lex.tags) | set(lex.ambiguous) | set(lex.readings))
    endings = {
        "ك": 1_500, "كش": 300, "كي": 300, "اك": 600, "وك": 600, "ت": 2_000, "لي": 1_200, "يلي": 100, "تك": 300,
        "ته": 300, "تها": 200, "تهم": 150, "تني": 200, "تنا": 150, "تكم": 100, "تلي": 200, "تله": 150, "تلها": 100,
        "تلك": 150, "تلنا": 100, "تلهم": 100, "تلكم": 50,
    }
    picks = set()
    for ending, count in endings.items():
        matching = [w for w in spellings if w.endswith(ending)]
        picks |= set(rng.sample(matching, min(count, len(matching))))
    adjectives = [w for w in sorted(lex.tags) if lex.tags[w] & lexicon.ADJF and w[-1:] in "ةه"]
    picks |= {w[:-1] + "اك" for w in rng.sample(adjectives, min(600, len(adjectives)))}
    picks |= {w[:-1] + "اكش" for w in rng.sample(adjectives, min(100, len(adjectives)))}
    plurals = [w for w in spellings if w.endswith("وا")]
    picks |= {w[:-1] + "ك" for w in rng.sample(plurals, min(600, len(plurals)))}
    picks |= {w + "وك" for w in rng.sample(sorted(lex.verbs), min(600, len(lex.verbs)))}
    states = sorted(gender._FEM_STATES)
    picks |= {w[:-1] + "اك" for w in states}
    hosts = [w for w in spellings if w.endswith("ل")]
    picks |= {w + "ي" for w in rng.sample(hosts, min(800, len(hosts)))}
    return picks


def table_words(lex, rng):
    k_stem, t_noun, t_verb = lexicon.live_word_sets(os.environ["ARZ_ESPEAK_ROOT"])
    out = set(gender._K_NOUNS) | set(gender._K_NOT_STEM) | set(gender._T_NOUN_BASE) | {"لك", "للك", "ك", "كش", "لكش"}
    for words, count in ((gender._K_STEM_BASE, 400), (gender._K_STEM_LEX, 300), (k_stem, 300), (t_noun, 500),
                         (t_verb, 243)):
        out |= set(rng.sample(sorted(words), min(count, len(words))))
    stems = gender._K_NOUNS | gender._K_STEM_LEX
    out |= {wa + pre + stem for stem in stems for wa in ("", "و", "ف") for pre in ("ب", "ل", "ك")}
    out |= {wa + word for word in ("مت", "بت") for wa in ("و", "ف")}
    out |= noun_verb_words(lex)
    out |= {"قولي", "شيلي", "وقولي", "فشيلي", "تقولي", "بتقولي", "متقولي", "هتشيلي", "قول", "شيل"}
    return out


def noun_verb_words(lex):
    nominal = lexicon.NOUN | lexicon.NPOSS
    return {w for w, tag in lex.tags.items() if tag & nominal and tag & gender._VERB_TAGS and not lex.is_ambiguous(w)
            and (w.endswith("ت") or gender._CLITIC_SPELL.search(w) or w[:1] in "وف")}


def shaped_words(rng):
    out = set()
    heads = ["", "بي", "بت", "بن", "هي", "هت", "حي", "حت", "مبي", "مت", "ي", "ت", "ن", "و", "ف", "وبت", "فهت", "ال",
             "بال", "لل"]
    tails = ["ك", "كش", "اك", "وك", "وكش", "ت", "تلي", "تها", "تك", "لي", "يلي", "ل", "و"]
    while len(out) < 4_000:
        stem = "".join(rng.choice(LETTERS) for _ in range(rng.randint(0, 4)))
        out.add(rng.choice(heads) + stem + rng.choice(tails))
    return out


def prefixed(words, rng):
    out = set(words)
    for word in sorted(words):
        out.add(rng.choice(PREFIXES) + word)
    return out


def random_ipa(rng):
    syllables = []
    for _ in range(rng.randint(0, 3)):
        vowel = rng.choice(IPA_VOWELS) + ("ː" if rng.random() < 0.25 else "")
        syllable = rng.choice(CONSONANTS) + vowel + (rng.choice(CONSONANTS) if rng.random() < 0.4 else "")
        syllables.append((rng.choice(IPA_STRESS) if rng.random() < 0.2 else "") + syllable)
        if rng.random() < 0.1:
            syllables.append(rng.choice(SYNCOPE_CHUNKS))
    middle = "".join(syllables)
    if rng.random() < 0.5:
        middle += rng.choice(CONSONANTS)
    return rng.choice(IPA_HEADS) + middle + rng.choice(IPA_TAILS)


def sentences(rng, words):
    out = []
    pool = sorted(words)
    for _ in range(6_000):
        opener = rng.choice(FEMININE_OPENERS if rng.random() < 0.6 else OTHER_OPENERS)
        middle = [rng.choice(pool) for _ in range(rng.randint(1, 3))]
        out.append(" ".join(part for part in [opener, *middle, rng.choice(CLOSERS)] if part))
    return out


def direct_calls(rng, words, ipas, lex):
    calls = {}
    noun_verb = noun_verb_words(lex)
    for word in sorted(words):
        for name in WORD_FUNCTIONS:
            calls[(name, json.dumps([word], ensure_ascii=False))] = None
        if word.endswith("ت") or gender._CLITIC_SPELL.search(word) or word in noun_verb:
            for ipa in [""] + rng.sample(ipas, 3):
                calls[("is_t_target", json.dumps([word, ipa], ensure_ascii=False))] = None
                for third in (False, True):
                    calls[("t_perfect", json.dumps([word, ipa, third], ensure_ascii=False))] = None
    for ipa in ipas:
        for lowered in (False, True):
            calls[("fem_k", json.dumps([ipa, lowered], ensure_ascii=False))] = None
        for name in ("fem_t", "third_f", "fem_inta"):
            calls[(name, json.dumps([ipa], ensure_ascii=False))] = None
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
    corpus = without(recorded_calls(corpus_texts(), lex), seen)
    rng = random.Random(SEED)
    words = prefixed(lexicon_words(lex, rng) | table_words(lex, rng), rng) | shaped_words(rng)
    sentence_calls = without(recorded_calls(sentences(rng, words), lex), seen)
    recorded_ipas = {json.loads(key)[0] for name, key in set(corpus) | set(sentence_calls)
                     if name in ("fem_k", "fem_t", "third_f", "fem_inta")}
    recorded_ipas |= {json.loads(key)[1] for name, key in set(corpus) | set(sentence_calls)
                      if name in ("t_perfect", "is_t_target")}
    ipas = sorted(recorded_ipas | {random_ipa(rng) for _ in range(12_000)})
    synthetic = without(direct_calls(rng, words, ipas, lex), seen)
    fixture = {
        "meta": {
            "seed": SEED,
            "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
            "source": "arz_frontend.gender's word-level helpers with the fork's tree lexicon (source 'tree') and its "
                      "live word sets, at the golden image's model revision",
            "corpus": "every call to " + ", ".join(FUNCTIONS) + " made while tiny_voca.text.phonemize reads each "
                      "golden record, its utterances and its infer.sentences pieces (lex dropped from the arguments)",
            "sentences": "the same calls recorded while phonemizing seeded sentences of lexicon-sampled ك / ت / لي "
                         "words after feminine and other openers",
            "synthetic": "direct calls: every word helper on lexicon, table and shaped spellings with prefixes; "
                         "t_perfect / is_t_target on the ت and clitic spellings with recorded and random IPA; the "
                         "IPA rewrites on every recorded IPA and random IPA endings",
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
