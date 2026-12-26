import gzip
import hashlib
import itertools
import json
import os
import random
import sys
from pathlib import Path

if os.environ.get("PYTHONHASHSEED") != "0":
    os.execve(sys.executable, [sys.executable, *sys.argv], {**os.environ, "PYTHONHASHSEED": "0"})

sys.path.insert(0, "/model/code")

from generate_construct_state import lexicon_pool
from generate_postprocess import corpus_texts
from generate_runs import mixed_sentences
from arz_frontend import gender, lexicon, pipeline
from arz_frontend.normalize import Analysis, Unit
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "voice_reading.json.gz"
SEED = 20261229
STATS = {"latin_dropped": 0, "latin_transliterated": 0}
LETTERS = list("ءآأؤإئابةتثجحخدذرزسشصضطظعغـفقكلمنهوىيپچڤگ")
HARAKAT = [chr(code) for code in range(0x64B, 0x653)]
PREFIXES = ["", "و", "ف", "ب", "ك", "ل", "ع", "ه"]
ARTICLES = ["", "ال", "لل", "ل", "ا"]
IMPERFECT = lexicon.P3MS | lexicon.P23 | lexicon.P1S | lexicon.PPL
LETTER_NAMES = ["ʔˈalif", "alif", "ˈalif", "ʔalif", "ʔilʔˈalif", "ʔilˈalif", "lalif", "mɑʔsˤˈuːrɑ", "mamdˈuːda", "mɑrbˈuːtˤɑ",
                "mɑrbˈuːtɑ", "ʔˈalif mɑʔsˤˈuːrɑ", "ʔiltˈaːʔ mɑrbˈuːtˤɑ", "ʔˈalif mamdˈuːda", "bˈa ʔˈalif", "xmɑrbˈuːtˤɑx"]
NEAR_LETTER_NAMES = ["xˈalif", "xalif", "ʔˈalifa", "ʔˌalif", "mɑʔsˈuːrɑ", "mamdˈuda", "mɑrbˈuːtˤa", "mɑrbˈutˤɑ", "ʔˈʔalif", "ʔalˈif"]
READINGS = ["kitˈaːb", "kitaːb", "kˌitaːb", "fˈɑːdˤe", "fˈɑːde", "fe", "fˈeː", "ˈe", "jˈeb", "", "ˈ", "ˤ", ".", "ː", "(en)", "(en)bat",
            "lˈetə", "lˈet6", "b(arz)aˈt", "bʰat", "batʃ", "gat", "ɡat", "waɪ", "b.ˈat", "wˈi maʕˈaːna", "wi maʕˈaːna", "maʕˈaːna wi",
            "lˈetə ktˈaːb", "lˈetə wi", "ʔˈalif", "bˈaːt ʔˈalif", "bˈaːt fe", "(en) ", " bˈat  bˈit ", "ɾˈa wi", "pˈa vˈu qˈo ʒˈɑ"]
ARTICLE_IPA = ["il", "el", "ʔil", "ʔel", "wil", "wol", "wul", "wal", "wel", "fil", "fal", "ful", "bil", "bal", "kal", "kil", "lil", "lal",
               "ʔal", "ʔʔil", "xil", "ʔilil", "ʔi", "l", "ʔwil"]
AFTER_ARTICLE = ["ˈawwil", "awwil", "iktˈaːb", "uxt", "eːh", "oːdˤa", "ɑrd", "ʔˈawwil", "bˈeːt", "", "lˈah"]
ARTICLE_TEXTS = ["الأول", "الإيد", "الآخر", "للأول", "للإيد", "والأول", "فالأول", "بالأول", "كالأول", "وللأول", "لالأول", "عالأول", "الاول",
                 "الؤل", "الئل", "الءل", "الَأول", "أول", "االأول", "هوالأول", "لأول", "الأ", "ووالأول", "لللأول", "والبأول", "الأولي"]
