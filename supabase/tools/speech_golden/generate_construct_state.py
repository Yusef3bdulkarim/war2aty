import gzip
import hashlib
import json
import os
import random
import sys
from pathlib import Path

if os.environ.get("PYTHONHASHSEED") != "0":
    os.execve(sys.executable, [sys.executable, *sys.argv], {**os.environ, "PYTHONHASHSEED": "0"})

sys.path.insert(0, "/model/code")

from generate_postprocess import corpus_texts, lexicon_sentences
from arz_frontend import gender, lexicon, sandhi
from arz_frontend.normalize import Unit
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "construct_state.json.gz"
SEED = 20261225
WORD_SETS = ["PLACES", "PARTNERS", "TYPE_HEADS", "_VERBISH", "NUMBER_HEADS", "KIN", "FUNCTION", "NOT_NOUN",
             "QUANT_BEFORE", "PREDICATE_BEFORE", "DEF_ADVERBS", "_DAY_NAMES", "ADJ_HEADS", "ADJ_PARTNERS",
             "ORDINAL_ADJ", "NOT_PARTNER", "_ELATIVES"]
GENDER_SETS = ["MASC_ADJ", "_EVALUATIVE"]
NAME_SETS = ["FEMALE_NAMES", "MALE_NAMES", "NAME_WORDS"]
PRONOUN_SETS = ["THIRD_M", "THIRD_F", "PLURAL_PRON", "FIRST_PERSON", "SECOND_PRON", "FEM_PRON", "SECOND_CONJ"]
LETTERS = list("ابتثجحخدذرزسشصضطظعغفقكلمنهوي")
HEAD_IPA = ["kilma", "kilmɑ", "salaːh", "sɑlɑːh", "lamħa", "bitʕa", "bɑħɑ", "bɑʕɑ", "kilmaː", "kilmɑː", "kilmit",
            "kilmah", "kilme", "salaːha", "ʕaːda", "", "a", "aːh", "ħɑ", "laʕaːh"]
HEADS = ["شوية", "شويه", "علبة", "حصة", "حصه", "خدمة", "قليلة", "حلوة", "كبيرة", "سنة", "ساعة", "وعلبة", "فحصة",
         "صلاة", "ضعيفة", "بنسبة", "وقليلة"]
PARTNERS = ["الناس", "ملح", "رسم", "عربي", "مصر", "الأدب", "صاحبي", "كبيرة", "قدم", "بابا", "وردة", "بكرة"]
PREVIOUS = ["", "هي", "اشربي", "استنى", "أهم", "كل", "على", "يا", "شرب", "بيت"]
FOLLOWING = ["", "الخميس", "خميس", "الناس", "بيت"]
TIMES = ["يوم", "ليلة", "ليله", "صباح", "بكرة", "بكره", "امبارح", "إمبارح", "الساعة", "الساعه"]


def word(text, ipa="baːb"):
    return (text, (ipa,) if isinstance(ipa, str) else tuple(ipa), False, "", False)


def head(text, ipa="kilma"):
    return word(text, ipa)


def slot(text="5", prefix="", numeric=True, ipa="xamsa"):
    return (text, (ipa,), True, prefix, numeric)


def snapshot(units):
    return tuple((u.text, tuple(u.ipa), u.fixed, u.prefix, u.numeric) for u in units)


def answer(clause, lex):
    units = [Unit(text=text, ipa=list(ipa), fixed=fixed, prefix=prefix, numeric=numeric)
             for text, ipa, fixed, prefix, numeric in clause]
    sandhi.construct_state(units, lex)
    after = snapshot(units)
    if [unit[:1] + unit[2:] for unit in after] != [unit[:1] + unit[2:] for unit in clause]:
        raise SystemExit(f"construct_state changes more than the phonemes of {clause}")
    return tuple(unit[1] for unit in after)


