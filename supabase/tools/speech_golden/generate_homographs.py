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
from arz_frontend import gender, homographs, lexicon
from tiny_voca import infer
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "homographs.json.gz"
SEED = 20261218
LETTERS = "ءآأؤإئابةتثجحخدذرزسشصضطظعغفقكلمنهوىي"
FATHA = "َ"
IPA_PREFIXES = ["", "", "", "wa", "fa", "il", "bil", "lil", "wil"]
NAFS_FORMS = ["نفسي", "نفسك", "نفسه", "نفسها", "نفسنا", "نفسكم", "نفسكو", "نفسهم"]
NAFS_READINGS = ["nafsi", "nafsak", "nafsik", "nafsu", "nafsaha", "nafsina", "nafsukum", "nafsuhum", "nifsi",
                 "nafs", "nafsXa"]
RULES = [
    (["نفس"], ["nafs", "nafas"]),
    (["عمر"], ["ʕomr", "ʕomar"]),
    (["فرق", "الفرق", "للفرق", "بالفرق", "فالفرق"], ["farʔ", "firaʔ"]),
    (["دقيقة", "دقيقه", "الدقيقة", "الدقيقه", "بالدقيقة"], ["daʔiːʔa", "diʔiːʔa"]),
    (["دقيق", "الدقيق"], ["daʔiːʔ", "diʔiːʔ"]),
    (["جد"], ["ɡidd", "ɡadd"]),
    (["حس"], ["ħess", "ħass"]),
    (["قدر"], ["ʔidir", "ʔaddar"]),
    (["علم"], ["ʕelm", "ʕalam"]),
    (["عيش"], ["ʕeːʃ", "ʕiːʃ"]),
    (["مقدم"], ["muʔaddam", "muʔaddim"]),
    (["منظم"], ["munɑzzɑm", "munɑzzim"]),
    (["حسن"], ["ħasan", "ħosn"]),
    (["الحكم"], ["ħakam", "ħokm"]),
    (["حكم"], ["ħokm", "ħakam"]),
    (["شعر", "الشعر"], ["ʃaʕr", "ʃeʕr"]),
    (["صحي"], ["seħħi", "seħi"]),
    (["سبت"], ["sibt", "sabt"]),
    (["مني"], ["minni", "muna"]),
    (["بص"], ["boss", "bɑss"]),
    (["قلب"], ["ʔalb", "ʔalab"]),
]
PIVOTS = ["في", "اللي", "من", "فيه", "فيها"]
SECOND_WORDS = ["إيه", "ايه", "حاجة", "حاجه", "النوم", "بين", "بينهم", "بتلعب", "هتكسب", "تفوز", "الحلوة"]
GENDER_WORDS = ["MALE_NAMES", "MASC_ADJ", "_EVALUATIVE", "_NOT_IMPF", "SECOND_PRON", "SECOND_CONJ", "FEM_PRON",
                "FIRST_PERSON", "THIRD_F", "THIRD_M", "PLURAL_PRON"]


def plain_seq(seq):
    return [[word, raw, ipa, clause] for word, raw, ipa, clause in seq]


def plain_out(out):
    return [[index, ipa] for index, ipa in sorted(out.items())]


def as_seq(plain):
    return [tuple(unit) for unit in plain]


def corpus_cases(texts):
    cases = {}
    original = homographs.senses

    def recording(seq, lex=None):
        key = json.dumps(plain_seq(seq), ensure_ascii=False)
        out = original(seq, lex)
        cases.setdefault(key, plain_out(out))
        return out

    homographs.senses = recording
    try:
        for text in texts:
            try:
                frontend.phonemize(text)
            except frontend.NothingToPronounce:
                pass
    finally:
        homographs.senses = original
    return [[json.loads(key), out] for key, out in cases.items()]


def corpus_texts():
    texts = []
    for record in golden_records():
        texts += [utterance["text"] for utterance in record.get("utterances", [])]
        texts += infer.sentences(infer.finished(record["text"].translate(WESTERN_DIGITS)))
    return texts


