import gzip
import hashlib
import json
import os
import random
import re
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
OUTPUT = FIXTURES / "word_senses.json.gz"
SEED = 20261221
LETTERS = "ءآأؤإئابةتثجحخدذرزسشصضطظعغفقكلمنهوىي"
SENSE_SETS = ["_WATER_BEFORE", "_WATER_AFTER", "_COUNTED", "_HEAT_CTX", "_HEAT_AFTER", "_PIGEON_CTX", "_EAT_AFTER",
              "_NOON_BEFORE", "_NOON_AFTER", "_NUMBER_WORDS", "_REL", "MASC_SUBJ", "SECOND_PRON", "THIRD_M"]
SAMPLED_SETS = ["MALE_NAMES", "NAME_WORDS", "FEM_PRON", "SECOND_CONJ", "FIRST_PERSON", "THIRD_F", "PLURAL_PRON",
                "FEM_VOCATIVE", "MASC_ADJ"]
PREFIXES = ["", "و", "ف", "ب", "ل"]
ARTICLES = ["", "ال", "لل"]
IPA_HEADS = ["", "", "", "wi", "fa", "bi", "li", "il", "wil", "bil", "lil", "fil"]
HAMMAM_CLITICS = ["", "ي", "ك", "ه", "ها", "هم", "نا", "كم", "كو", "ات"]
PARTICIPLE_SKIP = sorted(gender._REL | {"مش", "كنت", "لسه"})
EAT_PREV = ["", "يلا", "طب", "و", "بس", "ياللا", "خلاص"]


def plain_seq(seq):
    return [[word, raw, ipa, clause] for word, raw, ipa, clause in seq]


def plain_out(out):
    return [[index, ipa] for index, ipa in sorted(out.items())]


def as_seq(plain):
    return [tuple(unit) for unit in plain]


def record_calls(texts, lex):
    cases = {}
    original = gender.word_senses

    def recording(seq, lex_arg=None):
        if lex_arg is not lex:
            raise SystemExit("word_senses was called without the tree's lexicon")
        out = original(seq, lex_arg)
        cases.setdefault(json.dumps(plain_seq(seq), ensure_ascii=False), plain_out(out))
        return out

    gender.word_senses = recording
    try:
        for text in texts:
            try:
                frontend.phonemize(text)
            except frontend.NothingToPronounce:
                pass
    finally:
        gender.word_senses = original
    return [[json.loads(key), out] for key, out in cases.items()]


def corpus_texts():
    texts = []
    for record in golden_records():
        texts += [utterance["text"] for utterance in record.get("utterances", [])]
        texts += infer.sentences(infer.finished(record["text"].translate(WESTERN_DIGITS)))
    return texts


def prefixed(stems, prefixes=PREFIXES, articles=ARTICLES):
    return sorted({p + a + s for s in stems for p in prefixes for a in articles})


def readings(rng, cores, extra=()):
    out = set(extra)
    for core in cores:
        out.add(core)
        out.add(rng.choice(IPA_HEADS) + core)
    return sorted(out)