def recorded(texts, adjectives):
    clauses = {}
    construct_state, is_adjective = sandhi.construct_state, sandhi._is_adjective

    def recording_clause(units, lex=None):
        before = snapshot(units)
        construct_state(units, lex)
        clauses[before] = tuple(tuple(u.ipa) for u in units)

    def recording_adjective(text, lex=None):
        if lex is None:
            raise SystemExit("_is_adjective is called without the lexicon")
        adjectives[text] = is_adjective(text, lex)
        return adjectives[text]

    sandhi.construct_state, sandhi._is_adjective = recording_clause, recording_adjective
    try:
        for text in texts:
            try:
                frontend.phonemize(text)
            except frontend.NothingToPronounce:
                pass
    finally:
        sandhi.construct_state, sandhi._is_adjective = construct_state, is_adjective
    return clauses


def filled(*units):
    return tuple(unit for unit in units if unit[0] or unit[2])


def probes(member):
    for partner in PARTNERS:
        for previous in PREVIOUS:
            yield filled(word(previous), head(member), word(partner))
    for previous in ("", "هي"):
        for unit in (slot(), slot(prefix="ال"), slot("wifi", numeric=False), slot("wifi", "ال", False)):
            yield filled(word(previous), head(member), unit)
    for text in HEADS:
        for previous in ("", "اشربي", "هي"):
            for following in FOLLOWING:
                yield filled(word(previous), head(text), word(member), word(following))
        yield (head(text), word(member), slot())
        yield (head(text), head(member), word("الناس"))
    for text in HEADS + ["فكرة", "فكره", "حاجة"]:
        for partner in PARTNERS:
            yield (word(member), head(text), word(partner))
    for text in ("حصة", "علبة", "خدمة", "شوية"):
        for time in TIMES:
            yield (head(text), word(time), word(member))


def without_member(name, member):
    module = sandhi if hasattr(sandhi, name) else gender
    original = getattr(module, name)
    return module, name, original, original - {member}


def without_collocation(text, partner):
    original = sandhi.COLLOCATIONS
    return sandhi, "COLLOCATIONS", original, original | {text: original[text] - {partner}}


def decisive(member, change, lex, rng):
    module, name, original, reduced = change
    candidates = list(dict.fromkeys(probes(member)))
    usual = [answer(clause, lex) for clause in candidates]
    setattr(module, name, reduced)
    try:
        found = [clause for clause, expected in zip(candidates, usual) if answer(clause, lex) != expected]
    finally:
        setattr(module, name, original)
    return rng.sample(found, min(3, len(found))), rng.sample(candidates, 12)


def member_clauses(lex, rng):
    clauses, undecided = set(), {}
    changes = [(name, member, without_member(name, member)) for name in WORD_SETS + GENDER_SETS
               for member in sorted(getattr(sandhi if hasattr(sandhi, name) else gender, name))]
    changes += [("IDIOMS", pair, without_member("IDIOMS", pair)) for pair in sorted(sandhi.IDIOMS)]
    changes += [("COLLOCATIONS", (text, partner), without_collocation(text, partner))
                for text, partners in sandhi.COLLOCATIONS.items() for partner in sorted(partners)]
    for name, member, change in changes:
        if name == "COLLOCATIONS":
            clause = (head(member[0]), word(member[1]))
            found, others = [clause], []
            setattr(sandhi, name, change[3])
            changed = answer(clause, lex)
            setattr(sandhi, name, change[2])
            if changed == answer(clause, lex):
                undecided.setdefault(name, []).append(" ".join(member))
        else:
            found, others = decisive(member[0] if name == "IDIOMS" else member, change, lex, rng)
            if not found:
                undecided.setdefault(name, []).append(" ".join(member) if name == "IDIOMS" else member)
        clauses |= set(found) | set(others)
    return clauses, undecided