FUTURE_IPA = ["jitˈimm", "titˈimm", "nitˈimm", "jetˈimm", "jatˈimm", "ʔaktˈib", "ʔˈiktib", "bitˈimm", "ji", "j", "ʔ", "jiʔˈuːl", "jʔˈuːl",
              "tiʔˈaʔʔim", "ʔaʔˈuːl", "jiʔʔˈa", "jiʔˈaʔ", "jiʔaʔˈaʔ", "jiʔˈaʔʔaʔ", "ʔiʔʔa", "titjˈim", "xjˈi", "jitˈimm bˈat", "jitˈimmə", "",
              "jˈitimm", "ʔˈalif", "jitfˈe", "nˈe"]
FUTURE_HOSTS = ["يتم", "تتم", "نعمل", "أعمل", "يقوم", "يقول", "يقلق", "يقرأ", "تقرأ", "أقوم", "أقول", "يتأثر", "يتوقف", "يناقش", "يقلقني",
                "يلاقي", "نأكل", "يسأل", "تسأل", "يبدأ", "يقرر", "تقولي", "يلتقي", "تلتقي", "يجري", "يتعين", "يؤكد", "يهنئ", "يتحقق", "سأل",
                "لعب", "يا", "يتت", "تاب", "قوم", "يقأ", "أق", "أأق", "يءق", "يآق", "يإق", "يؤق", "يئق"]


class ReadingDone(Exception):
    pass


def g2p():
    reader = frontend._get_g2p()
    if reader.latin != "translit":
        raise SystemExit(f"tiny-voca reads Latin with {reader.latin!r}")
    return reader


def word_answer(unit):
    return [list(unit.ipa), sorted(unit.unstressed)]


def recorded(texts, voice):
    reader, words, slots = g2p(), {}, {}
    run, raw, prepare, context = reader._run, reader._raw, reader._prepare, reader._context
    reading = [False]

    def recording_run(*args, **kwargs):
        reading[0] = True
        return run(*args, **kwargs)

    def recording_raw(asked):
        said = raw(asked)
        if reading[0]:
            voice.update(zip(asked, said))
        return said

    def recording_prepare(analysis):
        units = [unit for clause in analysis.clauses for unit in clause]
        before = [list(unit.ipa) for unit in units]
        prepare(analysis)
        for unit, ipa in zip(units, before):
            if unit.fixed:
                if "" in ipa:
                    raise SystemExit(f"a slot of {unit.display!r} has an empty word")
                slots[json.dumps([unit.numeric, ipa], ensure_ascii=False)] = word_answer(unit)
            elif words.setdefault(unit.text, word_answer(unit)) != word_answer(unit):
                raise SystemExit(f"{unit.text!r} has two readings")

    def recording_context(*args):
        reading[0] = False
        return context(*args)

    reader._run, reader._raw, reader._prepare, reader._context = recording_run, recording_raw, recording_prepare, recording_context
    try:
        for text in texts:
            try:
                frontend.phonemize(text)
            except frontend.NothingToPronounce:
                pass
    finally:
        for name in ("_run", "_raw", "_prepare", "_context"):
            delattr(reader, name)
    return ([[text, *answer] for text, answer in sorted(words.items())],
            [[*json.loads(slot), *answer] for slot, answer in sorted(slots.items())])


def read_units(units, say):
    reader, analyse = g2p(), pipeline.analyse

    def stop(*_):
        raise ReadingDone

    pipeline.analyse = lambda *_: Analysis(clauses=[units], display="", stats=STATS)
    reader._raw, reader._context = say, stop
    try:
        reader._run([["."]], "m")
    except ReadingDone:
        return units
    finally:
        pipeline.analyse = analyse
        del reader._raw, reader._context
    raise SystemExit("the pipeline no longer reads its units before _context")


def said_by_voice(texts, voice):
    raw = g2p()._raw

    def say(asked):
        said = raw(asked)
        voice.update(zip(asked, said))
        return said

    units = read_units([Unit(text=text) for text in texts], say)
    return [[unit.text, *word_answer(unit)] for unit in units]


def said_as(text, choose):
    said = {}

    def say(asked):
        return [said.setdefault(spelling, " ".join(choose(spelling).split())) for spelling in asked]

    unit, = read_units([Unit(text=text)], say)
    return [text, said, *word_answer(unit)]


