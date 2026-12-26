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
OUTPUT = FIXTURES / "plan_person.json.gz"
SEED = 20261222
PLAN_SETS = ["_NOT_SUBJECT", "_HUMAN_AT", "CHANGE_VERBS", "NEWS_VERBS", "_HUMAN_PL", "_TIME_NOUNS", "INTRANSITIVE",
             "FEM_ANIMATE", "FEM_NOUNS", "_ADVERBS", "_CLAUSE_OPEN", "_QUANT_PRON", "_DEF_TIME", "_ME", "_GOD",
             "_DEMONSTRATIVE", "_FEM_HEADS", "_NAME_FUNCTION", "_REL", "_QUESTION", "MASC_SUBJ", "SECOND_PRON",
             "SECOND_CONJ", "FEM_PRON", "FIRST_PERSON", "THIRD_F", "THIRD_M", "PLURAL_PRON"]
SAMPLED_SETS = ["FEMALE_NAMES", "MALE_NAMES", "NAME_WORDS", "FEM_VOCATIVE", "MASC_ADJ", "_EVALUATIVE"]
HARAKAT = ["ِ", "ْ", "َ", "ُ"]
LEMMA_WORDS = ["اختفت", "ضعت", "فت", "فتي", "قالتك", "قالته", "قالتها", "موت", "وسخنتي", "وعدتك", "وعدته",
               "وعدتها", "وعدتني", "وعدتلي"]
LEMMA_SETS = ["INTRANSITIVE", "CHANGE_VERBS", "NEWS_VERBS"]
P3FS, P2FS, P1S, P3MS, ADJF, ADJM = 1, 2, 4, 8, 16, 32
P23, PPL, NPOSS, NOUN = 256, 512, 1024, 2048
BROKEN_PL = gender._BROKEN_PL
POSS_FEM = gender._POSS_FEM


def no_op(*_):
    return None


def plain_seq(seq):
    return [[word, raw, ipa, clause] for word, raw, ipa, clause in seq]


def plain_out(targets):
    return [[index, target.person, target.inti] for index, target in enumerate(targets)
            if target.person or target.inti or target.form or target.form1]


def answers(seq, lex):
    units = [tuple(unit) for unit in seq]
    return [plain_out(gender.plan(units, addressee, lex)) for addressee in ("f", "m")]


def record_calls(texts, lex):
    calls = {}
    original = gender.plan

    def recording(seq, addressee, lex_arg=None):
        if lex_arg is not lex:
            raise SystemExit("plan was called without the tree's lexicon")
        calls.setdefault(json.dumps(plain_seq(seq), ensure_ascii=False), None)
        return original(seq, addressee, lex_arg)

    gender.plan = recording
    try:
        for text in texts:
            try:
                frontend.phonemize(text)
            except frontend.NothingToPronounce:
                pass
    finally:
        gender.plan = original
    return calls


def corpus_texts():
    texts = []
    for record in golden_records():
        texts += [utterance["text"] for utterance in record.get("utterances", [])]
        texts += infer.sentences(infer.finished(record["text"].translate(WESTERN_DIGITS)))
    return texts


def plan_source_words():
    source = Path(gender.__file__).read_text(encoding="utf-8")
    start = source.index("# ── person of a ت-perfect")
    end = source.index("def _subject_like")
    return set(re.findall("[ء-ي]+", source[start:end]))


def lexicon_words(lex, rng):
    tags = sorted(lex.tags)
    groups = {
        "fem_adj": [w for w in tags if lex.tags[w] & ADJF and not w.startswith("ال")],
        "masc_adj": [w for w in tags if lex.tags[w] & ADJM and not w.startswith("ال")],
        "ta_noun": [w for w in tags if w.endswith("ة") and lex.tags[w] & NOUN and not w.startswith("ال")],
        "def_ta": [w for w in tags if w.startswith("ال") and (w.endswith("ة") or w.endswith("ه"))],
        "at": [w for w in tags if w.endswith("ات")],
        "broken": [w for w in tags if BROKEN_PL.match(w[2:] if w.startswith("ال") else w)],
        "poss_fem": [w for w in tags if POSS_FEM.search(w) and len(w) >= 5 and not lex.is_ambiguous(w)],
        "verbs": [w for w in tags if lex.tags[w] & (P3FS | P2FS | P1S | P3MS | P23 | PPL)],
        "def": [w for w in tags if w.startswith("ال") and len(w) > 4],
    }
    out = set()
    for name, words in groups.items():
        out |= set(rng.sample(words, min(120 if name != "verbs" else 300, len(words))))
    return out


