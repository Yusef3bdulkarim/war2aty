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

import generate_plan_person as person
from arz_frontend import gender, lexicon

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "plan.json.gz"
SEED = 20261223
T09E_SETS = ["_POLITE", "_INTRANS_LEMMAS", "_IMPERSONAL", "_IMP_OPENERS", "_ONE_S_BEFORE", "_NO_OBJECT_AFTER",
             "_DEF_TIME", "_HUMAN_PL", "_CLAUSE_OPEN", "_REL"]
PRONOUN_SETS = ["THIRD_M", "THIRD_F", "PLURAL_PRON", "FIRST_PERSON", "SECOND_PRON", "FEM_PRON", "SECOND_CONJ"]
NAMED_TARGETS = ["خلص", "نشف", "نشفت", "خلصت", "مسخن", "مترجم", "فكر", "شد", "اكتب", "سهل", "صور", "علم", "درس",
                 "اشرب", "اقفل", "حطه", "مر", "فات", "تم", "حصل", "رجع", "وقع", "نزل", "طلع", "جه", "عدى", "سخن",
                 "غلط", "غليت", "باظ", "باظت", "نضف", "نضفت", "اتأجل", "مأجل", "متأجل", "مطبوخ", "مكتوب"]
THINGS = ["الأكل", "الهدوم", "الفيلم", "الإجابة", "الحل", "الشغل", "الفلوس", "الميه", "الصلاه", "الاه", "الورق",
          "الأوضة", "العربية", "الموضوع", "الامتحان", "الشاي", "الفوطة", "الحكاية", "القهوة", "الكلام"]
HUMANS = ["البنت", "الولد", "الراجل", "الست", "الدكتور", "الدكتورة", "المدرس", "الأم", "الأب", "البنات", "الستات",
          "الطالبة", "الواد", "الشاب", "العيال", "الأطفال"]
SHORT_DEFINITE = ["ال", "الا", "الب", "الف", "الم", "الي"]
SUBJECT_SHAPES = ["رسالة", "مشكلة", "حاجة", "شركة", "الصلاه", "البه", "المه", "الده", "واحدة", "ساعة", "الحلوه",
                  "الشركه", "الحكومه", "الكوره", "الماده", "الشنطه"]
OBJECTS = ["الباب", "الأكل", "الشباك", "الورق", "الموضوع", "الدرس", "الهدوم", "البيت", "العربية", "الواجب", "حاجة",
           "كتاب", "الجواب", "ده", "دي"]
ADDRESS_WORDS = ["يا", "إنت", "انت", "إنتي", "انتي", "عشانك", "شكلك", "بتاعك", "عندك", "سمحت", "فضلك", "سمحتي",
                 "ملك", "سمك", "بنك", "شبابيك", "عليكي", "ليكي", "كتابك", "معاك", "حضرتك"]
GAPS = ["بسرعة", "خالص", "كمان", "برضه", "أوي", "امبارح", "النهارده", "دلوقتي", "تاني", "شوية", "لسه", "خلاص"]


def plain_out(targets):
    return [[index, target.person, target.inti, target.form, target.form1] for index, target in enumerate(targets)
            if target.person or target.inti or target.form or target.form1]


def answers(seq, lex):
    units = [tuple(unit) for unit in seq]
    return [plain_out(gender.plan(units, addressee, lex)) for addressee in ("f", "m")]


def sets(*names):
    return person.sets(*names)


def t09e_source_words():
    source = Path(gender.__file__).read_text(encoding="utf-8")
    start = source.index("_NAME_FUNCTION = ")
    end = source.index("def apply(")
    return set(re.findall("[ء-ي]+", source[start:end]))


def features(lex, word):
    return [f for _, fl in lex.form_rows(word) for f in fl]