def targets(rng, lex):
    groups = []
    miyya = prefixed(["مية", "ميه"]) + ["وللمية", "فبالمية"]
    groups.append(("miyya", miyya, ["mijja", "majja", "mejja", "mijjit", "miːja", "lmijja",
                                "mijjamijja", "majjamejja"]))
    hammam = prefixed(["حمام" + c for c in HAMMAM_CLITICS])
    groups.append(("hammam", hammam, ["ħamaːm", "ħammaːm", "ħɑmɑːm", "ħamaːmi", "ħamaːmak", "ħumaːm",
                                      "ħamaːmha", "ħammħamaːm"]))
    groups.append(("harr", prefixed(["حر"]) + ["بحر", "حرة", "حرب"], ["ħurr", "ħorr", "ħarr", "ħurrorr", "ħurrħorr",
                                                                    "baħr"]))
    groups.append(("kull", ["كل", "وكل", "فكل", "بكل", "كله"], ["kull", "kul", "kullu", "kullɑ"]))
    groups.append(("bard", ["برد", "البرد", "وبرد", "بردت"], ["bard", "birid", "bardak", "bɑrd"]))
    groups.append(("dohr", prefixed(["ضهر", "ظهر"]) + ["ضهري", "ضهره"], ["dɑhr", "dahr", "dohr", "dɑhri", "dɑhrdahr",
                                                                      "dˤɑhr"]))
    groups.append(("hagga", ["حاجة", "حاجه", "الحاجة", "حاجات"], ["ħaːɡa", "ħaːɡit", "ħaɡɡa", "ħaːɡaːt"]))
    groups.append(("bey", ["بيه", "وبيه", "فبيه", "بيها"], ["biːh", "beːh", "biːha", "bih", "wibiːh", "biːhbiːh"]))
    groups.append(("moallim", ["معلم", "المعلم", "ومعلم", "معلمة"], ["moʕallim", "muʕallim", "meʕallim",
                                                                 "moʕallima", "mʕallim",
                                                                 "moʕallimmoʕallim"]))
    shape = re.compile("^[ء-ي]ا[ء-ي]{2}ه$")
    participles = sorted(w for w in lex.tags if shape.match(w))
    picks = set(rng.sample(participles, min(300, len(participles))))
    picks |= {"كاتبه", "عارفه", "شايفه", "واخده", "فاهمه", "ساكته"}
    while len(picks) < 420:
        picks.add(rng.choice(LETTERS) + "ا" + rng.choice(LETTERS) + rng.choice(LETTERS) + "ه")
    picks |= {"ءاءءه", "كاتبة", "كتابه", "وكاتبه", "اكاتبه"}
    long_shape = re.compile("^[\u0621-\u064A]ا[\u0621-\u064A]{3}ه$")
    picks |= set(rng.sample(sorted(w for w in lex.tags if long_shape.match(w)), 30)) | {"شاربته", "كاتبته"}
    groups.append(("participle", sorted(picks), ["katba", "katbɑ", "katbu", "kaːtib", "ʕarfa", "ʃajfɑ", "a",
                                                 "katbah"]))
    return groups


def vocabulary(rng):
    source = Path(gender.__file__).read_text(encoding="utf-8")
    start = source.index("# ── word senses")
    words = set(re.findall("[ء-ي]+", source[start:]))
    for name in SENSE_SETS:
        words |= getattr(gender, name)
    for name in SAMPLED_SETS:
        value = sorted(getattr(gender, name))
        words |= set(rng.sample(value, min(30, len(value))))
    words |= {"و" + w for w in gender._NUMBER_WORDS} | {"و" + w for w in rng.sample(sorted(words), 30)}
    words |= {"يصلي", "صلى", "مصليش", "الصلاة", "الساعة", "الساعه", "الساعات", "الساع", "الأكل", "البيت",
              "الولد", "الدنيا", "البنت", "الجو", "وهو", "فهو", "وأحمد", "فمحمد", "والولد", "ولد"}
    return sorted(words)


def lexicon_pool(lex, rng):
    tags = sorted(lex.tags)
    return sorted(set(rng.sample(tags, 2_000)) | {w for w in rng.sample(tags, 40_000) if w.startswith("ال")})


def number_unit(clause):
    return ["3", "3", None, clause]


def cue(word, clause=0, ipa="x"):
    return [word, word, ipa, clause]


def target_unit(rng, word, group_readings, clause=0):
    roll = rng.random()
    ipa = rng.choice(group_readings) if roll < 0.9 else ("" if roll < 0.93 else (None if roll < 0.96 else "x"))
    return [word, word, ipa, clause]


def neighbour(rng, pool, clause):
    roll = rng.random()
    if roll < 0.08:
        return number_unit(clause if rng.random() < 0.8 else clause + 1)
    word = rng.choice(pool)
    return cue(word, clause if rng.random() < 0.85 else clause + 1, "x" if rng.random() < 0.92 else "")


def pair_cases(groups, vocab):
    cases = []
    for _, words, group_readings in groups:
        firsts = [w for w in words if w in {"مية", "ميه", "الميه", "المية", "بالمية", "حمام", "حمامي", "الحمام",
                                             "حر", "الحر", "كل", "برد", "الضهر", "ضهر", "حاجة", "حاجه",
                                             "بيه", "وبيه", "معلم", "كاتبه", "عارفه", "شايفه"}]
        for word in firsts:
            for reading in group_readings[:3]:
                for other in vocab:
                    cases.append([cue(other), [word, word, reading, 0]])
                    cases.append([[word, word, reading, 0], cue(other)])
                    if word in ("كل", "برد"):
                        cases.append([cue(other), [word, word, reading, 0], cue(rng_pick(other, vocab))])
        for word in words:
            for reading in group_readings:
                cases.append([[word, word, reading, 0]])
                cases.append([number_unit(0), [word, word, reading, 0]])
                cases.append([number_unit(1), [word, word, reading, 0]])
    return cases