def target_words(lex, rng):
    ambiguous = sorted(w for w in lex.ambiguous if lex.alternative(w, "3fs") or lex.alternative(w, "2fs"))
    picks = set(rng.sample(ambiguous, min(700, len(ambiguous))))
    negated = [w for w in ambiguous if re.search("ت(?:ني|لي)ش$", w)]
    picks |= set(rng.sample(negated, min(80, len(negated))))
    for name in LEMMA_SETS:
        for lemma in getattr(gender, name):
            picks.add(lemma + "ت")
            picks.add(lemma + "تها")
    ending_t = sorted(w for w in picks if w.endswith("ت"))
    for word in rng.sample(ending_t, min(150, len(ending_t))):
        for clitic in ("ني", "لي", "ها", "ه", "لنا", "نيش", "ليش", "ك"):
            picks.add(word + clitic)
    for word in rng.sample(sorted(picks), 200):
        picks.add(rng.choice("وف") + word)
    picks |= {"رجعت", "اتصلت", "عملت", "خلصت", "زادت", "حصلت", "وصلت", "كلمتني", "شفتها", "عملتلنا", "قلتلي",
              "أصدرت", "أعلنت", "ارتفعت", "تراجعت", "اتأخرت", "نشفت", "غليت", "باظت", "فضلت", "قعدت", "روحت",
              "ورجعت", "فرجعت", "اتعلمت", "بتاعتك", "بتاعته", "صورتك", "عربيتي"}
    return sorted(picks)


def harvest_ipa(words, lex):
    ipa = {}
    calls = record_calls(words, lex)
    for key in calls:
        for word, _, reading, _ in json.loads(key):
            if reading is not None:
                ipa.setdefault(word, reading)
    return ipa


class Builder:
    def __init__(self, rng, lex, ipa, targets, vocab):
        self.rng = rng
        self.lex = lex
        self.ipa = ipa
        self.targets = targets
        self.vocab = vocab

    def unit(self, word, clause=0, raw=None):
        return [word, raw or word, self.ipa.get(word, "x"), clause]

    def number(self, clause=0):
        return ["3", "3", None, clause]

    def target(self, clause=0):
        word = self.rng.choice(self.targets)
        raw = word + self.rng.choice(HARAKAT) if self.rng.random() < 0.06 else word
        return self.unit(word, clause, raw)

    def words(self, pool, clause=0, count=1):
        return [self.unit(self.rng.choice(pool), clause) for _ in range(count)]


def sets(*names):
    out = set()
    for name in names:
        out |= getattr(gender, name)
    return sorted(out)


