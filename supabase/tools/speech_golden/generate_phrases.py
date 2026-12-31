import gzip
import hashlib
import itertools
import json
import os
import random
import sys
import time
from pathlib import Path

if os.environ.get("PYTHONHASHSEED") != "0":
    os.execve(sys.executable, [sys.executable, *sys.argv], {**os.environ, "PYTHONHASHSEED": "0"})

sys.path.insert(0, "/model/code")

import generate_clause_rules as rules
import generate_construct_state as construct
from generate_postprocess import corpus_texts
from generate_runs import mixed_sentences
from generate_voice_reading import g2p
from arz_frontend import latin, normalize
from arz_frontend.normalize import Analysis, Unit
from arz_frontend.vocab import TTS_CHARS
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "phrases.json.gz"
SEED = 20270101
STATS = {"latin_dropped": 0, "latin_transliterated": 0}
ADDRESSEES = (None, "f", "m")
HARAKAT = ["َ", "ُ", "ِ", "ْ", "ّ"]
CLITIC_ENDS = ["ها", "هم", "كم", "نا", "ني", "لي", "له", "لها", "لك", "لكم", "لهم", "لنا", "تك", "تي", "ته", "ية", "يه", "يات", "يين"]
OTHER_ENDS = ["", "ه", "ك", "ة", "ت", "ي", "ا", "هن", "نى", "هات", "كمل", "يا", "ين", "ات", "تش", "لو", "لكن", "ليا", "ونيس", "يت", "نهي", "اته"]
STEMS = ["شاف", "قابل", "بيت", "كتاب", "عرب", "", "و", "حاج", "مدرس", "ال"]
NUMERALS = ["خمس", "تلات", "ست", "مية", "خمسميه", "تسع", "عشر", "مئة"]
COUNTED = ["ايام", "أيام", "شهور", "الاف", "آلاف", "جنيه", "كتب", "دقايق"]
CUES = ["يا مريم", "يا أحمد", "إنتي فين؟", "إنت فين؟", "حضرتك", "عايزة إيه؟", "عامل إيه؟", "لو سمحتي", "كتبتِ", "كتبتَ", "النهارده", "", "email 5"]
LOAN_PREFIXES = ["", "ال", "بال", "و", "ب", "لل", "عال"]
MARKS = ["،", ".", "؟", "!", "؛", ":", "…"]
INNER = ["،", " ، ", "؟ ", ": ", "\n", " "]
IPAS = ["ʃaːfitha", "ʃˈaːfitha", "ʔaːbilithum", "ʔaːbilˈithum", "kitaːbna", "kitˈaːbna", "beːti", "beːtna", "kilma", "kilmɑ", "salaːh",
        "maktaba", "madrasitna", "ʔilbeːt", "ilbeːt", "ʔiʃʃaːriʕ", "ʔilimtiħaːn", "ilʔˈabb", "xamas", "talat", "mijja", "xumsumijja",
        "walla", "wala", "fi", "ʕala", "min", "wi", "wu", "saː", "bint", "bintna", "bˈintkbiːr", "ktbt", "ɡunajː", "muhandisiːn",
        "muhˈandisiːn", "ʔʔabb", "liʔʔabb", "aktib", "uktub", "a", "i", "aː", "b", "br", "", "beːtɑːna", "daʔaːjiʔ", "dinija", "jiʔuːl",
        "ʔajjaːm", "ʃuhuːr", "toːmbola", "telefoːn", "ħɑlɑwijjaːt", "masrijjiːn", "ˌaktib", "ʃˌaːf"]
UNSPEAKABLE = ["ɹaː", "bˈ", "ˈbab", "bˌb", "bːa", "ː", "aːː", "ˈː", "tʃə", "b-a", "ˤa", "ʔaˈ", "ˈˈa", "ˌˈa", "9", "ɡɪ", "aŋ", "θa", "X", "\t", "a\xa0b", "ˈʔa"]
SPACED = ["ʔalf bab", " bab", "bab ", "a  b", " ", "ˈ bab", "bab ːa", "kitaːb kibiːr"]
CHARACTER_BLOCKS = [(0x20, 0x0800), (0x2000, 0x2300), (0x3000, 0x3010), (0xE000, 0xE100), (0xF700, 0xF710),
                    (0xFB50, 0xFE10), (0xFE70, 0xFF70), (0x1F5F0, 0x1F650)]


def progress(step):
    print(time.strftime("%H:%M:%S"), step, file=sys.stderr, flush=True)