def rng_pick(word, vocab):
    return vocab[(hash(word) * 7919) % len(vocab)]


def structured_cases(rng, groups, vocab):
    cases = []
    by_name = {name: (words, group_readings) for name, words, group_readings in groups}
    miyya, miyya_readings = by_name["miyya"]
    for word in miyya:
        for reading in miyya_readings[:3]:
            for first in ([number_unit(0)], [number_unit(1)], [cue("كوباية")], [cue("ده", 0, "")], []):
                for clause in (0, 1):
                    cases.append(first + [cue("في", clause), [word, word, reading, clause]])
            for other in rng.sample(vocab, 25):
                cases.append([cue(other), [word, word, reading, 0], cue("و" + rng.choice(sorted(
                    gender._NUMBER_WORDS)))])
    for word in by_name["bard"][0]:
        for reading in by_name["bard"][1]:
            for article in ("البيت", "الولد", "الجو", "ال", "الأكل", "البرد"):
                for lead in ([], [cue("ده", 0)], [cue("ده", 1)], [number_unit(1)], [number_unit(0)]):
                    for clause in (0, 1):
                        cases.append(lead + [cue(article, clause), [word, word, reading, 1]])
    for word in by_name["dohr"][0]:
        for reading in by_name["dohr"][1][:3]:
            for prev in ("الساعة", "الساعه", "الساع", "يصلي", "صلى", "مصليش", "صلاة", "بعد", "ده", ""):
                cases.append([cue(prev), [word, word, reading, 0]] if prev else [[word, word, reading, 0]])
            cases.append([cue("بعد", 1), [word, word, reading, 0]])
            cases.append([[word, word, reading, 0], cue("والعصر", 1)])
    subjects = sorted(gender.SECOND_PRON | gender.THIRD_M | gender.MASC_SUBJ) + sorted(
        rng.sample(sorted(gender.MALE_NAMES), 40)) + sorted(gender.NAME_WORDS & gender.MALE_NAMES)
    subjects += ["و" + w for w in rng.sample(subjects, 60)] + ["ف" + w for w in rng.sample(subjects, 40)]
    subjects += ["هي", "أنا", "إنتي", "البنت", "مريم", "وهي", "فأنا", "وو", "فهو", "ولد", "وولد", "فاحمد"]
    for name in ("hagga", "bey", "moallim"):
        for word in by_name[name][0]:
            for reading in by_name[name][1]:
                for prev in ("يا", "باشا", "أحمد", "البيت", "ده"):
                    cases.append([cue(prev), [word, word, reading, 0]])
    for prev in EAT_PREV:
        for nxt in sorted(gender._EAT_AFTER) + ["كويس", "ده", ""]:
            for reading in by_name["kull"][1]:
                seq = ([cue(prev)] if prev else []) + [["كل", "كل", reading, 0]]
                cases.append(seq + ([cue(nxt)] if nxt else []))
    numbers = [lead + n for lead in ("", "و", "ف", "ب", "ل", "ا") for n in sorted(gender._NUMBER_WORDS)]
    for word in ("مية", "ميه", "المية", "بالميه", "وميه"):
        for reading in miyya_readings:
            for nxt in numbers:
                cases.append([[word, word, reading, 0], cue(nxt)])
    words, group_readings = by_name["participle"]
    for word in [w for w in words if len(w) == 6]:
        for subject in rng.sample(subjects, 8):
            cases.append([cue(subject), [word, word, rng.choice(group_readings), 0]])
    for subject in subjects:
        for word in rng.sample(words, 6):
            reading = rng.choice(group_readings)
            skips = [cue(rng.choice(PARTICIPLE_SKIP)) for _ in range(rng.randint(0, 3))]
            cases.append([cue(subject)] + skips + [[word, word, reading, 0]])
            broken = [cue(subject, 0)] + [cue(rng.choice(PARTICIPLE_SKIP), 1)] + [[word, word, reading, 1]]
            cases.append(broken)
            cases.append([cue(subject, 0), [word, word, reading, 1]])
    return cases