def structured(b, lexwords):
    rng = b.rng
    cases = []
    subjects = sets("FEM_ANIMATE", "FEM_NOUNS", "THIRD_F", "THIRD_M", "MASC_SUBJ", "FIRST_PERSON", "SECOND_PRON",
                    "FEM_PRON", "PLURAL_PRON", "SECOND_CONJ", "_HUMAN_AT", "_HUMAN_PL", "_NOT_SUBJECT",
                    "_NAME_FUNCTION", "_DEF_TIME", "_TIME_NOUNS")
    subjects += rng.sample(sorted(gender.FEMALE_NAMES), 80) + rng.sample(sorted(gender.MALE_NAMES), 40)
    subjects += sorted(gender.NAME_WORDS & (gender.FEMALE_NAMES | gender.MALE_NAMES))
    subjects += lexwords["def_ta"] + lexwords["at"] + lexwords["broken"] + lexwords["poss_fem"] + lexwords["def"]
    subjects += ["و" + w for w in rng.sample(subjects, 120)] + ["ف" + w for w in rng.sample(subjects, 80)]
    subjects += ["حاجة", "حاجه", "فاطمة", "والبنت", "فالحكومة", "وامي", "الاه", "الله", "الصلاه", "الحفلة",
                 "الامتحانات", "الحاجات", "الستات", "البنات", "مشكلة", "رسالة", "شركة", "الأسعار", "أسعار",
                 "الهدوم", "شوارع", "مشاكل", "مصاريف", "الشغل", "الأكل", "واحدة", "ستها", "بنوتة"]
    openers = sets("_CLAUSE_OPEN", "_ADVERBS") + ["وبرضه", "فخلاص", "ولسه", "فجأة", "البيت", "كتير"]
    middles = sets("_ADVERBS", "_REL", "_DEMONSTRATIVE", "_QUANT_PRON") + lexwords["fem_adj"][:20]
    middles += ["ال" + w for w in lexwords["fem_adj"][:30]]
    for subject in subjects:
        for _ in range(6):
            lead = rng.choice([[], [], [b.unit(rng.choice(openers))], [b.unit(rng.choice(b.vocab))],
                               [b.unit(rng.choice(openers), 0)], [b.number()]])
            mids = b.words(middles, 0, rng.choice([0, 0, 1, 1, 2, 3]))
            clause = 1 if rng.random() < 0.1 else 0
            cases.append(lead + [b.unit(subject)] + mids + [b.target(clause)])
    heads = sets("_FEM_HEADS") + lexwords["ta_noun"][:60] + ["الشركة", "ساعة", "مرة", "حلوة", "كبيرة"]
    heads += lexwords["broken"][:60] + sets("_HUMAN_PL")
    for head in heads:
        for _ in range(4):
            noun = rng.choice(subjects + b.vocab)
            lead = rng.choice([[], [b.unit(rng.choice(openers))], [b.unit(rng.choice(b.vocab))], [b.number(1)]])
            cases.append(lead + [b.unit(head), b.unit(noun)] + b.words(middles, 0, rng.choice([0, 0, 1]))
                         + [b.target()])
    for subject in subjects:
        demo = [b.unit(rng.choice(sets("_DEMONSTRATIVE")))] if rng.random() < 0.3 else []
        lead = [b.unit(rng.choice(sets("_FEM_HEADS")))] if rng.random() < 0.2 else []
        between = b.words(b.vocab, 0, rng.choice([0, 0, 1, 2, 3, 6, 8]))
        tail = rng.choice([[b.target()], [b.unit(rng.choice([w for w in b.targets if w.endswith("ها")]))]])
        cases.append(lead + [b.unit(subject)] + demo + [b.unit(rng.choice(sets("_REL")))] + between + tail)
        cases.append([b.unit(rng.choice(sets("_REL")))] + between + tail)
    lemma_targets = [w for w in b.targets if any(w.startswith(lemma) for name in LEMMA_SETS
                                                  for lemma in getattr(gender, name))]
    afters = subjects + lexwords["ta_noun"] + lexwords["fem_adj"][:40] + sets("_ADVERBS", "_TIME_NOUNS")
    afters += ["بالرسالة", "للبنت", "والحكومة", "مشكلة", "رسالة", "إدارة", "مبيعات", "أسعار", "قرار", "مع"]
    for word in rng.sample(afters, min(900, len(afters))) + afters[:200]:
        for target in rng.sample(lemma_targets, 3) + [rng.choice(b.targets)]:
            nxt = rng.choice(["الموقع", "الشركة", "البيت", "", "كبيرة", "امبارح"])
            adverbs = b.words(sets("_ADVERBS"), 0, rng.choice([0, 0, 0, 1, 2, 3]))
            tail = [b.unit(nxt, rng.choice([0, 0, 1]))] if nxt else []
            cases.append([b.unit(target)] + adverbs + [b.unit(word)] + tail)
    verbs = lexwords["verbs"] + ["و" + w for w in lexwords["verbs"][:80]] + ["ف" + w for w in lexwords["verbs"][:60]]
    for verb in verbs:
        for _ in range(3):
            gap = b.words(b.vocab, 0, rng.choice([0, 1, 2, 3, 4, 6, 9]))
            clause = rng.choice([0, 0, 1])
            cases.append([b.target()] + gap + [b.unit(verb, clause)])
            cases.append([b.unit(verb)] + gap + [b.target(clause)])
    for target in rng.sample(b.targets, min(400, len(b.targets))):
        for extra in ([], [b.unit("يا")], [b.unit(rng.choice(sets("SECOND_PRON")))],
                      [b.unit(rng.choice(sets("_QUESTION")), rng.choice([0, 1]))],
                      [b.unit(rng.choice(sets("FIRST_PERSON")))]):
            me = [b.unit(rng.choice(sets("_ME")), rng.choice([0, 0, 1]))] if rng.random() < 0.6 else []
            cases.append(extra + [b.unit(target)] + me)
            cases.append([b.unit(target)] + me + extra)
    adjectives = lexwords["fem_adj"] + lexwords["masc_adj"] + rng.sample(sorted(gender.FEMALE_NAMES), 20)
    for adjective in adjectives:
        for _ in range(2):
            gap = rng.choice([[], [b.unit(rng.choice(b.vocab))], [b.unit("البيت")], [b.unit("ساعة")],
                              [b.unit(rng.choice(lexwords["masc_adj"]))], b.words(b.vocab, 0, 2),
                              b.words(b.vocab, 0, 3)])
            lead = rng.choice([[], [], [b.unit(rng.choice(sets("FIRST_PERSON")))], [b.unit("هي")],
                               [b.unit(rng.choice(verbs))]])
            cases.append(lead + [b.target()] + gap + [b.unit(adjective, rng.choice([0, 0, 0, 1]))])
    for verb in verbs[:200]:
        for god in sets("_GOD"):
            cases.append([b.unit(rng.choice(subjects)), b.unit(god), b.unit(verb), b.target()])
    for pron in sets("SECOND_PRON", "FEM_PRON", "SECOND_CONJ"):
        for _ in range(8):
            unit = b.unit(pron)
            if rng.random() < 0.3:
                unit[2] = None
            cases.append(b.words(b.vocab, 0, rng.choice([0, 1, 2])) + [unit] + b.words(b.vocab, 0, 2)
                         + rng.choice([[], [b.target()]]))
    return cases