def targets_and_readings():
    out = []
    groups = [(NAFS_FORMS, NAFS_READINGS)] + RULES
    groups += [([spelling], [noun, verb]) for spelling, (noun, verb, _, _) in homographs.NOUN_VERB.items()]
    for forms, readings in groups:
        for form in forms:
            out += [(form, tuple(readings), False), ("و" + form, tuple(readings), True),
                    ("ف" + form, tuple(readings), True)]
    return sorted(set(out))


def vocabulary(lex, rng):
    source = Path(homographs.__file__).read_text(encoding="utf-8")
    words = set(re.findall("[ء-يـ]+", source))
    for value in vars(homographs).values():
        if isinstance(value, frozenset):
            words |= value
    for name in GENDER_WORDS:
        words |= set(rng.sample(sorted(getattr(gender, name)), min(30, len(getattr(gender, name)))))
    words |= {w for w in lex.tags if len(w) == 3 and w.endswith("يت")} | {"زيت", "شيت", "كيت"}
    return sorted(words)


def lexicon_samples(lex, rng):
    tags = sorted(lex.tags)
    picks = set(rng.sample(sorted(lex.ambiguous), 300)) | set(rng.sample(sorted(lex.adjectives), 200))
    for bits in (lexicon.P1S, lexicon.P3MS, lexicon.P23, lexicon.PPL, lexicon.P2FS, lexicon.P3FS,
                 lexicon.ADJF | lexicon.ADJM | lexicon.ADJP, lexicon.NOUN | lexicon.NPOSS):
        matching = [w for w in tags if lex.tags[w] & bits]
        picks |= set(rng.sample(matching, min(250, len(matching))))
    return sorted(picks)


def shaped_words(rng):
    out = set()
    heads = ["بي", "بت", "بن", "هي", "هت", "هن", "حي", "حت", "مبي", "مابت", "مت", "ي", "ت", "ن", "أ", "ا",
             "وبي", "فهت", "وي", "فت"]
    tails = ["", "", "وا", "و", "ي", "ش", "ة", "يت", "ات"]
    while len(out) < 1_500:
        stem = "".join(rng.choice(LETTERS) for _ in range(rng.randint(1, 4)))
        out.add(rng.choice(heads) + stem + rng.choice(tails))
    return sorted(out)


def neighbour(rng, pool, clause):
    if rng.random() < 0.06:
        return ["3", "3", None, clause]
    word = rng.choice(pool)
    ipa = "x" if rng.random() < 0.9 else ""
    return [word, word, ipa, clause if rng.random() < 0.9 else clause + 1]


def target_unit(rng, word, readings, clause=0):
    reading = rng.choice(readings) if rng.random() < 0.95 else "ʔabc"
    raw = word if rng.random() < 0.95 else word[:1] + FATHA + word[1:]
    return [word, raw, rng.choice(IPA_PREFIXES) + reading, clause]


def cue(word):
    return [word, word, "x", 0]


def default_units(word, readings):
    chosen = readings if word in homographs.NOUN_VERB else readings[:1]
    return [[word, word, reading, 0] for reading in chosen]


def direct_cases(rng, targets, vocab, pool):
    cases = []
    for word, readings, prefixed in targets:
        for other in ([] if prefixed else vocab):
            for unit in default_units(word, readings):
                cases.append([cue(other), unit])
                cases.append([unit, cue(other)])
                if word in NAFS_FORMS:
                    cases += [[cue(other), unit, cue("أسافر")], [cue(other), unit, cue("في")]]
        for _ in range(150):
            left = [neighbour(rng, pool, 0) for _ in range(rng.randint(0, 2))]
            right = [neighbour(rng, pool, 0) for _ in range(rng.randint(0, 2))]
            cases.append(left + [target_unit(rng, word, readings)] + right)
        for pivot in PIVOTS:
            for other in rng.sample(vocab, 120):
                cases.append([target_unit(rng, word, readings), cue(pivot), cue(other)])
                cases.append([cue(rng.choice(vocab)), target_unit(rng, word, readings), cue(pivot), cue(other)])
            for other in SECOND_WORDS:
                cases.append([cue(rng.choice(vocab)), target_unit(rng, word, readings), cue(pivot), cue(other)])
    return cases


