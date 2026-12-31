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

from generate_construct_state import as_cases, invented_words, lexicon_pool, slot, snapshot, word
from generate_postprocess import corpus_texts, lexicon_sentences
from arz_frontend import lexicon, sandhi
from arz_frontend.normalize import Unit
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "clause_rules.json.gz"
SEED = 20261226
RULES = ["numerals", "walla", "elide_article"]
VOWELS = list(sandhi.V)
EMOJI = "\U0001F600"
WALA = ["ولا", "ولّا", "وَلا", "وَلَا", "وَلَّا"]
NOT_WALA = ["ولاء", "وولا", "لا", "أولا", "ولأ", "فولا"]
OR_NOT = ["لأ", "لا", "لاء", "إيه", "ايه", "أيه"]
PREVIOUS_IPA = ["fi", "ʕala", "min", "laː", "bɑ", "bɑː", "maʔ", "", "a", "ː", "bː", "uːː", "abuˈ", "hijja", "je", "ɡo"]
ARTICLE_TEXTS = ["البيت", "ال", "اَلبيت", "الْبيت", "والبيت", "للبيت", "بالبيت", "ا", "إيه", "أل", "لا", "", "آل"]
ARTICLE_IPA = ["ʔilbeːt", "ilbeːt", "ʔiʃʃaːriʕ", "ʔessobħ", "ʔil", "ʔiss", "ʔilimtiħaːn", "ʔilʔabb", "ʔilab",
               "ʔilla", "walbeːt", "ʔalbeːt", "lilbeːt", "", "ʔi", "ʔ", "ʔʔilbeːt", "ʔiːlbeːt", "ʔilː", "ʔissːa",
               "ʔilakibtaːb", "ʔiluːsesta", "ʔi" + EMOJI * 2 + "aːb", "ʔili" + EMOJI + "aːn"]


def answer(rule, clause):
    units = [Unit(text=text, ipa=list(ipa), fixed=fixed, prefix=prefix, numeric=numeric)
             for text, ipa, fixed, prefix, numeric in clause]
    getattr(sandhi, rule)(units)
    after = snapshot(units)
    if [unit[:1] + unit[2:] for unit in after] != [unit[:1] + unit[2:] for unit in clause]:
        raise SystemExit(f"{rule} changes more than the phonemes of {clause}")
    return tuple(unit[1] for unit in after)


def recording(rule, original, clauses):
    def record(units, *placement):
        if placement not in ((), ("host",)):
            raise SystemExit(f"{rule} is called with {placement}")
        before = snapshot(units)
        original(units, *placement)
        clauses[before] = tuple(tuple(u.ipa) for u in units)
    return record


def recorded(texts):
    clauses = {rule: {} for rule in RULES}
    originals = {rule: getattr(sandhi, rule) for rule in RULES}
    for rule in RULES:
        setattr(sandhi, rule, recording(rule, originals[rule], clauses[rule]))
    try:
        for text in texts:
            try:
                frontend.phonemize(text)
            except frontend.NothingToPronounce:
                pass
    finally:
        for rule in RULES:
            setattr(sandhi, rule, originals[rule])
    return clauses


def numeral_clauses(words, rng):
    numerals, nouns, hundreds = list(sandhi._NUMERAL), list(sandhi._T_NOUNS), list(sandhi._HUNDRED_WORDS)
    short = ["", "ب", "بن", "بنت", "ال", "الب", "الناس", "اَلناس", "كَم", "كَمل", "بً", EMOJI + "ب", EMOJI + "بت", "وال"]
    out = {(), (word("خمس", ()),), (word("خمس", ()), word("أيام"))}
    for text in numerals:
        out |= {(word(text),), (word(text), word("جنيه")), (word(text), slot()), (word(text), slot("أيام"))}
        for noun in nouns:
            out |= {(word(text), word(noun)), (word("و" + text), word(noun)), (word(text), word("و" + noun)),
                    (word(text, ("wi", "baːb")), word(noun)), (word(text), word(noun, ("wi", "baːb"))),
                    (word(text, ()), word(noun)), (word(text), word(noun, ())), (slot(text), word(noun)),
                    (word(text), word("كل"), word(noun)), (word(noun), word(text)),
                    (word(text), word(rng.choice(numerals)), word(noun)),
                    (word("في"), word(text), word(noun), word(rng.choice(numerals)), word(rng.choice(nouns)))}
    for noun in sorted(sandhi.FUNCTION) + short + words:
        out.add((word("خمس"), word(noun)))
        out.add((word(rng.choice(numerals)), word(noun)))
    for noun in ("جنيه", "كتب", "اللي", "أيام"):
        out |= {(word("خَمْس"), word(noun)), (word("خمس", ("wi", "xams")), word(noun)), (slot("خمس"), word(noun)),
                (word("خمس"), word(noun, ("a", "b"))), (word("خمس"), word(noun, ())), (word("خمس"), slot(noun)),
                (word("وخمس"), word(noun)), (word("خمس"), word("خمس"), word(noun))}
    out |= {(word("تلاتةً"), word("أيّام")), (word("تلات"), word("آلافٍ")), (word("خمسمِيّة"), word("جنيه"))}
    for text in hundreds:
        for first in ("", "و", "ف", "وو", "ال", "ب", "وَ"):
            for ipa in ("xamsamijja", "wixamsamijja", "wuxamsamijja", "woxamsamijja", "waxamsamijja", "wexams", "wi", "w",
                        "", "iwixams", "ʔuwixams", "wːixams"):
                out.add((word(first + text, ipa),))
            out |= {(word(first + text), word(rng.choice(nouns + ["جنيه"]))), (slot(first + text),),
                    (word(first + text, ("wi", "xams")),), (word(first + text, ()),),
                    (word(rng.choice(numerals)), word(first + text)), (word("خمس"), word(first + text))}
    return out