SHAPED = ["البنت الحلوة", "هي دي", "مامتي و", "الشركة ", "الده", "السه", "البه", "المه", "الية", "الذات", "الآت",
          "الصلات", "الهبات", "الفئات", "هدية", "قضية", "حرية", "شكوية", "الهدية", "وهدية", "فقضية", "الجاه", "الاله",
          "السله", "العله"]
ENTRY_WORDS = ["بالرسالة", "للبنت", "والحكومة", "بالشركة", "للشركة", "والرسالة", "بالمشكلة", "للمدرسة", "والامتحانات",
               "بالحاجات", "للمرة"]
FILLERS = ["كتير", "قوي", "خالص", "برضه", "كمان", "جدا", "اوي", "تاني", "بسرعة", "النهارده", "زيادة", "شوية"]


def gap_cases(b, lex):
    rng = b.rng
    cases = []
    tags = sorted(lex.tags)
    by_person = {}
    for word in rng.sample(tags, 40_000):
        person = gender.verb_person(word, lex)
        if person:
            by_person.setdefault(person, []).append(word)
    fem = sets("FEM_ANIMATE", "THIRD_F") + ["فاطمة", "مريم", "الشركة", "الحكومة"]
    for subject in rng.sample(fem, 40) + ["فاطمة", "البنت"]:
        for demo in sets("_DEMONSTRATIVE"):
            cases.append([b.unit(subject, 0), b.unit(demo, 1), b.unit("اللي", 1), b.target(1)])
    for head in sets("_FEM_HEADS"):
        for noun in ("خالي", "الولد", "أحمد", "ده", "عمي", "البيت"):
            cases.append([b.unit(head, 0), b.unit(noun, 1), b.unit("اللي", 1), b.target(1)])
            cases.append([b.unit(head, 0), b.unit(noun, 0), b.unit("اللي", 0), b.target(0)])
    lemmas = sorted(set(sets(*LEMMA_SETS)))
    verbs = [w for w in b.targets if any(w.startswith(lemma) or w[1:].startswith(lemma) for lemma in lemmas)]
    for word in ENTRY_WORDS + SHAPED[-4:]:
        for verb in rng.sample(verbs, min(40, len(verbs))):
            cases.append([b.unit(verb), b.unit(word)])
            cases.append([b.unit(verb), b.unit(word), b.unit("الموقع")])
    fives = [w for w in tags if w.startswith("ال") and len(w) == 5 and not w.endswith(("ة", "ه", "ات"))]
    sixes = [w for w in tags if w.startswith("ال") and len(w) == 6 and not w.endswith(("ة", "ه", "ات"))]
    t_final = [w for w in b.targets if w.endswith("ت")]
    picks = rng.sample(fives, min(80, len(fives))) + rng.sample(sixes, min(20, len(sixes)))
    picks += ["الأكل", "الشغل", "الفلوس", "الدرس", "البيع", "الجيش", "النور", "الحزن", "الصيف", "الفرح", "الكلب",
              "الورق", "الموز"]
    for word in picks:
        for lead in ([], [b.unit("و")], [b.unit("لما")], [b.unit("ده")]):
            cases.append(lead + [b.unit(word), b.unit(rng.choice(t_final))])
            cases.append(lead + [b.unit(word), b.unit(rng.choice(sets("_QUANT_PRON"))), b.unit(rng.choice(t_final))])
    later = [rng.choice("وف") + w for person in ("3fs", "1s", "2fs") for w in by_person.get(person, [])[:25]]
    for verb in later:
        for gap in (8, 9, 10, 11):
            cases.append([b.target()] + [b.unit(rng.choice(FILLERS), 1) for _ in range(gap)] + [b.unit(verb, 2)])
    objects = [w for w in b.targets if re.search("ت(?:ني|لي)(?:ش)?$", w)][:40] + ["كلمتني", "قلتلي"]
    second_verbs = by_person.get("23", [])[:40]
    for obj in objects:
        for verb23 in rng.sample(second_verbs, min(6, len(second_verbs))):
            for lead in ([b.unit("يا")], [b.unit("إيه")], [b.unit("هي")]):
                one, two = rng.choice(t_final), rng.choice(t_final)
                cases.append(lead + [b.unit(obj, 0), b.unit(one, 1), b.unit(two, 2), b.unit(verb23, 2)])
                cases.append(lead + [b.unit(obj, 0), b.unit(verb23, 1), b.unit(one, 2)])
                cases.append(lead + [b.unit(obj, 0), b.unit(one, 1), b.unit(verb23, 2), b.unit(two, 3)])
    return cases + fixed_cases(b, t_final)