def lexicon_pool(lex, rng):
    by_class = {}
    for text in sorted(set(lex.tags) | set(lex.ambiguous) | set(lex.readings)):
        mask = lex.tag(text)
        keys = [("bit", bit) for bit in range(13) if mask >> bit & 1]
        keys.append(("kind", lex.default_kind(text), lex.is_ambiguous(text)))
        keys.append(("shape", text[:1] in "وفبل", text[-1:], mask & (lexicon.NOUN | lexicon.NPOSS) > 0))
        if text in lex.adjectives:
            keys.append(("adjective", text[-1:]))
        if sandhi._ELATIVE.match(text):
            keys.append(("elative", lex.is_ambiguous(text), mask > 0))
        for key in keys:
            by_class.setdefault(str(key), []).append(text)
    pool = set(lex.shadda_only)
    for key in sorted(by_class):
        pool |= set(rng.sample(by_class[key], min(45, len(by_class[key]))))
    return sorted(pool)


def invented_words(rng):
    out = set()
    for ending in ("انة", "انه", "ين", "ة", "ه", "ية", "يه", "ي", "ات", "", "و"):
        for opening in ("", "م", "و", "ف", "ب", "ل", "وم", "أ", "ا", "وأ", "فا", "بي", "هت", "مبي"):
            for length in range(1, 5):
                out.add(opening + "".join(rng.choice(LETTERS) for _ in range(length)) + ending)
    return sorted(out)


def partner_clauses(words, rng):
    out = set()
    for text in words:
        for first in ("علبة", "حصة", "خدمة"):
            out.add(filled(head(first), word(text), word(rng.choice(FOLLOWING))))
        out.add((word(rng.choice(["اشربي", "استنى", "شرب"])), head("شوية"), word(text)))
        out.add((word(text), head(rng.choice(["علبة", "شوية", "شويه"])), word(rng.choice(["سجاير", "الأكل", "كبيرة"]))))
    return out


def head_clauses(words, rng):
    out = set()
    for text in words:
        if text[-1:] in "ةه":
            for partner in (word("الناس"), slot(), word(rng.choice(PARTNERS))):
                out.add((head(text, rng.choice(HEAD_IPA[:8] if rng.random() < 0.8 else HEAD_IPA)), partner))
    return out


def ending_clauses():
    out = set()
    for ipa in HEAD_IPA:
        for text in ("خدمة", "خدمه", "صلاة", "صلاه", "بصة", "بصه", "بضة", "بطة", "بظة", "بذة", "بسة", "بضه", "بطه",
                     "بظه", "بصات", "مطهية", "وضة", "صطبة", "سنه", "شه", "ة", "شة", "خدم", "طبخ"):
            out |= {(head(text, ipa), word("الناس")), (head(text, ("wi", ipa)), word("الناس")),
                    (head(text, (ipa, "wi")), word("الناس"))}
    return out


def prefix_clauses():
    out = set()
    for first in ("", "و", "ف", "وف", "وو"):
        for proclitic in ("", "ب", "ك", "ل", "ع", "بك", "لب"):
            for article in ("", "ال", "لل", "ا"):
                for stem in ("شركة", "شركه", "مة"):
                    out.add((head(first + proclitic + article + stem), word("الناس")))
        for opening in ("ي", "هي", "بي", "هت", "بت", "هن", "بن", "حي", "حت", "ما", "م", "ه", "ب", "ح", "ن", "ت", "حن"):
            for ending in ("ه", "ة"):
                out |= {(head(first + opening + stem + ending), word("الناس")) for stem in ("كس", "كسر")}
        for stem in ("دمة", "كلمة", "شوية", "علبة", "حصة", "سنة", "حلوة", "قليلة", "أوضة", "ساعة", "كبيرة", "خايفة",
                     "واحدة"):
            for partner in ("ملح", "رسم", "نوم", "إيد", "الأدب", "بابا"):
                out |= {(head(first + stem), word(partner)), (head("و" + first + stem), word(partner))}
            out.add((head(first + stem), slot()))
    return out


