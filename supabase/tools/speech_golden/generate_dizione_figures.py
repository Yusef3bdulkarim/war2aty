import gzip
import hashlib
import json
import random
import sys
from pathlib import Path

sys.path.insert(0, "/model/code")

from generate_prepare import WESTERN_DIGITS, golden_records
from dizione import normalize as dizione_normalize
from tiny_voca import infer
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "dizione_figures.json.gz"
SEED = 20261213
RANDOM_RUNS = 6_000
CODES = "USD EUR GBP JPY INR CHF CAD AUD CNY".split()
ZONES = dizione_normalize._ZONES.split("|")
MONTHS = dizione_normalize._MONTH_PATTERN.split("|")
SCALES = ["thousand", "million", "billion", "trillion", "bn", "k", "K", "m", "M", "b", "B"]
HALF_DAYS = ["am", "pm", "AM", "PM", "Am", "pM", "a", "p"]
ORDINAL_ENDS = ["st", "nd", "rd", "th"]
CONTEXT = sorted(
    dizione_normalize._YEAR_CONTEXT | dizione_normalize._DURATION_WORDS | dizione_normalize._RATIO_WORDS
    | dizione_normalize._PHONE_WORDS | dizione_normalize._PHONE_LINKS | dizione_normalize._PIN_WORDS
    | dizione_normalize._STRONG_WORDS | dizione_normalize._WEAK_WORDS | dizione_normalize._LINK_WORDS
    | dizione_normalize._NOT_COUNTED | {"enter", "at", "until", "till", "card"})
ARTICLES = ["a", "an", "the", "this", "that", "your", "my", "our", "their", "his", "her", "its", "A", "The"]
AFTER_AMOUNT = ["fee", "deal", "fees", "deposited", "remaining", "will", "contract", "boxes", "class", "nicely", "paid",
                "or", "glass", "people", "files", "is", "Fee", "loss"]
PLAIN = ["hello", "world", "the", "and", "model", "phone", "is", "at", "Monday", "The", "We", "price", "iPhone", "GPT",
         "Windows", "RTX", "ISO", "IN", "ON", "OK", "x", "X", "s", "S", "ft", "in", "m", "km", "kg", "rock'n'roll",
         "o'clock", "don't", "rock'n'", "a'b"]
CHAT = ["b4", "B4", "gr8", "l8r", "2day", "2moro", "2nite", "g2g", "GR8"]
GLUED = ["4x4", "1920x1080", "3x4m", "3X4", "1080p", "720i", "2160p", "999p", "5m2", "3km3", "5ft2", "90s", "1990s",
         "1900s", "2000s", "45s", "1st", "22nd", "103rd", "11th", "12st", "3x", "10x", "5ft", "11in", "5k", "5kg",
         "5m's", "5mb", "5MB", "5Mb", "60mph", "5pm", "10am", "5PM", "12am", "0am", "13pm", "5p", "5a", "5ftx",
         "12abc", "1a2b3c", "007bond", "5min", "3hrs", "5V", "5v", "5W", "5w", "5L", "5l", "5ha", "5HA", "2g", "2G",
         "5h", "5H", "100p", "1x", "1st'", "5m'", "5in's"]
LETTER_DIGITS = ["AB12", "v2", "PS5", "a1", "x5'11''", "B12", "X7K", "abc123", "Z9", "IN2"]
REFERENCE = dizione_normalize.Normalizer()
SMALL_UNITS = sorted(name for name in REFERENCE.units if name.isascii() and name.isalpha())
EXACT_UNITS = sorted(name for name in REFERENCE.exact_units if name.isascii() and name.isalpha())


def number(rng, low=1, high=6):
    length = rng.randint(low, high)
    text = "".join(rng.choice("0123456789") for _ in range(length))
    return text if rng.random() < 0.15 else text.lstrip("0") or "0"


def grouped(rng):
    head = str(rng.randint(1, 999))
    return head + "".join("," + f"{rng.randint(0, 999):03d}" for _ in range(rng.randint(1, 3)))