def voiced_words(lex, pool, rng):
    spellings = sorted(set(lex.tags) | set(lex.ambiguous) | set(lex.readings))
    hosts = [w for w in spellings if w[:1] in "يتنأ" and lex.tag(w) & IMPERFECT]
    out = set(pool) | {"س" + host for host in pipeline._MSA_HOSTS} | {"س" + host for host in rng.sample(hosts, min(4_000, len(hosts)))}
    out |= {w for w in spellings if pipeline._FUTURE.match(w)} | {letter + host for letter in LETTERS for host in ("يتم", "يقوم")}
    out |= {"س" + w for w in rng.sample(spellings, 2_000)}
    out |= {first + second for first, second in itertools.product(LETTERS, repeat=2)} | set(LETTERS)
    for pre, al, letter in itertools.product(PREFIXES, ARTICLES, LETTERS):
        out |= {pre + al + letter, pre + al + "ا" + letter, pre + al + letter + "ى", pre + al + letter + "ة", pre + al + "ا" + letter + "ة"}
    hamzated = [w for w in spellings if w[:1] in "أإآا"]
    for w in rng.sample(hamzated, 500):
        out |= {pre + al + w for pre, al in itertools.product(PREFIXES[:5], ARTICLES[1:3])}
    marked = rng.sample([w for w in spellings if w[-1:] in "كت"], 250) + rng.sample([w for w in spellings if w[-1:] not in "كت"], 60)
    for w in marked + rng.sample(pool, 200):
        middle = rng.randint(1, len(w))
        out |= {w + mark for mark in HARAKAT}
        out |= {w[:middle] + rng.choice(HARAKAT) + w[middle:], w[:middle] + rng.choice(HARAKAT) + w[middle:] + rng.choice(HARAKAT)}
    for host in rng.sample(sorted(pipeline._MSA_HOSTS), 60) + rng.sample(hosts, 120):
        middle = rng.randint(0, len(host))
        out |= {"س" + host[:middle] + rng.choice(HARAKAT) + host[middle:], "س" + host + rng.choice(HARAKAT)}
    return sorted(out)


def invented_ipa(spelling):
    return "bˈa" + "".join("bdfkmns"[ord(letter) % 7] + "i" for letter in spelling)


def made_up_readings(pool, rng):
    cases = []
    spelled = ["ا", "او", "الا", "الى", "الة", "اة", "ى", "ة", "وى", "باة", "واى", "كلاة", "للاى", "فالاة", "عا", "هاة", "بت", "بتة", "بتى",
               "لا", "كا", "سيتم", "سيا", "كتِ", "اتِ", "اَلى", "الاا", "وا", "ااة", "مى", "ووا", "لال", "اب"]
    for text in spelled:
        for name in LETTER_NAMES + NEAR_LETTER_NAMES:
            cases.append((text, lambda spelling, name=name, text=text: name if spelling == text else invented_ipa(spelling)))
            cases.append((text, lambda spelling, name=name: name))
        for _ in range(60):
            cases.append((text, lambda spelling: rng.choice(LETTER_NAMES if rng.random() < 0.65 else NEAR_LETTER_NAMES + READINGS)))
    for text, opening, tail in itertools.product(ARTICLE_TEXTS, ARTICLE_IPA, AFTER_ARTICLE):
        cases.append((text, lambda spelling, ipa=opening + tail: ipa))
    for host, ipa in itertools.product(FUTURE_HOSTS, FUTURE_IPA):
        for text in ("س" + host, "سَ" + host, "س" + host + "ِ"):
            cases.append((text, lambda spelling, ipa=ipa: ipa))
    endings = ["في", "فيِ", "فيُّ", "فى", "فيه", "فِي", "ي", "يي", "قاضي", "القاضي", "الأولي", "إن شاء الله", "كل سنة", "على فيً", "يفي ف", "فيـ"]
    for text, ipa in itertools.product(endings + ["كتاب", "بيت", "بتكِ", "بتتُ"], READINGS + ["fˈe", "fˈee", "fee bˈa", "feb", "fˈeːe", "fˈɛ"]):
        cases.append((text, lambda spelling, ipa=ipa: ipa))
    for _ in range(6_000):
        line = " ".join(rng.choice(READINGS + LETTER_NAMES + FUTURE_IPA) for _ in range(rng.choice([0, 1, 1, 1, 1, 2, 3])))
        cases.append((rng.choice(pool + ARTICLE_TEXTS + endings), lambda spelling, line=line: line))
    return [said_as(text, choose) for text, choose in cases]