def pools(lex, rng):
    candidates = sorted(set(lex.ambiguous) | set(lex.shadda_only))
    groups = {"imp": [], "perf3ms": [], "noun_read": [], "both": [], "part": [], "other": [], "none": []}
    for word in candidates:
        kind = lex.default_kind(word)
        feats = features(lex, word)
        if kind is None:
            groups["none"].append(word)
        elif kind == ("voice", ""):
            groups["noun_read"].append(word)
        elif kind[0] == "imp":
            groups["imp"].append(word)
        elif kind == ("perf", "3ms"):
            groups["perf3ms"].append(word)
        else:
            groups["other"].append(word)
        if any(f.lemma.endswith("#I") for f in feats) and any(f.lemma.endswith("#II") for f in feats):
            groups["both"].append(word)
        if len([f for f in feats if f.tense in ("ap", "pp")]) >= 2:
            groups["part"].append(word)
    sizes = {"imp": 260, "perf3ms": 260, "noun_read": 300, "both": 400, "part": 260, "other": 200, "none": 60}
    out = {name: sorted(rng.sample(words, min(sizes[name], len(words)))) for name, words in groups.items()}
    noun_read = groups["noun_read"]
    by_shape = {}
    for word in noun_read:
        key = (word[:1] in "تينأابه", word.endswith(("ت", "و", "وا")))
        by_shape.setdefault(key, []).append(word)
    for words in by_shape.values():
        out["noun_read"] += rng.sample(words, min(40, len(words)))
    bare_alif = [w for w in groups["imp"] if w[:1] in "اأ"]
    out["imp"] += rng.sample(bare_alif, min(120, len(bare_alif)))
    both_t = [w for w in groups["both"] if w.endswith("ت")]
    out["both_t"] = sorted(rng.sample(both_t, min(300, len(both_t))))
    out["shadda"] = sorted(lex.shadda_only)
    out["vo_adj"] = sorted(w for w in candidates if lex.voice_is_other(w) and w in lex.adjectives)
    out["listed"] = sorted(set(sets("_IMP_OPENERS", "_IMPERSONAL", "_INTRANS_LEMMAS", "_POLITE")) | set(NAMED_TARGETS))
    for name in out:
        out[name] = sorted(set(out[name]))
    return out


def target_pool(p):
    return sorted(set(p["imp"] + p["perf3ms"] + p["noun_read"] + p["both"] + p["part"] + p["other"] + p["none"]
                      + p["both_t"] + p["shadda"] + p["vo_adj"] + p["listed"]))


class Seqs:
    def __init__(self, b):
        self.b = b

    def unit(self, word, clause=0, none=False):
        unit = self.b.unit(word, clause)
        if none:
            unit[2] = None
        return unit

    def tail(self, word, clause):
        return [self.unit(word, clause)] if word else []


def homograph_cases(b, p, vocab):
    rng = b.rng
    s = Seqs(b)
    cases = []
    targets = sorted(set(p["imp"] + p["perf3ms"] + p["noun_read"] + p["shadda"] + p["listed"] + p["other"]
                         + p["none"] + p["part"][:60]))
    prevs = [""] * 6 + sets("_IMP_OPENERS", "_ONE_S_BEFORE", *PRONOUN_SETS) + THINGS[:6] + HUMANS[:4]
    prevs += rng.sample(vocab, 40) + ["3"]
    nexts = [""] * 6 + sets("_REL", *PRONOUN_SETS) + OBJECTS + THINGS + sets("_NO_OBJECT_AFTER")
    nexts += rng.sample(vocab, 40) + ["الوقت", "الدفع", "خير", "3"]
    addressing = [None, None, None] + ADDRESS_WORDS
    for target in targets:
        for _ in range(10):
            prev, nxt, extra = rng.choice(prevs), rng.choice(nexts), rng.choice(addressing)
            clause = 1 if prev and rng.random() < 0.12 else 0
            after = clause + 1 if nxt and rng.random() < 0.12 else clause
            seq = s.tail(prev, 0) + [s.unit(target, clause, rng.random() < 0.04)] + s.tail(nxt, after)
            if extra:
                unit = s.unit(extra, rng.choice([0, after, after + 1]))
                seq = [unit] + seq if rng.random() < 0.5 else seq + [unit]
            cases.append(seq)
    for target in rng.sample(targets, min(500, len(targets))):
        for prev in ("", "و", "طب", "يلا", "هو", "هي", "أنا", "لازم", "عايز"):
            for extra in ("يا", "عشانك", "سمحت", None):
                tail = [s.unit(extra, 0)] if extra else []
                cases.append(s.tail(prev, 0) + [s.unit(target), s.unit(rng.choice(OBJECTS))] + tail)
    return cases


def form_cases(b, p, vocab):
    rng = b.rng
    s = Seqs(b)
    cases = []
    targets = sorted(set(p["both"] + p["part"] + p["vo_adj"] + p["noun_read"][:80] + p["listed"]))
    subjects = THINGS + HUMANS + SHORT_DEFINITE + SUBJECT_SHAPES + sets("_DEF_TIME", "_HUMAN_PL", "THIRD_M",
                                                                        "THIRD_F", "PLURAL_PRON")
    subjects += [w for w in b.vocab if w.startswith("ال")][:120] + rng.sample(vocab, 30) + [""] * 6
    nexts = [""] * 8 + sets("_NO_OBJECT_AFTER") + OBJECTS + rng.sample(vocab, 30) + sets(*PRONOUN_SETS)
    for target in targets:
        for _ in range(8):
            subject, nxt = rng.choice(subjects), rng.choice(nexts)
            lead = rng.choice([[], [], [s.unit("و")], [s.unit("يا")], [s.unit("إنت")], [s.unit(rng.choice(vocab))]])
            clause = 1 if subject and rng.random() < 0.1 else 0
            after = clause + 1 if nxt and rng.random() < 0.1 else clause
            cases.append(lead + s.tail(subject, 0) + [s.unit(target, clause, rng.random() < 0.03)]
                         + s.tail(nxt, after))
    for target in rng.sample(p["vo_adj"] + p["noun_read"], min(400, len(p["vo_adj"] + p["noun_read"]))):
        for subject in SUBJECT_SHAPES + ["الإجابة", "الحل", "هي"]:
            cases.append([s.unit(subject), s.unit(target)])
    return cases