def calls_of(texts):
    calls = []
    for text in dict.fromkeys(texts):
        if not text.strip():
            continue
        phrases = [run for phrase, _ in frontend.split_phrases(text) for kind, run, _ in frontend.runs(phrase) if kind == "ar"]
        if phrases:
            calls.append([phrases, frontend._arabic_text(text)])
    return list({json.dumps(call, ensure_ascii=False): call for call in calls}.values())


def read(phrases, context, addressee):
    try:
        return [ipa for _, ipa in g2p().process_phrases(phrases, addressee=addressee, text=context)]
    except ValueError:
        return None


def answered(calls):
    for addressee in ADDRESSEES:
        for at in range(0, len(calls), 2_000):
            some = calls[at:at + 2_000]
            g2p()._run([phrases for phrases, _ in some], addressee, [context for _, context in some])
    cases = []
    for phrases, context in calls:
        own, feminine, masculine = (read(phrases, context, addressee) for addressee in ADDRESSEES)
        cases.append([phrases, context, own, feminine if feminine != own else 0, masculine if masculine != own else 0])
    return cases


def focused_calls(pool, rng):
    adjectives = [word for word in pool if word in g2p().lex.adjectives]
    ta = [word for word in pool if word.endswith("ة")]
    clitic = [word for word in pool if word.endswith(tuple(CLITIC_ENDS))]
    loans = sorted(latin.ARABIC_LOANS)
    kinds = [
        lambda: rng.choice(pool),
        lambda: rng.choice(ta) + " " + rng.choice(["ال", ""]) + rng.choice(pool),
        lambda: rng.choice(clitic),
        lambda: rng.choice(NUMERALS) + " " + rng.choice(COUNTED + pool[:40]),
        lambda: rng.choice(["5", "15", "2.5", "100%", "5:30", "١٢", "3 جنيه", "ب5", "ال5", "و 15", "2026/5/3"]),
        lambda: rng.choice(LOAN_PREFIXES) + rng.choice(loans),
        lambda: " ".join(rng.choice(normalize.PHRASES)),
        lambda: rng.choice(rules.WALA + rules.NOT_WALA + ["مش", "ماشفش"]) + " " + rng.choice(rules.OR_NOT + pool[:40]),
        lambda: rng.choice(["في", "على", "من", "يا", "هو", "هي", "إنت", "عشان"]) + " " + rng.choice(["ال", ""]) + rng.choice(pool),
        lambda: rng.choice(["البنت", "الولد", "إنتي", "حاجة", "كلمة"]) + " " + rng.choice(adjectives),
        lambda: rng.choice(CUES),
        lambda: rng.choice(["zoom", "و", "ف", "كتبتِ", "بيتكَ", "سيتم", "مالك الشقة", "تقولي", "بيتك", "روحتي"]),
    ]
    calls = []
    for _ in range(9_000):
        phrases = []
        for _ in range(rng.choice([1, 1, 2, 2, 3])):
            words = [rng.choice(kinds)() for _ in range(rng.randint(1, 4))]
            phrases.append("".join(word + (rng.choice(INNER) if rng.random() < 0.12 else " ") for word in words).strip())
        if rng.random() < 0.04:
            phrases.insert(rng.randint(0, len(phrases)), rng.choice(["", " ", "،", "%"]))
        draw = rng.random()
        if draw < 0.6:
            context = " ".join(phrase + rng.choice(MARKS) for phrase in phrases)
        elif draw < 0.9:
            context = rng.choice(CUES) + " ، " + " ، ".join(phrases)
        else:
            context = rng.choice([cue for cue in CUES if cue])
        calls.append([phrases, context])
    return calls


def finish_answer(clauses):
    units = [[Unit(text=text, ipa=list(ipa), fixed="f" in flags, hand="h" in flags, loan="l" in flags, numeric="n" in flags, prefix=prefix,
                   unstressed=set(unstressed)) for text, ipa, flags, prefix, unstressed in clause] for clause in clauses]
    try:
        return g2p()._finish(Analysis(clauses=units, display="", stats=STATS), "")
    except ValueError:
        return None


def random_unit(texts, ipas, rng):
    ipa = [rng.choice(ipas) for _ in range(rng.choice([0, 1, 1, 1, 1, 1, 2, 3]))]
    flags = "".join(flag for flag, odds in (("f", 0.2), ("h", 0.25), ("l", 0.2), ("n", 0.15)) if rng.random() < odds)
    unstressed = [i for i in range(len(ipa) + 1) if rng.random() < 0.15]
    return [rng.choice(texts), ipa, flags, rng.choice(["", "", "ال", "ب"]), unstressed]