def structural_clauses():
    out = {(), (head("خدمة"),), (head("خدمة"), word("الناس", ())), (head("خدمة", ()), word("الناس")),
           (head("خدمة"), word("الناس", ("",))), (head("كل سنة"), word("الناس")), (head("كل سنة"), word("مصر")),
           (head("خِدْمَةٌ"), word("النَّاس")), (word("هِيَ"), head("خدمة"), word("الناس")),
           (word("عَلَى"), head("فِكْرَة"), word("الناس")), (head("عُلبةً"), word("كِبريت")),
           (head("قليلة"), word("الأَدَب")), (head("علبة"), word("إنتِ"))}
    for text in ("و", "وب", "وبت", "هي", "في", "إنتِ", "الناس", "يوم", "بابا"):
        for prefix, numeric in (("", True), ("", False), ("ال", False)):
            out |= {(head(first), slot(text, prefix, numeric)) for first in ("علبة", "سنة", "خدمة", "بنسبة")}
    for prefix in ("", "ال", "ب", "و", "وال"):
        for numeric in (True, False):
            unit = slot("5" if numeric else "wifi", prefix, numeric)
            out |= {(head(text), unit) for text in HEADS + ["كلمة", "دقيقة", "ودقيقة"]}
            out |= {(word("استنى"), head("شوية"), unit), (unit, head("علبة"), word("الناس")),
                    (("خدمة", ("kilma",), True, prefix, numeric), word("الناس"))}
            out |= {(head(text), (time, ("baːb",), True, prefix, numeric)) for text in HEADS for time in TIMES[:3]}
    for time in TIMES:
        for after in (None, slot(), slot("wifi", numeric=False), word("5"), word("الخميس"), word("خميس"),
                      word("جمعة"), word("الناس"), word("النهارده"), word("بيت"), word("الخَميس"), word("", ())):
            out |= {tuple(unit for unit in (head(text), word(time), after) if unit) for text in HEADS}
    for space in (" ", "\xa0", "\x1c", "\x85", "\u2003", "\ufeff", "\u200b"):
        out |= {(word("أ" + space + "بت"), head("علبة"), word("الناس")),
                (word("وا" + space + "كل"), head("علبة"), word("الناس")),
                (head("خد" + space + "مة"), word("الناس")), (head("علبة"), word("م" + space + "لوكة")),
                (head("علبة"), word("كس" + space + "انة")), (head("علبة"), word("كس" + space + "رين"))}
    for elative in ("أبتث", "ابتث", "وأبتث", "فابتث", "أبت", "أبتثج", "بأبتث", "وفأبتث", "إبتث", "آبتث", "أبتثة"):
        out |= {(word(elative), head(text), word("الناس")) for text in ("علبة", "خدمة")}
    for short in ("", "ب", "و", "ف", "م", "بت", "وب", "فب", "وبت", "وبتث", "فبتث", "لبتث", "ببتث", "وبتي", "بتي"):
        out |= {(head(text), word(short)) for text in HEADS}
    return out


def mixed_clauses(words, rng):
    out = set()
    heads = sorted(sandhi.PARTNERS | sandhi.TYPE_HEADS | sandhi.NUMBER_HEADS | sandhi.ADJ_HEADS)
    while len(out) < 6_000:
        units = []
        for _ in range(rng.randint(2, 7)):
            roll = rng.random()
            if roll < 0.45:
                units.append(head(rng.choice(heads), rng.choice(HEAD_IPA[:8])))
            elif roll < 0.55:
                units.append(slot(prefix=rng.choice(["", "", "ال", "ب"]), numeric=rng.random() < 0.6))
            elif roll < 0.75:
                units.append(word(rng.choice(PARTNERS + PREVIOUS[1:] + TIMES)))
            else:
                units.append(word(rng.choice(words)))
        out.add(tuple(units))
    return out


def set_words():
    out = set()
    for name in WORD_SETS + NAME_SETS:
        out |= getattr(sandhi, name)
    for name in GENDER_SETS + PRONOUN_SETS:
        out |= getattr(gender, name)
    for partners in sandhi.COLLOCATIONS.values():
        out |= partners
    return sorted(out)


