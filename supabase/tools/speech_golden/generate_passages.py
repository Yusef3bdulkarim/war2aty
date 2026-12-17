import gzip
import hashlib
import json
import os
import random
import sys
import time
from pathlib import Path

if os.environ.get("PYTHONHASHSEED") != "0":
    os.execve(sys.executable, [sys.executable, *sys.argv], {**os.environ, "PYTHONHASHSEED": "0"})

sys.path.insert(0, "/model/code")

import generate_construct_state as construct
from generate_golden import UTTERANCE_LIMIT, WordTooLong, utterances
from generate_runs import mixed_sentences
from generate_voice_reading import g2p
from tiny_voca import infer
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "passages.json.gz"
SEED = 20270115
ARABIC_DIGITS = str.maketrans("0123456789", "٠١٢٣٤٥٦٧٨٩")
CUES = ["يا مريم", "يا أحمد", "إنتي فين", "إنت فين", "لو سمحتي", "عايزة إيه يا ماما", "عامل إيه يا بابا", "يا مدام هدى، اتفضلي", "كتبتِ", "كتبتَ"]
CUELESS = ["كتابك فين", "بيتك بعيد", "الفاتورة بتاعتك وصلت", "عليك 150 جنيه", "تدفع المبلغ النهارده", "روحت البنك", "ورقك جاهز", "اسمك مكتوب هنا",
           "معاك email جديد", "لازم تسدد قبل 15/3", "مالك", "شفتك امبارح", "بنكلمك من شركة الكهربا", "اتصل بيك الموظف"]
ENDS = [". ", "؟ ", "! ", "… ", ".\n", " . ", ".» ", "\n", " ", "، ", "؛ ", ": "]
CUE_WORDS = ["يا", "لو", "روحي", "اتفضلي", "مريم", "أحمد", "جاهز", "جاهزة", "إنتي", "إنت", "عايزة", "عايز"]
INSIDE_A_CUE = ["zoom", "ok.", "Sara", "email", "ـ", "a.b"]
LAST_ENDS = ["", "", ".", "؟", "!", "…", "،", ":", " 🙂", " :)", "»", ".)", " \n", "؛"]
CLAUSE_MARKS = ["،", ",", ";", ":", "—", "؛", " — ", " -"]
SILENT = ["", " ", "\n", "🙂", "...", "—", "؟؟", "你好", "你好. مرحبا", "مرحبا. 你好.", "% & @", "ـ", "ـ.", "ـ ـ. بيت", "()", "٪", "۱۲۳", "۱۲۳ جنيه", "１２", "²"]
SHORTER_PIECES = ["كلمة", "a", "،", ",", ";", ":", "—", "؛", ".", "؟", "!", "-", " ", " ", " ", "  ", "\n", "\t", "\xa0", "\x1c", " ", "﻿", "1,500", "5:30"]


def progress(step):
    print(time.strftime("%H:%M:%S"), step, file=sys.stderr, flush=True)


def spoken(text):
    try:
        return [[said["tokens"], said["stress"]] for said in utterances(text)]
    except WordTooLong:
        return None


def joined(sentences, rng):
    text = "".join(sentence + rng.choice(ENDS) for sentence in sentences[:-1]) + sentences[-1] + rng.choice(LAST_ENDS)
    return text.translate(ARABIC_DIGITS) if rng.random() < 0.4 else text


def seeded_passages(pool, rng):
    sentences = [sentence for sentence in mixed_sentences(pool, rng) if sentence.strip()]
    return [joined(rng.sample(sentences, rng.randint(1, 4)), rng) for _ in range(1_500)]


def addressed_passages(rng):
    passages = [joined([first, second], rng) for cue in CUES for other in CUELESS for first, second in ((cue, other), (other, cue))]
    for _ in range(1_200):
        sentences = [rng.choice(CUES if rng.random() < 0.35 else CUELESS) for _ in range(rng.randint(2, 5))]
        passages.append(joined(sentences, rng))
    for _ in range(1_500):
        words = rng.sample(CUE_WORDS, rng.randint(1, 3))
        words.insert(rng.randint(0, len(words)), rng.choice(INSIDE_A_CUE))
        cue = "".join(word + rng.choice([" ", " ", "، "]) for word in words).strip()
        passages.append(joined(rng.sample([cue, rng.choice(CUELESS)], 2), rng))
    return passages


def token_count(text):
    return len(frontend.phonemize(infer.finished(text)))