def window_cases(rng, groups, pool):
    cases = []
    for _, words, group_readings in groups:
        for word in words:
            for _ in range(60):
                left = [neighbour(rng, pool, 0) for _ in range(rng.randint(0, 3))]
                right = [neighbour(rng, pool, 0) for _ in range(rng.randint(0, 2))]
                cases.append(left + [target_unit(rng, word, group_readings)] + right)
    return cases


def sentence_texts(rng, groups, vocab):
    out = []
    for _, words, _ in groups:
        for word in words:
            for _ in range(8):
                left = [rng.choice(vocab) for _ in range(rng.randint(0, 3))]
                right = [rng.choice(vocab) for _ in range(rng.randint(0, 2))]
                parts = left + [word] + right
                if rng.random() < 0.2:
                    parts.insert(rng.randint(0, len(parts)), rng.choice(["3", "100", "،", "؟", "يا"]))
                out.append(" ".join(parts))
    return out


def main():
    root = os.environ["ARZ_ESPEAK_ROOT"]
    lex = lexicon.for_root(root)
    if lex.source != "tree":
        raise SystemExit(f"the lexicon came from {lex.source!r}, not the tree")
    corpus = record_calls(corpus_texts(), lex)
    for seq, out in corpus:
        if plain_out(gender.word_senses(as_seq(seq), lex)) != out:
            raise SystemExit("the pipeline's answer differs from a fresh call")
    rng = random.Random(SEED)
    groups = targets(rng, lex)
    vocab = vocabulary(rng)
    pool = sorted(set(vocab) | set(lexicon_pool(lex, rng)))
    seen = {json.dumps(seq, ensure_ascii=False) for seq, _ in corpus}

    def fresh(cases):
        kept = []
        for seq, out in cases:
            key = json.dumps(seq, ensure_ascii=False)
            if key not in seen:
                seen.add(key)
                kept.append([seq, out])
        return kept

    sentence_cases = fresh(record_calls(sentence_texts(rng, groups, vocab), lex))
    direct = pair_cases(groups, vocab) + structured_cases(rng, groups, vocab) + window_cases(rng, groups, pool)
    synthetic = fresh([seq, plain_out(gender.word_senses(as_seq(seq), lex))] for seq in direct)
    subjects = sorted(set(pool) | {p + w for w in vocab for p in ("", "و", "ف")} | gender.MALE_NAMES
                      | gender.NAME_WORDS | gender.MASC_SUBJ | gender.THIRD_M | {"وو", "فف", "وهو", "فهو"}
                      | {p + w for w in gender.MALE_NAMES | gender.NAME_WORDS | gender.MASC_SUBJ | gender.THIRD_M
                         for p in ("و", "ف")})
    fixture = {
        "meta": {
            "seed": SEED,
            "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
            "source": "arz_frontend.gender.word_senses with the fork's tree lexicon (source 'tree') at the golden "
                      "image's model revision",
            "corpus": "every word_senses(seq, lex) call made while tiny_voca.text.phonemize reads each golden "
                      "record, its utterances and its infer.sentences pieces, with the pipeline's own answer",
            "sentences": "word_senses calls recorded while phonemizing seeded sentences of cue words around every "
                         "rule's spellings",
            "synthetic": "seeded sequences around every rule's spellings: every cue word before and after them, "
                         "number slots, في / ال words two units back in either clause, participle + ه after "
                         "subjects with skipped words and clause breaks, and random windows",
            "counts": {},
        },
        "corpus": corpus,
        "sentences": sentence_cases,
        "synthetic": synthetic,
        "masc_subject": [[word, gender._is_masc_subject(word)] for word in subjects],
    }
    fixture["meta"]["counts"] = {name: len(fixture[name]) for name in
                                 ("corpus", "sentences", "synthetic", "masc_subject")}
    fixture["meta"]["counts"]["rewritten"] = sum(1 for name in ("corpus", "sentences", "synthetic")
                                                 for _, out in fixture[name] if out)
    payload = json.dumps(fixture, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with OUTPUT.open("wb") as out:
        with gzip.GzipFile(fileobj=out, mode="wb", mtime=0, filename="") as packed:
            packed.write(payload)
    print(json.dumps(fixture["meta"]["counts"]), OUTPUT.stat().st_size)


main()