def clock(rng):
    shape = rng.random()
    if shape < 0.5:
        return f"{rng.randint(0, 30)}:{rng.randint(0, 59):02d}"
    if shape < 0.7:
        return f"{rng.randint(0, 30)}:{rng.randint(0, 59):02d}:{rng.randint(0, 59):02d}"
    if shape < 0.85:
        return f"{rng.randint(0, 99)}:{rng.randint(0, 99)}"
    return f"{rng.randint(1, 999)}:{grouped(rng) if rng.random() < 0.5 else rng.randint(0, 9999)}"


def decimal(rng):
    return f"{rng.randint(0, 999)} point {rng.randint(0, 99)}"


def digit_token(rng):
    pick = rng.random()
    if pick < 0.35:
        return number(rng)
    if pick < 0.5:
        return grouped(rng)
    if pick < 0.6:
        return f"{rng.randint(0, 99)},{rng.randint(0, 99):0{rng.choice([1, 2])}d}"
    if pick < 0.8:
        return clock(rng)
    if pick < 0.9:
        return decimal(rng)
    return number(rng, 7, 24)


def glued_token(rng):
    pick = rng.random()
    if pick < 0.4:
        return rng.choice(GLUED)
    if pick < 0.55:
        return number(rng, 1, 3) + rng.choice(HALF_DAYS + ORDINAL_ENDS + ["s", "x", "p", "i"])
    if pick < 0.7:
        return number(rng, 1, 4) + rng.choice(SMALL_UNITS + EXACT_UNITS + [u.upper() for u in SMALL_UNITS])
    if pick < 0.8:
        return f"{number(rng, 1, 4)}x{number(rng, 1, 4)}"
    if pick < 0.9:
        return number(rng, 1, 2) + rng.choice(["m", "km", "cm", "mm", "ft"]) + rng.choice("23")
    return rng.choice(LETTER_DIGITS + CHAT)


def word_token(rng):
    pick = rng.random()
    if pick < 0.2:
        return rng.choice(CONTEXT)
    if pick < 0.3:
        return rng.choice(MONTHS + [m.lower() for m in MONTHS])
    if pick < 0.37:
        return rng.choice(ZONES)
    if pick < 0.45:
        return rng.choice(CODES)
    if pick < 0.52:
        return rng.choice(SCALES[:5] + HALF_DAYS + ORDINAL_ENDS + ["x", "X"])
    if pick < 0.62:
        return rng.choice(SMALL_UNITS + EXACT_UNITS)
    if pick < 0.7:
        return rng.choice(ARTICLES + AFTER_AMOUNT)
    if pick < 0.78:
        return "".join(rng.choice("ABCDEFGHIJKLMNOPQRSTUVWXYZ") for _ in range(2))
    return rng.choice(PLAIN)


def random_run(rng):
    tokens = [word_token(rng) if rng.random() < 0.7 else glued_token(rng)]
    for _ in range(rng.randint(1, 7)):
        pick = rng.random()
        tokens.append(digit_token(rng) if pick < 0.4 else glued_token(rng) if pick < 0.6 else word_token(rng))
    return " ".join(tokens)