def words_up_to_the_limit(words):
    low, high = 1, len(words)
    while low < high:
        middle = (low + high + 1) // 2
        low, high = (middle, high) if token_count(" ".join(words[:middle])) <= UTTERANCE_LIMIT else (low, middle - 1)
    return low


def long_words(pool, rng):
    words = [rng.choice(pool) for _ in range(150)]
    for _ in range(rng.choice([0, 0, 4])):
        words[rng.randrange(len(words))] = rng.choice(["email", "٢٥٠", "15", "كتابك", "بيتك", "zoom"])
    return words


def long_passages(pool, rng):
    passages, at_the_limit, over_by_one = [], 0, 0
    for _ in range(90):
        words = long_words(pool, rng)
        most = words_up_to_the_limit(words)
        for count in (most, most + 1):
            text = " ".join(words[:count])
            size = token_count(text)
            at_the_limit += size == UTTERANCE_LIMIT
            over_by_one += size == UTTERANCE_LIMIT + 1
            passages.append(text)
    if not at_the_limit or not over_by_one:
        raise SystemExit(f"no sentence at the limit: {at_the_limit} of {UTTERANCE_LIMIT}, {over_by_one} one over")
    for _ in range(120):
        words = [word for _ in range(rng.choice([1, 2, 3])) for word in long_words(pool, rng)]
        for at in rng.sample(range(len(words) - 1), rng.choice([0, 0, 1, 2, 5])):
            words[at] += rng.choice(CLAUSE_MARKS)
        if rng.random() < 0.6:
            words.insert(rng.randrange(len(words)), rng.choice(CUES))
        parts = [" ".join(words), rng.choice(CUELESS)]
        rng.shuffle(parts)
        passages.append(joined(parts, rng))
    return passages, {"at_the_limit": at_the_limit, "one_over": over_by_one}


def unbroken(parts, rng):
    return "-".join(rng.choice(["go", "book", "a", "15", "team", "app"]) for _ in range(parts))


def unspeakable_passages(rng):
    passages = []
    for parts in (60, 120, 200, 260):
        for _ in range(5):
            word = unbroken(parts, rng)
            passages += [word, f"كتاب {word}", f"{word} كتاب", f"بيتك فين. {word}. شكرا", f"بيتك، {word}، شكرا"]
    return passages


def shorter_cases(rng):
    texts = ["".join(rng.choice(SHORTER_PIECES) for _ in range(rng.randint(0, 9))) for _ in range(6_000)]
    texts += [" ".join(["كلمة"] * count) for count in range(1, 12)]
    return [[text, infer.shorter(text)] for text in dict.fromkeys(texts)]


def main():
    rng = random.Random(SEED)
    lex = g2p().lex
    if lex.source != "tree":
        raise SystemExit(f"the lexicon came from {lex.source!r}, not the tree")
    pool = construct.lexicon_pool(lex, rng)
    progress("long")
    long, sizes = long_passages(pool, rng)
    groups = {"seeded": seeded_passages(pool, rng), "addressed": addressed_passages(rng), "long": long,
              "unspeakable": unspeakable_passages(rng), "silent": SILENT}
    passages, counts = {}, {"limit": sizes}
    for name, texts in groups.items():
        progress(name)
        answers = {text: spoken(text) for text in dict.fromkeys(texts) if text not in passages}
        passages |= answers
        counts[name] = [len(answers), sum(1 for said in answers.values() if said is None), sum(1 for said in answers.values() if said == []),
                        max((len(said) for said in answers.values() if said), default=0)]
    shorter = shorter_cases(rng)
    progress("write")
    counts["shorter"] = len(shorter)
    meta = {
        "seed": SEED,
        "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
        "utterance_limit": UTTERANCE_LIMIT,
        "source": "generate_golden.utterances (tiny_voca.infer.speak_text without synthesis) and tiny_voca.infer.shorter",
        "passages": "[text, [tokens, stress] of each utterance]; null = a single word is too long",
        "counts": "group: [passages, too long, nothing to read, most utterances]",
        "counted": counts,
    }
    payload = json.dumps({"meta": meta, "passages": [list(item) for item in passages.items()], "shorter": shorter},
                         ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with OUTPUT.open("wb") as out:
        with gzip.GzipFile(fileobj=out, mode="wb", mtime=0, filename="") as packed:
            packed.write(payload)
    print(json.dumps(counts), OUTPUT.stat().st_size, hashlib.sha256(OUTPUT.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