def synthetic(lex, rng):
    clauses, undecided = member_clauses(lex, rng)
    listed, pool, invented = set_words(), lexicon_pool(lex, rng), invented_words(rng)
    clauses |= partner_clauses(listed + pool + invented, rng)
    clauses |= head_clauses(listed + pool + invented, rng)
    clauses |= ending_clauses() | prefix_clauses() | structural_clauses() | mixed_clauses(pool, rng)
    words = set(listed + pool + invented) | {first + text for text in listed for first in ("و", "ف")}
    return clauses, words, undecided


def as_cases(clauses):
    out = []
    for clause, after in sorted(clauses.items()):
        units = [[text, list(ipa), 1, prefix, int(numeric)] if fixed else [text, list(ipa)]
                 for text, ipa, fixed, prefix, numeric in clause]
        if any(not fixed and (prefix or numeric) for _, _, fixed, prefix, numeric in clause):
            raise SystemExit(f"a free word carries a slot's fields: {clause}")
        out.append([units, [[i, list(ipa)] for i, ipa in enumerate(after) if ipa != clause[i][1]]])
    return out


def fresh(clauses, seen, lex):
    out = {}
    for clause, expected in clauses.items():
        if answer(clause, lex) != expected:
            raise SystemExit(f"{clause} answers differently outside the pipeline")
        if clause not in seen:
            out[clause] = expected
    seen |= set(out)
    return out


def main():
    rng = random.Random(SEED)
    lex = lexicon.for_root(os.environ["ARZ_ESPEAK_ROOT"])
    seen, adjectives = set(), {}
    corpus = fresh(recorded(corpus_texts(), adjectives), seen, lex)
    sentences = fresh(recorded(lexicon_sentences(rng), adjectives), seen, lex)
    clauses, words, undecided = synthetic(lex, rng)
    made = fresh({clause: answer(clause, lex) for clause in clauses}, seen, lex)
    for text in sorted(words | set(adjectives)):
        expected = sandhi._is_adjective(text, lex)
        if adjectives.get(text, expected) != expected:
            raise SystemExit(f"_is_adjective({text}) answers differently outside the pipeline")
        adjectives[text] = expected
    sections = {"corpus": as_cases(corpus), "sentences": as_cases(sentences), "synthetic": as_cases(made)}
    counts = {name: [len(cases), sum(1 for case in cases if case[1])] for name, cases in sections.items()}
    counts["adjectives"] = [len(adjectives), sum(adjectives.values())]
    fixture = {
        "meta": {
            "seed": SEED,
            "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
            "source": "arz_frontend.sandhi, at the golden image's model revision",
            "case": "[units, changes]: a unit is [text, ipa] or, for a slot, [text, ipa, 1, prefix, numeric]; "
                    "a change is [unit index, ipa after construct_state]",
            "corpus": "every clause the pipeline gives construct_state while tiny_voca.text.phonemize reads each "
                      "golden record, its utterances and its infer.sentences pieces",
            "sentences": "the same clauses recorded while phonemizing seeded sentences of lexicon spellings",
            "synthetic": "direct calls: for every word of every set, clauses that answer differently without it; "
                         "lexicon words of every class as head, partner and word before; endings, prefixes, slots",
            "adjectives": "_is_adjective of every recorded and synthetic word",
            "counts": counts,
        },
        **sections,
        "adjectives": {"yes": sorted(text for text, answer_ in adjectives.items() if answer_),
                       "no": sorted(text for text, answer_ in adjectives.items() if not answer_)},
    }
    payload = json.dumps(fixture, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with OUTPUT.open("wb") as out:
        with gzip.GzipFile(fileobj=out, mode="wb", mtime=0, filename="") as packed:
            packed.write(payload)
    for name, members in undecided.items():
        print("undecided", name, len(members), json.dumps(members, ensure_ascii=False))
    print(json.dumps(counts), OUTPUT.stat().st_size, hashlib.sha256(OUTPUT.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