def fixed_cases(b, t_final):
    cases = []
    change = [lemma + "ت" for lemma in sorted(gender.CHANGE_VERBS) if lemma + "ت" in b.ipa]
    leading = [verb for verb in change if verb[:1] in "اتإ"]
    for verb in leading:
        for word in ("الشغل", "الأكل", "البيت", "الدرس"):
            cases.append([b.unit(verb), b.unit(word), b.unit("الكبير")])
        for word in sorted(gender._TIME_NOUNS):
            cases.append([b.unit(verb), b.unit(word), b.unit("الصبح")])
    for verb in change:
        for word in ("الله", "الاه", "البه", "المه", "الده"):
            cases.append([b.unit(verb), b.unit(word)])
    fillers = ["كتير", "قوي", "جدا", "اوي", "زيادة"]
    for head in ("البنت", "مامتي", "الشركة", "جارتي", "فاطمة", "الولد"):
        for gap in (6, 7, 8):
            for verb in t_final[:5]:
                between = [b.unit(fillers[k % len(fillers)]) for k in range(gap)]
                cases.append([b.unit(head), b.unit("اللي")] + between + [b.unit(verb)])
    masculine = sorted(w for w in gender.MASC_SUBJ | gender.THIRD_M | gender.MALE_NAMES if w.startswith("ال"))
    for head in masculine:
        for verb in t_final[:3]:
            cases.append([b.unit(head), b.unit("اللي"), b.unit(verb)])
    for first in ("أنا", "وأنا"):
        for pronoun in sorted(gender.SECOND_PRON | gender.SECOND_CONJ):
            for verb in t_final[:3]:
                cases.append([b.unit(first, 0), b.unit(pronoun, 1), b.unit(verb, 2)])
                cases.append([b.unit(pronoun, 0), b.unit(verb, 1), b.unit(first, 2)])
    for head in masculine + ["البنت", "مامتي", "الشركة", "جارتي", "فاطمة", "الولد"]:
        for gap in (4, 5, 6, 7, 8):
            for verb in t_final[:3]:
                between = [b.unit(fillers[k % len(fillers)]) for k in range(gap)]
                cases.append([b.unit(head), b.unit("اللي")] + between + [b.unit(verb)])
                cases.append([b.unit("امبارح"), b.unit(head), b.unit("اللي")] + between + [b.unit(verb)])
    plain = ["كتير", "جدا", "اوي", "برضه"]
    for head in ("البنت", "مامتي", "الشركة", "جارتي", "فاطمة", "الأستاذ"):
        for gap in (6, 7, 8):
            for verb in t_final[:5]:
                between = [b.unit(plain[k % len(plain)]) for k in range(gap)]
                cases.append([b.unit("امبارح"), b.unit(head), b.unit("اللي")] + between + [b.unit(verb)])
    for verb in LEMMA_WORDS:
        for after in (["شركة"], ["البنات"], ["الأسعار"], ["الحكومة"], ["شغل", "البيت"], ["شركة", "الكهربا"],
                      ["أسعار", "البيت"]):
            cases.append([b.unit(verb)] + [b.unit(word) for word in after])
    for verb in t_final[:5] + ["خرجت", "عملت"]:
        cases.append([b.unit("هو"), b.unit("البنت"), b.unit("اللي", 1), b.unit(verb, 1)])
        cases.append([b.unit("الولد"), b.unit("شاف"), b.unit("البنت"), b.unit("اللي", 1), b.unit(verb, 1)])
        for demo in sorted(gender._DEMONSTRATIVE):
            cases.append([b.unit("كلام"), b.unit(demo, 1), b.unit(verb, 1)])
    for verb in t_final[:10] + ["خرجت", "عملت", "قالت"]:
        cases.append([b.unit("يا"), [verb, verb, None, 0]])
        cases.append([b.unit("البنت"), [verb, verb, None, 0], b.unit("خرجت")])
    for head in sorted(w for w in gender._HUMAN_PL if BROKEN_PL.match(w)):
        for verb in t_final[:3] + ["خرجت", "عملت"]:
            for word in ("الكبار", "الكتب", "الشغل"):
                cases.append([b.unit(head), b.unit(word), b.unit(verb)])
                cases.append([b.unit("هو"), b.unit(head, 1), b.unit(word, 1), b.unit(verb, 1)])
    return cases


