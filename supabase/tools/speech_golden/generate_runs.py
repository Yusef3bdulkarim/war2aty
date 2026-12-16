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
from arz_frontend import lexicon
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "runs.json.gz"
SEED = 20261227
TATWEEL = "ـ"
POINT, COMMA, COLON = (frontend._SEP_HOLD[mark] for mark in ".,:")
EMOJI = "\U0001F600"
CONJUNCTIONS = ["", "و", "ف"]
ARTICLES = [(conjunction + proclitic, al) for conjunction in CONJUNCTIONS for proclitic in ("", "ب", "ك", "ع")
            for al in ("ال", "لل")]
BARE_PREFIXES = [(conjunction + proclitic, "") for conjunction in CONJUNCTIONS for proclitic in "بكل"]
WRITTEN = [pre + al + TATWEEL for pre, al in ARTICLES + BARE_PREFIXES]
NOT_ARTICLES = ["ال", "لل", "بال", "ب", "ل", "ـ", "ــ", "الــ", "بــ", "وـ", "فـ", "عـ", "وعـ", "هـ", "جـ", "جالـ", "وفالـ",
                "بكالـ", "كبالـ", "عبالـ", "بعالـ", "بوالـ", "عوالـ", "ععالـ", "ببالـ", "ووالـ", "ووعالـ", "ووبـ", "بلـ", "بلـل", "لالـ", "ليـ",
                "وبكـ", "بوـ", "الـل", "الـx", "xالـ", "الـ5", "5الـ", "بـx", "xبـ", "أالـ", "ألـ", "إلـ", "آلـ", "اـ", "اللـ",
                "للـل", "لللـ", "الّـ", "بِالـ", EMOJI + "الـ", EMOJI + "بـ", "الـ" + EMOJI, "بـ" + EMOJI]
LATIN = ["a", "Z", "iPhone", "email", "don't", "a'", "a''b", "5G", "15pro", "5g5", "007bond", "5G's", "a5", "A1b2", "9x", "x"]
NOT_LATIN = ["'tis", "'", "5'", "5'a", "a_b", "é", "cafés", "aé", "éa", "x²", "a" + EMOJI, EMOJI + "a", "a+b", "@a", "a@",
             "5é", "a" + POINT + "b", "5" + POINT + "5a", "a5" + POINT + "5", "٥G", "G٥", "[", "`", "^", "a-b", "ſ", "K"]
NUMBERS = ["0", "5", "9", "15", "2" + POINT + "5", "1" + COMMA + "500", "5" + COLON + "30",
           "1" + COMMA + "500" + COMMA + "000" + POINT + "75", "1" + POINT + "2" + POINT + "3", POINT, POINT * 2, COMMA, COLON,
           POINT + "5", "5" + COLON, "1" + COLON + "2" + COLON + "3"]
NOT_NUMBERS = ["٥", "٢" + POINT + "٥", "²", "5٥", "٥5", "5%", "%5", "5" + EMOJI, EMOJI + "5", "5.5", "1,5", "5:3", "",
               "", "55", "۵"]
ARABIC = ["كتاب", "و", "ف", "ب", "ء", "ي", "ٱ", "ٱلله", "ابcd", "abجد", "5م", "م5", "كَتَب", "پم", "مپ", EMOJI + "م", "م" + EMOJI,
          "م" + POINT, "(م", "xم", "'م"]
NOT_ARABIC = ["پ", "ً", "َ", "ٰ", "٠", "ٲ", "ٰٲ", "؀", "ؠ", "؟", "،", "%", "€", "-", "+", EMOJI, "​", "‏", "﻿", "ש"]
REPRESENTATIVES = ["الـ", "بالـ", "للـ", "بـ", "email", "5G", "5", "2" + POINT + "5", "1" + COMMA + "5", "كتاب", "و", "جالـ", "؟"]
SPACES = [" ", "  ", "\t", "\n", "\r\n", "\x0b", "\x0c", "\x1c", "\x1f", "\x85", "\xa0", " ", " ", " ", "　",
          " \t "]
NOT_SPACES = ["​", "﻿", "᠎", "\x1b", "\x00"]
ENGLISH = ["meeting", "email", "app", "team", "driver", "system", "zoom", "network", "link", "report", "shop", "theme", "the",
           "job", "chat", "hour", "update", "iPhone", "Windows", "WhatsApp", "USB-C", "Node.js", "check-in", "R&D", "C++",
           "PDF", "SMS", "5G", "4K", "Ahmed", "x", "one", "use", "year", "quick", "bill", "don't"]
FIGURES = ["5", "15", "2.5", "1,500", "5:30", "11", "2026", "100%", "٢٫٥", "3.14.15"]


def mixed_sentences(pool, rng):
    spellings = [pre + al + TATWEEL for pre, al in ARTICLES + BARE_PREFIXES] + ["الـ"] * 12 + ["بالـ", "للـ", "عالـ"] * 4
    out = []
    for _ in range(2_500):
        words = []
        for _ in range(rng.randint(2, 7)):
            draw = rng.random()
            if draw < 0.4:
                words.append(rng.choice(pool))
            elif draw < 0.7:
                words.append(rng.choice(spellings) + rng.choice(["", " "]) + rng.choice(ENGLISH))
            elif draw < 0.82:
                words.append(rng.choice(ENGLISH))
            elif draw < 0.94:
                words.append(rng.choice(FIGURES))
            else:
                words.append(rng.choice(spellings) + " " + rng.choice(pool + FIGURES))
            if rng.random() < 0.15:
                words[-1] += rng.choice("،.؟!؛:")
        out.append(" ".join(words))
    for pre, al in ARTICLES + BARE_PREFIXES:
        for word in ENGLISH:
            out += [f"{pre + al + TATWEEL} {word}", f"على {pre + al + TATWEEL} {word}"]
    return out