def third_fem_cases(b, p, vocab):
    rng = b.rng
    s = Seqs(b)
    cases = []
    targets = p["both_t"] + [w for w in NAMED_TARGETS if w.endswith("ت")]
    subjects = ["هي", "وهي", "البنت", "الهدوم", "الأوضة", "العربية", "الفوطة", "مامتي", "فاطمة", "الحكومة", "الشركة",
                "القهوة", "الدكتورة", "الستات", "الميه", "الشنطه", "هو", "الأكل", ""]
    middles = GAPS + sets("_CLAUSE_OPEN")[:10] + rng.sample(b.targets, 10) + ["ده", "دي", "كلها", "3"]
    for target in targets:
        for _ in range(12):
            subject = rng.choice(subjects)
            gap = [s.unit(rng.choice(GAPS if rng.random() < 0.7 else middles)) for _ in range(rng.randint(0, 7))]
            nxt = rng.choice(["", "", "", "بسرعة", "الباب", "الأكل", "خالص", "تاني", "هي"])
            clause = 1 if rng.random() < 0.08 else 0
            cases.append(s.tail(subject, 0) + gap + [s.unit(target, clause)] + s.tail(nxt, clause))
    return cases


def bare_cases(b, lex):
    s = Seqs(b)
    cases = []
    for word in sorted(lex.ambiguous):
        if not lex.voice_is_other(word) or word in lex.adjectives:
            continue
        fs = features(lex, word)
        both = any(f.lemma.endswith("#I") for f in fs) and any(f.lemma.endswith("#II") for f in fs)
        if not both and len([f for f in fs if f.tense in ("ap", "pp")]) < 2:
            continue
        for subject in ("الشركة", "الإجابة", "الشنطه", "الحكومه", "الصلاه", "الأكل"):
            for nxt in ("", "خالص", "الباب"):
                cases.append([s.unit(subject), s.unit(word)] + s.tail(nxt, 0))
    return cases


def windows(b, words, count):
    rng = b.rng
    s = Seqs(b)
    cases = []
    for _ in range(count):
        seq = []
        clause = 0
        for _ in range(rng.randint(1, 9)):
            roll = rng.random()
            if roll < 0.07:
                clause += 1
            if roll < 0.3:
                seq.append(s.unit(rng.choice(words), clause, rng.random() < 0.03))
            elif roll < 0.38:
                seq.append(b.target(clause))
            elif roll < 0.42:
                seq.append(b.number(clause))
            else:
                seq.append(s.unit(rng.choice(b.vocab), clause))
        cases.append(seq)
    return cases


def sentence_texts(rng, vocab, words):
    out = []
    for _ in range(6_000):
        parts = [rng.choice(vocab) for _ in range(rng.randint(0, 4))]
        parts.insert(rng.randint(0, len(parts)), rng.choice(words))
        for _ in range(rng.randint(0, 2)):
            parts.insert(rng.randint(0, len(parts)), rng.choice(vocab + words))
        if rng.random() < 0.3:
            parts.insert(rng.randint(0, len(parts)), rng.choice(["3", "،", "؟", "يا", ".", "و", "إنت", "عشانك"]))
        out.append(" ".join(parts))
    return out


def setup(lex, corpus_calls, rng):
    groups = person.lexicon_words(lex, rng)
    vocab = set(person.plan_source_words()) | set(sets(*person.PLAN_SETS)) | groups
    for name in person.SAMPLED_SETS:
        value = sorted(getattr(gender, name))
        vocab |= set(rng.sample(value, min(40, len(value))))
    vocab |= t09e_source_words() | set(sets(*T09E_SETS)) | set(THINGS + HUMANS + OBJECTS + ADDRESS_WORDS + GAPS)
    vocab = sorted(vocab)
    targets = person.target_words(lex, rng)
    p = pools(lex, rng)
    words = target_pool(p)
    ipa = {}
    for key in corpus_calls:
        for word, _, reading, _ in json.loads(key):
            if reading is not None:
                ipa.setdefault(word, reading)
    missing = [w for w in sorted(set(targets) | set(words) | set(person.LEMMA_WORDS)) if w not in ipa]
    for word, reading in person.harvest_ipa(missing, lex).items():
        ipa.setdefault(word, reading)
    targets = [w for w in targets if w in ipa]
    return person.Builder(rng, lex, ipa, targets, vocab), p, words