def negations():
    out = []
    for middle in ("", "ا", "ي", "ح", "اي", "عر", "رف", "عرف", "عرفي", "عرفت", "كانلي", EMOJI, EMOJI + "ي", "ً", "رَ"):
        out += [first + middle + last for first in ("م", "ما", "وم", "ن", "") for last in ("ش", "يش", "شي", "س", "")]
    return [text for text in out if text]


def walla_clauses(words, rng):
    nexts = sorted(sandhi._WALA_NEXT) + OR_NOT + ["قهوة", "حاجَة", "لأَ", "وحاجة", "الناس", EMOJI]
    before = sorted(sandhi._NEG) + negations()
    out = {(), (word("ولا", ()),)}
    for text in WALA + NOT_WALA:
        out |= {(word(text),), (word(text, ("wi", "la")),), (slot(text),), (word("مش"), slot(text)),
                (word("مش"), word(text, ("wi", "la")))}
        for following in nexts:
            out |= {(word(text), word(following)), (word("شاي"), word(text), word(following)),
                    (word("مش"), word(text), word(following)), (word(text), slot(following)),
                    (word(text), word(following, ("a", "b")))}
    for text in before + words:
        out |= {(word(text), word("ولا"), word("قهوة")), (word("ولا"), word(text))}
    for text in before:
        out |= {(word(text), word("ده"), word("ولا"), word("ده")), (word("ولا"), word("ده"), word(text)),
                (slot(text), word("ولا")), (word(text, ("a", "b")), word("ولا")), (word(text), word("ولا"), word("لا")),
                (word("ده"), word("ولا"), word("ده"), word("ولا"), word(text)), (word(text, ()), word("ولا"))}
    vocabulary = before + nexts + WALA * 12 + rng.sample(words, 60)
    while len(out) < 14_000:
        out.add(tuple(slot(text) if rng.random() < 0.08 else word(text)
                      for text in rng.choices(vocabulary, k=rng.randint(2, 7))))
    return out


def article_readings(symbols, rng):
    out = set(ARTICLE_IPA)
    for first in symbols:
        for second in symbols:
            out.add(rng.choice(["ʔ", ""]) + rng.choice("ie") + first + second + "aːb")
            out.add("ʔil" + rng.choice("ie") + first + second + "aːn")
            out.add("ʔil" + rng.choice(VOWELS) + first + second)
        for glottal in ("ʔ", "", "ʕ"):
            for vowel in VOWELS + ["iː", "eː", ""]:
                out |= {glottal + vowel + first * 2 + tail for tail in ("", "a", "ˈaːb", "ː", first)}
                out |= {glottal + vowel + "l" + first + tail for tail in ("", "beːt")}
        for vowel in VOWELS:
            out |= {"ʔil" + vowel, "ʔil" + vowel + first, "ʔil" + vowel + first * 2, "ʔil" + vowel + first + "a",
                    "ʔil" + vowel + first + "ˈa"}
    return sorted(out)