def finish_clauses(pool, rng):
    ended = [stem + end for stem in STEMS for end in CLITIC_ENDS + OTHER_ENDS]
    ended += [stem + end + haraka for stem in ("شاف", "كتاب") for end in CLITIC_ENDS + OTHER_ENDS for haraka in HARAKAT]
    ended += [end[:1] + haraka + end[1:] for end in CLITIC_ENDS for haraka in HARAKAT]
    sandhi = (NUMERALS + COUNTED) * 3 + rules.WALA * 4 + rules.OR_NOT + rules.ARTICLE_TEXTS * 2 + construct.HEADS * 2 + construct.PARTNERS * 2
    texts = sandhi + ["مش", "في", "على", normalize.JOINER, "ال" + normalize.JOINER] * 4 + rng.sample(pool, 150)
    cases = [[[[text, [ipa], flags, "", []]]] for text in ended for ipa in rng.sample(IPAS, 6) for flags in ("", "h", "l")]
    cases += [[[["كلمة", [ipa], flags, "", unstressed]]] for ipa in IPAS + UNSPEAKABLE + SPACED for flags in ("", "h", "l", "hl")
              for unstressed in ([], [0])]
    cases += [[[["كلمة", ["bab", ipa], "", "", [1]]], [["بيتها", [ipa, "bab"], "", "", [0]]]] for ipa in UNSPEAKABLE + SPACED + [""]]
    spoken = [char for char in sorted(TTS_CHARS) if char != " "]
    for length in (1, 2):
        cases += [[[["كلمة", ["".join(phones)], "h", "", [0]]]] for phones in itertools.product([*spoken, "ə"], repeat=length)]
    for _ in range(3_000):
        line = "".join(rng.choice(["a", "ː", "ˈ", "ˌ", "b", "ʔ", "ɑ", " ", "e"]) for _ in range(rng.randint(3, 7)))
        cases.append([[["كلمة", [line], "h", "", [0]]]])
    for _ in range(22_000):
        chosen = IPAS + rng.sample(UNSPEAKABLE, 1) if rng.random() < 0.1 else IPAS
        cases.append([[random_unit(texts if rng.random() < 0.8 else ended, chosen, rng) for _ in range(rng.randint(1, 5))]
                      for _ in range(rng.choice([1, 1, 1, 2, 3]))])
    cases += [[], [[]], [[], []]]
    return list({json.dumps(case, ensure_ascii=False): case for case in cases}.values())


def character_calls():
    codes = [code for first, end in CHARACTER_BLOCKS for code in range(first, end)]
    return [[[chr(code), f"س{chr(code)}س", f"كتاب {chr(code)} كتاب"], f"إنتي {chr(code)}"] for code in codes]


def main():
    rng = random.Random(SEED)
    lex = g2p().lex
    if lex.source != "tree":
        raise SystemExit(f"the lexicon came from {lex.source!r}, not the tree")
    pool = construct.lexicon_pool(lex, rng)
    progress("corpus")
    groups = {"corpus": answered(calls_of(corpus_texts()))}
    progress("sentences")
    groups["sentences"] = answered(calls_of(mixed_sentences(pool, rng)))
    progress("focused")
    groups["focused"] = answered(focused_calls(pool, rng))
    progress("characters")
    groups["characters"] = answered(character_calls())
    progress("finish")
    finish = [[case, finish_answer(case)] for case in finish_clauses(pool, rng)]
    progress("write")
    counts = {name: [len(cases), sum(1 for case in cases if None in case), sum(1 for case in cases if case[3] or case[4])]
              for name, cases in groups.items()}
    counts |= {"finish": [len(finish), sum(1 for case in finish if case[1] is None)]}
    meta = {
        "seed": SEED,
        "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
        "source": "arz_frontend.pipeline.EgyptianG2P.process_phrases and _finish, at the golden image's model revision",
        "calls": "[phrases, the sentence as written, their IPA, the IPA for a feminine addressee, for a masculine one]; 0 = the same as "
                 "with the sentence's own cues, null = the reference raises",
        "finish": "[clauses of units, IPA]; unit = [text, ipa, flags (fixed, hand, loan, numeric), prefix, unstressed words]",
        "counts": counts,
    }
    payload = json.dumps({"meta": meta, **groups, "finish": finish}, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with OUTPUT.open("wb") as out:
        with gzip.GzipFile(fileobj=out, mode="wb", mtime=0, filename="") as packed:
            packed.write(payload)
    print(json.dumps(counts), OUTPUT.stat().st_size, hashlib.sha256(OUTPUT.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