def windows(b, count):
    rng = b.rng
    cases = []
    for _ in range(count):
        seq = []
        clause = 0
        for _ in range(rng.randint(1, 9)):
            roll = rng.random()
            if roll < 0.06:
                clause += 1
            if roll < 0.28:
                seq.append(b.target(clause))
            elif roll < 0.33:
                seq.append(b.number(clause))
            else:
                seq.append(b.unit(rng.choice(b.vocab), clause))
        cases.append(seq)
    return cases


def sentence_texts(rng, vocab, targets):
    out = []
    for _ in range(9_000):
        parts = [rng.choice(vocab) for _ in range(rng.randint(0, 4))]
        parts.insert(rng.randint(0, len(parts)), rng.choice(targets))
        for _ in range(rng.randint(0, 2)):
            parts.insert(rng.randint(0, len(parts)), rng.choice(vocab + targets))
        if rng.random() < 0.25:
            parts.insert(rng.randint(0, len(parts)), rng.choice(["3", "،", "؟", "يا", ".", "و"]))
        out.append(" ".join(parts))
    return out


def main():
    root = os.environ["ARZ_ESPEAK_ROOT"]
    lex = lexicon.for_root(root)
    if lex.source != "tree":
        raise SystemExit(f"the lexicon came from {lex.source!r}, not the tree")
    corpus_calls = record_calls(corpus_texts(), lex)
    gender._homographs = no_op
    gender._form_cues = no_op
    rng = random.Random(SEED)
    groups = lexicon_words(lex, rng)
    tags = lex.tags
    lexwords = {
        "fem_adj": sorted(w for w in groups if tags.get(w, 0) & ADJF and not w.startswith("ال")),
        "masc_adj": sorted(w for w in groups if tags.get(w, 0) & ADJM and not w.startswith("ال")),
        "ta_noun": sorted(w for w in groups if w.endswith("ة") and not w.startswith("ال")),
        "def_ta": sorted(w for w in groups if w.startswith("ال") and (w.endswith("ة") or w.endswith("ه"))),
        "at": sorted(w for w in groups if w.endswith("ات")),
        "broken": sorted(w for w in groups if BROKEN_PL.match(w[2:] if w.startswith("ال") else w)),
        "poss_fem": sorted(w for w in groups if POSS_FEM.search(w) and len(w) >= 5),
        "verbs": sorted(w for w in groups if gender.verb_person(w, lex)),
        "def": sorted(w for w in groups if w.startswith("ال") and len(w) > 4),
    }
    vocab = set(plan_source_words()) | set(sets(*PLAN_SETS)) | groups
    for name in SAMPLED_SETS:
        value = sorted(getattr(gender, name))
        vocab |= set(rng.sample(value, min(40, len(value))))
    vocab |= {p + w for w in rng.sample(sorted(vocab), 300) for p in ("و", "ف")}
    vocab = sorted(vocab)
    targets = target_words(lex, rng)
    ipa = {}
    for key in corpus_calls:
        for word, _, reading, _ in json.loads(key):
            if reading is not None:
                ipa.setdefault(word, reading)
    missing = [w for w in sorted(set(targets) | set(vocab)) if w not in ipa
               and (w in set(targets) or w.endswith("ت") or gender._CLITIC_SPELL.search(w))]
    missing += [w for w in LEMMA_WORDS if w not in ipa and w not in missing]
    for word, reading in harvest_ipa(missing, lex).items():
        ipa.setdefault(word, reading)
    targets = [w for w in targets if w in ipa]
    b = Builder(rng, lex, ipa, targets, vocab)

    corpus = []
    for key in corpus_calls:
        seq = json.loads(key)
        out_f, out_m = answers(seq, lex)
        corpus.append([seq, out_f, out_m])
    seen = set(corpus_calls)

    def fresh(seqs):
        kept = []
        for seq in seqs:
            key = json.dumps(seq, ensure_ascii=False)
            if key not in seen:
                seen.add(key)
                kept.append([seq, *answers(seq, lex)])
        return kept

    sentence_calls = record_calls(sentence_texts(rng, vocab, targets), lex)
    sentences = fresh(json.loads(key) for key in sentence_calls)
    synthetic = fresh(structured(b, lexwords) + windows(b, 60_000) + gap_cases(b, lex))
    words = sorted(set(vocab) | set(targets) | {"و" + w for w in sets("_TIME_NOUNS", "_ADVERBS")} | set(SHAPED)
                   | {"وا" + w for w in lexwords["def_ta"][:30]} | {"فال" + w[2:] for w in lexwords["def_ta"][:30]}
                   | {"ال" + w for w in gender._HUMAN_PL if BROKEN_PL.match(w)})
    fem_subject = [[w, [gender._is_fem_subject(w, lex, strict, opening) for strict in (False, True)
                        for opening in (False, True)]] for w in words]
    fem_capable = [[w, gender._fem_capable(w)] for w in words]
    fixture = {
        "meta": {
            "seed": SEED,
            "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
            "source": "arz_frontend.gender.plan with _homographs and _form_cues patched to no-ops, with the fork's "
                      "tree lexicon (source 'tree') at the golden image's model revision",
            "corpus": "every seq the pipeline passes to gender.plan while tiny_voca.text.phonemize reads each golden "
                      "record, its utterances and its infer.sentences pieces, answered for addressee 'f' and 'm'",
            "sentences": "plan seqs recorded while phonemizing seeded sentences of ت-perfects among subject, "
                         "opener, adverb, relative, verb and adjective words",
            "synthetic": "seeded seqs around every branch of plan: subjects before the verb with openers and "
                         "modifiers, construct heads, relatives, subjects after verbs of change / news, later "
                         "verbs, 1s objects, adjectives after the verb, blessings, 2nd-person pronouns, and windows",
            "out": "per addressee, [index, person, inti] of every Target that is not the default",
            "counts": {},
        },
        "corpus": corpus,
        "sentences": sentences,
        "synthetic": synthetic,
        "fem_subject": fem_subject,
        "fem_capable": fem_capable,
    }
    counts = {name: len(fixture[name]) for name in ("corpus", "sentences", "synthetic", "fem_subject")}
    counts["planned"] = sum(1 for name in ("corpus", "sentences", "synthetic") for _, out_f, out_m in fixture[name]
                            if out_f or out_m)
    fixture["meta"]["counts"] = counts
    payload = json.dumps(fixture, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with OUTPUT.open("wb") as out:
        with gzip.GzipFile(fileobj=out, mode="wb", mtime=0, filename="") as packed:
            packed.write(payload)
    print(json.dumps(counts), OUTPUT.stat().st_size)


if __name__ == "__main__":
    main()
