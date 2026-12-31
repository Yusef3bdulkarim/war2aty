import gzip
import json
import random
import sys
from pathlib import Path

sys.path.insert(0, "/model/code")

from arz_frontend import numbers as N
from arz_frontend.normalize import ARTICLE_IPA, CLITIC_IPA

REPO_DIR = Path(__file__).resolve().parents[3]
OUTPUT = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech" / "numbers.json.gz"
SEED = 20261211


def large_numbers():
    picks = random.Random(SEED)
    edges = [10 ** k + d for k in range(3, 13) for d in (-1, 0, 1)]
    rounds = [c * 10 ** k for k in range(3, 13) for c in (2, 3, 10, 11, 100, 300, 999)]
    samples = [picks.randrange(20_001, 10 ** 13) for _ in range(3000)]
    return sorted(set(edges + rounds + samples))


def digit_strings():
    picks = random.Random(SEED + 1)
    return ["", "0", "0123456789", "0100 123 4567", "+20 100", "19777", "a1b2"] + [
        str(picks.randrange(10 ** 12)).zfill(picks.randrange(1, 15)) for _ in range(200)
    ]


def article_words():
    words = set(N.ONES) | set(N.TEENS.values()) | set(N.TENS.values()) | set(N.HUNDREDS.values())
    words |= set(N.CONSTRUCT.values()) | set(N.CONSTRUCT_HUNDREDS.values()) | set(N.HOUR.values())
    words |= set(N.ORDINALS.values()) | set(N.ORDINALS_F.values())
    words |= {"dʒiː", "tsunami", "ʃams", "ʔamar", "lamba", "zeːt", "x"}
    return sorted(words)


def decimal_parts():
    fractions = [str(n) for n in range(100)] + [str(n).zfill(2) for n in range(10)]
    fractions += ["000", "005", "050", "100", "125", "250", "500", "750", "1000", "3140", "0001", "12345", "999"]
    return ["", "0", "1", "2", "12", "100", "2024"], fractions


def main():
    integers = list(range(-100, 20_001)) + large_numbers()
    articles = sorted(set(ARTICLE_IPA.values()) | set(CLITIC_IPA.values()) | {"ʔil"})
    wholes, fractions = decimal_parts()
    fixture = {
        "meta": {"seed": SEED, "source": "arz_frontend.numbers at the golden image's model revision"},
        "cardinal": [[n, N.cardinal(n)] for n in integers],
        "construct": [[n, N.construct(n)] for n in range(0, 20_001)],
        "digits": [[s, N.digits(s)] for s in digit_strings()],
        "with_article": [[w, a, N.with_article(w, a)] for w in article_words() for a in articles],
        "clock": [[h, m, N.clock(h, m)] for h in range(0, 25) for m in range(0, 60)],
        "meridiem": [[h, pm, N.meridiem(h, pm)] for h in range(0, 25) for pm in (False, True)],
        "fraction": [[a, b, N.fraction(a, b)] for a in range(0, 41) for b in range(0, 41)],
        "decimal": [[w, f, N.decimal(w, f)] for w in wholes for f in fractions],
    }
    body = json.dumps(fixture, ensure_ascii=False, separators=(",", ":")) + "\n"
    with open(OUTPUT, "wb") as raw, gzip.GzipFile(fileobj=raw, mode="wb", compresslevel=9, mtime=0, filename="") as packed:
        packed.write(body.encode("utf-8"))
    counts = {key: len(value) for key, value in fixture.items() if key != "meta"}
    print(f"{counts} -> {OUTPUT}")


if __name__ == "__main__":
    main()