def article_clauses(symbols, spoken, rng):
    out = {(), (word("البيت", "ʔilbeːt"),)}
    readings = article_readings(symbols, rng)
    for ipa in readings + spoken:
        out.add((word("في", "fi"), word("البيت", ipa)))
    for ipa in rng.sample(readings, 2_000) + ARTICLE_IPA:
        out.add((word("من", "min"), word("البيت", ipa)))
    for ending in PREVIOUS_IPA + ["b" + symbol + long for symbol in symbols for long in ("", "ː")]:
        out |= {(word("في", ending), word("البيت", ipa)) for ipa in ("ʔilbeːt", "ilbeːt", "ʔiʃʃaːriʕ", "ʔalbeːt")}
    for text in ARTICLE_TEXTS:
        for previous in ("fi", "min"):
            for ipa in ARTICLE_IPA:
                out.add((word("في", previous), word(text, ipa)))
            for prefix in ("", "ال", "و", "وال", "بال", "ل"):
                out |= {(word("في", previous), slot(text, prefix, numeric, ipa))
                        for ipa in ("ʔilwifi", "ʔissa") for numeric in (True, False)}
    for previous in ("fi", "min"):
        out |= {(word("في", previous), word("البيت", ())), (word("في", ()), word("البيت", "ʔilbeːt")),
                (word("في", ("ab", previous)), word("البيت", ("ʔilbeːt", "ʔilkibiːr"))),
                (word("في", (previous, "ab")), word("البيت", ("ʔilbeːt", "ʔilkibiːr"))),
                (word("في", (previous, "ba")), word("البيت", ("beːt", "ʔilkibiːr"))),
                (slot("5", ipa=previous), word("البيت", "ʔilbeːt")), (slot("5", ipa=previous), slot("5", "ال", ipa="ʔilbeːt"))}
    while len(out) < 45_000:
        out.add(tuple(word(rng.choice(["البيت", "البيت", "بيت"]),
                           rng.choice(readings) if rng.random() < 0.7 else rng.choice(PREVIOUS_IPA))
                      for _ in range(rng.randint(2, 5))))
    return out


def fresh(rule, clauses, seen):
    out = {}
    for clause, expected in clauses.items():
        if answer(rule, clause) != expected:
            raise SystemExit(f"{rule} answers {clause} differently outside the pipeline")
        if clause not in seen:
            out[clause] = expected
    seen |= set(out)
    return out


def main():
    rng = random.Random(SEED)
    lex = lexicon.for_root(os.environ["ARZ_ESPEAK_ROOT"])
    corpus, sentences = recorded(corpus_texts()), recorded(lexicon_sentences(rng))
    words = sorted(set(lexicon_pool(lex, rng) + invented_words(rng)))
    spoken = {ipa for clauses in (corpus, sentences) for clause in clauses["elide_article"] for unit in clause
              for ipa in unit[1]}
    symbols = sorted(set("".join(spoken)) | set("ˈˌː"))
    articles = sorted(ipa for ipa in spoken if sandhi._ARTICLE.match(ipa))
    made = {"numerals": numeral_clauses(words, rng), "walla": walla_clauses(words, rng),
            "elide_article": article_clauses(symbols, articles, rng)}
    fixture, counts = {}, {}
    for rule in RULES:
        seen = set()
        sections = {"corpus": corpus[rule], "sentences": sentences[rule],
                    "synthetic": {clause: answer(rule, clause) for clause in made[rule]}}
        fixture[rule] = {name: as_cases(fresh(rule, clauses, seen)) for name, clauses in sections.items()}
        counts[rule] = {name: [len(cases), sum(1 for case in cases if case[1])] for name, cases in fixture[rule].items()}
    meta = {
        "seed": SEED,
        "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
        "source": "arz_frontend.sandhi, at the golden image's model revision",
        "case": "[units, changes]: a unit is [text, ipa] or, for a slot, [text, ipa, 1, prefix, numeric]; "
                "a change is [unit index, ipa after the rule]",
        "corpus": "every clause the pipeline gives the rule while tiny_voca.text.phonemize reads each golden record, "
                  "its utterances and its infer.sentences pieces",
        "sentences": "the same clauses recorded while phonemizing seeded sentences of lexicon spellings",
        "synthetic": "direct calls around every condition of the rule",
        "counts": counts,
    }
    payload = json.dumps({"meta": meta, **fixture}, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with OUTPUT.open("wb") as out:
        with gzip.GzipFile(fileobj=out, mode="wb", mtime=0, filename="") as packed:
            packed.write(payload)
    print("symbols", "".join(symbols))
    print(json.dumps(counts), OUTPUT.stat().st_size, hashlib.sha256(OUTPUT.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