def made_up_slots(rng):
    words = ["wi", "wu", "wˈi", "w(en)i", "wiː", "wa", "wii", "xˈamsa", "xɑmsɑ", "wiʔarbaʕiːn", "ə", "ˤ", "fe", "kitaːb", "gat", "alif"]
    out = []
    for numeric in (True, False):
        chosen = [[], *([word] for word in words), *(list(pair) for pair in itertools.product(words, repeat=2))]
        chosen += [[rng.choice(words) for _ in range(rng.randint(3, 6))] for _ in range(200)]
        for ipa in chosen:
            unit, = read_units([Unit(text="فيالأ", fixed=True, numeric=numeric, ipa=list(ipa))], lambda asked: [])
            out.append([numeric, ipa, *word_answer(unit)])
    return out


def characters():
    shapes = {
        "phones": lambda char: bool(said_as("كل", lambda _: f"b{char}a")[2]),
        "unstressed": lambda char: said_as("كل", lambda _: f"b{char}a")[3] == [0],
        "final_ya": lambda char: said_as(f"في{char}", lambda _: "fˈe")[2] == ["fi"],
        "suffix_haraka": lambda char: list(said_as(f"بَك{char}", lambda _: "bak")[1]) == ["بك"],
        "article_host": lambda char: said_as(f"ال{char}ل", lambda _: "ilal")[2] == ["ilʔal"],
        "article_prefix": lambda char: said_as(f"{char}الأ", lambda _: "ilal")[2] == ["ilʔal"],
    }
    codes = [code for code in range(0x20000) if chr(code) != "\n" and not 0xD800 <= code < 0xE000]
    return {name: [code for code in codes if holds(chr(code))] for name, holds in shapes.items()}


def main():
    rng = random.Random(SEED)
    lex = g2p().lex
    if lex.source != "tree":
        raise SystemExit(f"the lexicon came from {lex.source!r}, not the tree")
    pool = lexicon_pool(lex, rng)
    voice = {}
    corpus, corpus_slots = recorded(corpus_texts(), voice)
    sentences, sentence_slots = recorded(mixed_sentences(pool, rng), voice)
    words = said_by_voice(voiced_words(lex, pool, rng), voice)
    made_up = made_up_readings(pool, rng)
    slots = made_up_slots(rng)
    future = lambda cases: sum(1 for case in cases if pipeline._msa_future(gender._bare(case[0]), lex))
    counts = {"corpus": [len(corpus), future(corpus)], "corpus_slots": len(corpus_slots), "sentences": len(sentences),
              "sentence_slots": len(sentence_slots), "words": [len(words), future(words)], "made_up": len(made_up), "slots": len(slots),
              "voice": len(voice)}
    meta = {
        "seed": SEED,
        "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
        "source": "arz_frontend.pipeline, every unit after EgyptianG2P._prepare, at the golden image's model revision",
        "voice": "what espeak's arz voice says for every spelling it was asked before _context",
        "corpus, sentences, words": "[text, ipa, unstressed word indices], read by the voice",
        "made_up": "[text, readings by spelling asked, ipa, unstressed], with made-up readings",
        "slots": "[numeric, ipa before, ipa after, unstressed]",
        "characters": "code points up to U+1FFFF, without the newline no word holds, by what they change",
        "counts": counts,
    }
    payload = json.dumps({"meta": meta, "voice": dict(sorted(voice.items())), "corpus": corpus, "sentences": sentences, "words": words,
                          "made_up": made_up, "slots": corpus_slots + sentence_slots + slots, "characters": characters()},
                         ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with OUTPUT.open("wb") as out:
        with gzip.GzipFile(fileobj=out, mode="wb", mtime=0, filename="") as packed:
            packed.write(payload)
    print(json.dumps(counts), OUTPUT.stat().st_size, hashlib.sha256(OUTPUT.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