def templates(rng):
    d = lambda: digit_token(rng)
    n = lambda: number(rng, 1, 4)
    out = []
    for _ in range(40):
        code = rng.choice(CODES)
        out += [f"pay {code} {n()}", f"pay {code} {grouped(rng)}", f"pay {code} {n()}{rng.choice('kKmMbB')}",
                f"pay {code} {n()} {rng.choice(SCALES[:5])}", f"pay {code} {decimal(rng)}",
                f"{rng.choice(ARTICLES)} {code} {n()} {rng.choice(AFTER_AMOUNT)}",
                f"{rng.choice(ARTICLES)} {code} {n()}{rng.choice('kmb')} {rng.choice(AFTER_AMOUNT)}",
                f"{rng.choice(ARTICLES)} {n()} {code} {rng.choice(AFTER_AMOUNT)}",
                f"pay {n()} {code}", f"pay {grouped(rng)} {code}", f"pay {n()} {rng.randint(0, 999):03d} {code}",
                f"pay {rng.randint(1, 999)} {rng.randint(0, 999):03d} {rng.randint(0, 999):03d} {code}",
                f"pay {code} {rng.randint(0, 999)},{rng.randint(0, 99)}", f"pay {rng.randint(0, 999)},{rng.randint(0, 99)} {code}",
                f"pay {code}{n()}", f"pay {n()}{code}", f"x{code} {n()}",
                f"pay {code} {rng.randint(0, 99)},{rng.randint(0, 99):0{rng.choice([1, 2])}d} {rng.choice(SCALES)}",
                f"pay {code} {rng.randint(0, 2)},0{rng.randint(0, 2)}", f"pay {rng.randint(0, 2)},0{rng.randint(0, 2)} {code}",
                f"{rng.choice(ARTICLES)} {rng.randint(0, 99)},{rng.randint(0, 99)} {code} {rng.choice(AFTER_AMOUNT)}"]
    for _ in range(40):
        time = rng.choice([clock(rng), f"{n()}{rng.choice(HALF_DAYS)}", f"{rng.randint(0, 30)} {rng.choice(HALF_DAYS)}",
                           f"{rng.randint(0, 30)}:{rng.randint(0, 59):02d} {rng.choice(HALF_DAYS)}"])
        out += [f"at {rng.randint(0, 30)}:{rng.randint(0, 59):02d}:0{rng.randint(0, 2)}", f"enter {d()} {d()}",
                f"{rng.choice(CONTEXT)} {d()} {d()} {d()}",
                f"at {time} {rng.choice(ZONES)}", f"meet at {time}", f"{rng.choice(CONTEXT)} {time} {rng.choice(PLAIN)}",
                f"it lasted {clock(rng)}", f"x {clock(rng)} {rng.choice(['long', 'track', 'ratio', 'odds', 'apples'])}",
                f"{rng.choice(['ratio', 'aspect', 'odds', 'scale', 'at'])} {clock(rng)}", f"x {time} {rng.choice(PLAIN)}",
                f"x {rng.randint(0, 30)}{rng.choice(HALF_DAYS)} {rng.choice(['The', 'We', 'Then', 'x', 'Monday'])}"]
    for _ in range(40):
        month = rng.choice(MONTHS)
        day = rng.randint(0, 40)
        year = rng.randint(1, 2999)
        end = rng.choice(ORDINAL_ENDS + [""])
        out += [f"{month} {day}", f"{month} {day}{end} {year}", f"{month} {day} {year}", f"on {day} {month}",
                f"on {day} {month} {year}", f"{day}{rng.choice(ORDINAL_ENDS)} {month}", f"{day}{end} {month} {year:04d}",
                f"{month} {day}:{rng.randint(0, 59):02d}", f"{month.lower()} {day}", f"x {day} {month}s"]
    for _ in range(40):
        lead = rng.choice(CONTEXT + PLAIN)
        out += [f"{lead} {rng.randint(100, 999)} {rng.randint(100, 999)} {rng.randint(1000, 9999)}",
                f"{lead} 1 {rng.randint(100, 999)} {rng.randint(100, 999)} {rng.randint(1000, 9999)}",
                f"{lead} 800 {rng.randint(100, 999)} {rng.randint(1000, 9999)}",
                f"{lead} {rng.randint(0, 9999):04d} {rng.randint(0, 9999):04d} {rng.randint(0, 9999):04d}",
                f"{lead} {rng.randint(1, 999)} {rng.randint(0, 999):03d} {rng.randint(0, 999):03d}",
                f"{lead} {rng.randint(1, 99)} {rng.randint(1, 99)} {rng.randint(1, 99)}",
                f"{lead} {rng.randint(1, 999)} {rng.randint(0, 999):03d} {rng.choice(AFTER_AMOUNT + SMALL_UNITS)}",
                f"{lead} {rng.randint(1, 999)} {rng.randint(0, 999):03d} {rng.randint(0, 999):03d} people",
                f"{rng.choice(['AB', 'IN', 'GB', 'ON', 'XY'])} {rng.randint(0, 99)} {rng.randint(0, 999)} {rng.choice(['CD', 'IN', 'x', 'Z'])}",
                f"{lead} A{rng.randint(1, 9)}B {rng.randint(1, 9)}C{rng.randint(1, 9)}",
                f"{lead} {rng.randint(0, 99):02d} {rng.randint(0, 999)}"]
    for _ in range(40):
        unit = rng.choice(SMALL_UNITS + EXACT_UNITS + ["m", "ft", "in", "km"])
        out += [f"x {n()} x {n()} {unit}", f"x {n()}x{n()}{unit}", f"x {n()} x {n()}", f"x {n()}x{n()}",
                f"x {rng.randint(1, 9)}ft {rng.randint(0, 12)}in", f"x {rng.randint(1, 9)} ft {rng.randint(0, 12)} in",
                f"x {rng.randint(1, 9)}ft{rng.randint(0, 12)}in", f"x {n()} {unit}", f"x {n()}{unit}",
                f"x {rng.randint(0, 99)},{rng.randint(0, 99)} {unit}", f"x {n()} {rng.choice(['m', 'km', 'cm', 'mm', 'ft'])}{rng.choice('23')}",
                f"x {n()}{unit}'s", f"x {n()} {unit.upper()}", f"x {n()}x", f"in the {rng.choice(['90', '1990', '45', '2000'])}s",
                f"the {n()}{rng.choice(ORDINAL_ENDS)} {rng.choice(PLAIN)}", f"x {rng.choice(GLUED)} {rng.choice(CHAT)}"]
    return out