def main():
    lex = lexicon.for_root(os.environ["ARZ_ESPEAK_ROOT"])
    if lex.source != "tree":
        raise SystemExit(f"the lexicon came from {lex.source!r}, not the tree")
    corpus_calls = person.record_calls(person.corpus_texts(), lex)
    rng = random.Random(SEED)
    b, p, words = setup(lex, corpus_calls, rng)

    corpus = [[json.loads(key), *answers(json.loads(key), lex)] for key in corpus_calls]
    seen = set(corpus_calls)

    def fresh(seqs):
        kept = []
        for seq in seqs:
            key = json.dumps(seq, ensure_ascii=False)
            if key not in seen:
                seen.add(key)
                kept.append([seq, *answers(seq, lex)])
        return kept

    sentence_calls = person.record_calls(sentence_texts(rng, b.vocab, words), lex)
    sentences = fresh(json.loads(key) for key in sentence_calls)
    lexwords = {"fem_adj": [], "masc_adj": [], "ta_noun": [], "def_ta": [], "at": [], "broken": [], "poss_fem": [],
                "verbs": [], "def": []}
    for word in sorted(b.vocab):
        tag = lex.tags.get(word, 0)
        if tag & person.ADJF and not word.startswith("ال"):
            lexwords["fem_adj"].append(word)
        if tag & person.ADJM and not word.startswith("ال"):
            lexwords["masc_adj"].append(word)
        if word.endswith("ة") and not word.startswith("ال"):
            lexwords["ta_noun"].append(word)
        if word.startswith("ال") and word.endswith(("ة", "ه")):
            lexwords["def_ta"].append(word)
        if word.endswith("ات"):
            lexwords["at"].append(word)
        if person.BROKEN_PL.match(word[2:] if word.startswith("ال") else word):
            lexwords["broken"].append(word)
        if person.POSS_FEM.search(word) and len(word) >= 5:
            lexwords["poss_fem"].append(word)
        if gender.verb_person(word, lex):
            lexwords["verbs"].append(word)
        if word.startswith("ال") and len(word) > 4:
            lexwords["def"].append(word)
    person_cases = person.structured(b, lexwords)
    person_cases = rng.sample(person_cases, min(15_000, len(person_cases)))
    synthetic = fresh(homograph_cases(b, p, b.vocab) + form_cases(b, p, b.vocab) + third_fem_cases(b, p, b.vocab)
                      + person_cases + windows(b, words, 40_000) + bare_cases(b, lex))
    subject_words = sorted(set(THINGS + HUMANS + SHORT_DEFINITE + SUBJECT_SHAPES + sets("_DEF_TIME", "_HUMAN_PL",
                                                                                        *PRONOUN_SETS)
                               + [w for w in b.vocab if w.startswith("ال")] + rng.sample(b.vocab, 300) + [""]))
    subject_like = [[w, gender._subject_like(w, lex)] for w in subject_words]
    fixture = {
        "meta": {
            "seed": SEED,
            "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
            "source": "arz_frontend.gender.plan, whole, with the fork's tree lexicon (source 'tree') at the golden "
                      "image's model revision",
            "corpus": "every seq the pipeline passes to gender.plan while tiny_voca.text.phonemize reads each golden "
                      "record, its utterances and its infer.sentences pieces, answered for addressee 'f' and 'm'",
            "sentences": "plan seqs recorded while phonemizing seeded sentences of the spellings _homographs and "
                         "_form_cues read among their cue words",
            "synthetic": "seeded seqs around _homographs (openers, 1s cues, 3ms pronouns, following pronouns, "
                         "relatives and ال words, addressed sentences) and _form_cues (subjects of each kind, "
                         "objects or none after, the 3fs look-back), a sample of the T09d person seqs, windows, and "
                         "every voice-other spelling with Form I/II or participle rows after feminine-capable "
                         "subjects",
            "out": "per addressee, [index, person, inti, form, form1] of every Target that is not the default",
            "counts": {},
        },
        "corpus": corpus,
        "sentences": sentences,
        "synthetic": synthetic,
        "subject_like": subject_like,
    }
    counts = {name: len(fixture[name]) for name in ("corpus", "sentences", "synthetic", "subject_like")}
    for name in ("corpus", "sentences", "synthetic"):
        counts[name + "_formed"] = sum(1 for _, out_f, out_m in fixture[name]
                                       if any(t[3] or t[4] for t in out_f + out_m))
    fixture["meta"]["counts"] = counts
    payload = json.dumps(fixture, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with OUTPUT.open("wb") as out:
        with gzip.GzipFile(fileobj=out, mode="wb", mtime=0, filename="") as packed:
            packed.write(payload)
    print(json.dumps(counts), OUTPUT.stat().st_size, hashlib.sha256(OUTPUT.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