def recorded(texts):
    phrases, articles = {}, {}
    original_runs, original_article = frontend.runs, frontend._article

    def record_runs(phrase):
        answer = original_runs(phrase)
        phrases[phrase] = answer
        return answer

    def record_article(pre, al, first_phone, phrase_initial):
        answer = original_article(pre, al, first_phone, phrase_initial)
        articles[pre, al, first_phone, phrase_initial] = answer
        return answer

    frontend.runs, frontend._article = record_runs, record_article
    try:
        for text in texts:
            try:
                frontend.phonemize(text)
            except frontend.NothingToPronounce:
                pass
    finally:
        frontend.runs, frontend._article = original_runs, original_article
    return phrases, articles


def synthetic_phrases(pool, rng):
    words = (WRITTEN + NOT_ARTICLES + LATIN + NOT_LATIN + NUMBERS + NOT_NUMBERS + ARABIC + NOT_ARABIC)
    out = {"", " ", "\t"} | set(words) | {chr(code) + TATWEEL for code in range(0x621, 0x64B)}
    for word in words:
        for other in REPRESENTATIVES:
            out |= {f"{word} {other}", f"{other} {word}", f"email {word} {other}", f"كتاب {word} {other}",
                    f"الـ {word} {other}"}
    for length in (3, 4):
        out |= {" ".join(chosen) for chosen in itertools.product(REPRESENTATIVES, repeat=length)}
    for space in SPACES + NOT_SPACES:
        for left, right in itertools.product(["email", "كتاب", "5", "الـ"], repeat=2):
            out |= {left + space + right, space + left + space + right + space}
    while len(out) < 45_000:
        out.add(" ".join(rng.choice(words if rng.random() < 0.6 else pool) for _ in range(rng.randint(5, 9))))
    return sorted(out)


def synthetic_articles():
    return list(itertools.product(sorted(set(ARTICLES + BARE_PREFIXES)), [*frontend.PHONES, "", "r͡", EMOJI], (True, False)))


def characters():
    alone, beside, spaces = {"ar": [], "en": []}, {"ar": [], "en": []}, []
    for code in itertools.chain(range(0xD800), range(0xE000, 0x20000)):
        char = chr(code)
        for found, phrase in ((alone, char), (beside, "5" + char)):
            answer = frontend.runs(phrase)
            if answer and answer != [("ar", "5", None)]:
                found[answer[0][0]].append(code)
        if len(("x" + char + "x").split()) == 2:
            spaces.append(code)
    return {"alone": alone, "beside": beside, "spaces": spaces}


def phrase_cases(phrases):
    return [[phrase, [[kind, text, *([list(article)] if article else [])] for kind, text, article in answer]]
            for phrase, answer in phrases.items()]


def article_cases(articles):
    return [[pre, al, first, int(initial), phones, flags]
            for (pre, al, first, initial), (phones, flags) in articles.items()]


def fresh(cases, seen, answer):
    out = {}
    for key, expected in cases.items():
        if answer(key) != expected:
            raise SystemExit(f"{key} gets another answer outside the pipeline")
        if key not in seen:
            out[key] = expected
    seen |= set(out)
    return out


def main():
    rng = random.Random(SEED)
    pool = lexicon_pool(lexicon.for_root(os.environ["ARZ_ESPEAK_ROOT"]), rng)
    corpus, sentences = recorded(corpus_texts()), recorded(mixed_sentences(pool, rng))
    article = lambda key: frontend._article(*key)
    made = ({phrase: frontend.runs(phrase) for phrase in synthetic_phrases(pool, rng)},
            {(*key, first, initial): article((*key, first, initial)) for key, first, initial in synthetic_articles()})
    seen_phrases, seen_articles = set(), set()
    runs, articles = {}, {}
    for name, (phrases, calls) in (("corpus", corpus), ("sentences", sentences), ("synthetic", made)):
        runs[name] = phrase_cases(fresh(phrases, seen_phrases, frontend.runs))
        articles[name] = article_cases(fresh(calls, seen_articles, article))
    counts = {"runs": {name: [len(cases), sum(1 for _, answer in cases if any(len(run) > 2 for run in answer))]
                       for name, cases in runs.items()},
              "article": {name: len(cases) for name, cases in articles.items()}}
    meta = {
        "seed": SEED,
        "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
        "source": "tiny_voca.text.runs and _article, at the golden image's model revision",
        "runs": "[phrase, [[kind, text, [prefix, al]?]]]",
        "article": "[prefix, al, first phone, phrase initial, phones, optional flags]",
        "corpus": "every call tiny_voca.text.phonemize makes on each golden record, its utterances and its "
                  "infer.sentences pieces",
        "sentences": "the same calls while phonemizing seeded sentences that mix Arabic, English, figures and الـ",
        "synthetic": "direct calls: runs around every condition, _article on its whole domain",
        "characters": "code points up to U+1FFFF that runs reads alone, that change how it reads '5' before them, "
                      "and that split a word",
        "counts": counts,
    }
    payload = json.dumps({"meta": meta, "runs": runs, "article": articles, "characters": characters()},
                         ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with OUTPUT.open("wb") as out:
        with gzip.GzipFile(fileobj=out, mode="wb", mtime=0, filename="") as packed:
            packed.write(payload)
    print(json.dumps(counts), OUTPUT.stat().st_size, hashlib.sha256(OUTPUT.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