def main():
    import dizione
    normalizer = dizione.get().normalizer
    original = type(normalizer)._figures
    captured = []

    def recording(self, text):
        result = original(self, text)
        captured.append({"input": text, "output": result})
        return result

    type(normalizer)._figures = recording
    try:
        for record in golden_records():
            pieces = [utterance["text"] for utterance in record.get("utterances", [])]
            pieces += infer.sentences(infer.finished(record["text"].translate(WESTERN_DIGITS)))
            for piece in pieces:
                try:
                    frontend.phonemize(piece)
                except frontend.NothingToPronounce:
                    pass
        corpus = {case["input"]: case for case in captured}
        captured.clear()
        rng = random.Random(SEED)
        runs = templates(rng) + [random_run(rng) for _ in range(RANDOM_RUNS)]
        for run in runs:
            normalizer.rewrite(run)
    finally:
        type(normalizer)._figures = original
    extra = {case["input"]: case for case in captured if case["input"] not in corpus}
    fixture = {
        "meta": {
            "seed": SEED,
            "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
            "source": "dizione.normalize.Normalizer._figures, recorded while Normalizer.rewrite reads each run, "
                      "at the golden image's model revision",
            "corpus": "every text _figures receives while tiny_voca.text.phonemize reads each golden utterance and "
                      "each sentence of each golden text",
            "extra": "seeded runs over the alphabet an English run can hold: A-Z a-z 0-9 ' , : and the space",
        },
        "corpus": [corpus[key] for key in sorted(corpus)],
        "extra": [extra[key] for key in sorted(extra)],
    }
    body = json.dumps(fixture, ensure_ascii=False, separators=(",", ":")) + "\n"
    with open(OUTPUT, "wb") as raw, gzip.GzipFile(fileobj=raw, mode="wb", compresslevel=9, mtime=0, filename="") as packed:
        packed.write(body.encode("utf-8"))
    changed = sum(case["input"] != case["output"] for case in fixture["extra"])
    print(f"corpus={len(fixture['corpus'])} extra={len(fixture['extra'])} changed={changed} -> {OUTPUT}")


if __name__ == "__main__":
    main()