def sentences(rng, targets, vocab):
    out = []
    for word, _, prefixed in targets:
        for _ in range(10 if prefixed else 40):
            left = [rng.choice(vocab) for _ in range(rng.randint(0, 3))]
            right = [rng.choice(vocab) for _ in range(rng.randint(0, 3))]
            words = left + [word] + right
            if rng.random() < 0.15:
                words.insert(rng.randint(0, len(words)), rng.choice(["3", "15", "،", "؟"]))
            out.append(" ".join(words))
    return out


def main():
    root = os.environ["ARZ_ESPEAK_ROOT"]
    lex = lexicon.for_root(root)
    if lex.source != "tree":
        raise SystemExit(f"the lexicon came from {lex.source!r}, not the tree")
    corpus = corpus_cases(corpus_texts())
    for seq, out in corpus:
        if plain_out(homographs.senses(as_seq(seq), lex)) != out:
            raise SystemExit("the pipeline's lexicon answers differently from the tree's")
    rng = random.Random(SEED)
    targets = targets_and_readings()
    vocab = vocabulary(lex, rng)
    pool = sorted(set(vocab) | set(lexicon_samples(lex, rng)) | set(shaped_words(rng)))
    seen = {json.dumps(seq, ensure_ascii=False) for seq, _ in corpus}
    sentence_cases = []
    for seq, out in corpus_cases(sentences(rng, targets, vocab)):
        key = json.dumps(seq, ensure_ascii=False)
        if key not in seen:
            seen.add(key)
            sentence_cases.append([seq, out])
    synthetic = []
    for seq in direct_cases(rng, targets, vocab, pool):
        key = json.dumps(seq, ensure_ascii=False)
        if key not in seen:
            seen.add(key)
            synthetic.append([seq, plain_out(homographs.senses(as_seq(seq), lex))])
    persons = sorted(set(pool) | set().union(*(getattr(gender, name) for name in GENDER_WORDS)))
    fixture = {
        "meta": {
            "seed": SEED,
            "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
            "source": "arz_frontend.homographs.senses with the fork's tree lexicon (source 'tree') at the golden "
                      "image's model revision",
            "corpus": "every senses(seq, lex) call made while tiny_voca.text.phonemize reads each golden record, its "
                      "utterances and its infer.sentences pieces, with the pipeline's own answer",
            "sentences": "senses calls recorded while phonemizing seeded sentences of cue words around every rule's "
                         "spelling",
            "synthetic": "seeded sequences around every rule's spelling (plain, و, ف): every cue word before and "
                         "after it, random windows of cue, lexicon and imperfect-shaped words with number slots, "
                         "clause breaks, harakat and other readings, and cue words after في / اللي / من / فيه",
            "counts": {},
        },
        "corpus": corpus,
        "sentences": sentence_cases,
        "synthetic": synthetic,
        "verb_person": [[word, gender.verb_person(word, lex)] for word in persons],
        "pron_person": [[word, gender.pron_person(word)] for word in persons],
    }
    fixture["meta"]["counts"] = {name: len(fixture[name]) for name in
                                 ("corpus", "sentences", "synthetic", "verb_person", "pron_person")}
    fixture["meta"]["counts"]["rewritten"] = sum(1 for name in ("corpus", "sentences", "synthetic")
                                                 for _, out in fixture[name] if out)
    payload = json.dumps(fixture, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with OUTPUT.open("wb") as out:
        with gzip.GzipFile(fileobj=out, mode="wb", mtime=0, filename="") as packed:
            packed.write(payload)
    print(json.dumps(fixture["meta"]["counts"]), OUTPUT.stat().st_size)


main()
