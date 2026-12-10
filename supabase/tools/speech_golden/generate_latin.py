import gzip
import hashlib
import json
import random
import string
import sys
from pathlib import Path

sys.path.insert(0, "/model/code")

from arz_frontend import latin as L
from arz_frontend.normalize import _LATIN_TOKEN
from tiny_voca import infer
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "latin.json.gz"
LEXICON = Path("/model/phonemizer/lexicon.tsv")
SEED = 20261211
LEXICON_SAMPLE = 20_000
RANDOM_TOKENS = 8_000
WESTERN_DIGITS = str.maketrans("٠١٢٣٤٥٦٧٨٩", "0123456789")

EDGE_TOKENS = [
    "", "'", "&", "-", "--", "a", "A", "x2", "X-2", "e&", "E&", "AT&T", "rock'n'roll", "don’t",
    "COVID-19", "covid-19", "F-16", "F-2024", "F-12345", "MiG-29", "Wi-Fi", "WI-FI", "e-mail", "-ok-",
    "OKKK", "okkk", "Okkk", "yesss", "YESSS", "noooo", "gooood", "looool", "WWW", "AAA", "aaa", "zzz",
    "Hellooo", "sooo", "mmm", "CR7", "4G", "5g", "PS5", "ps5", "iPhone15", "x86", "MP3", "mp4", "H2O",
    "iPhone", "iPad", "eBay", "YouTube", "WhatsApp", "McDonalds", "PayPal", "LinkedIn", "iOS", "macOS",
    "JavaScript", "TikTok", "ChatGPT", "OpenAI", "GitHub", "PlayStation", "PowerPoint", "XBox", "IPhone",
    "NASA", "FIFA", "UNESCO", "OPEC", "HELLO", "GOOGLE", "STOP", "SCHOOL", "AEIOU", "BRRR", "ABC", "SQL",
    "Swvl", "swvl", "Rhythm", "rhythm", "myth", "gym", "Gym", "sky", "by", "y", "Y", "yy", "yay",
    "café", "Café", "naïve", "straße", "İstanbul", "ǅemal", "ǄEMAL", "x²", "ab²", "a-²", "①②", "ⓐbc",
    "a+b", "user.name", "محمد", "aمحمد", "١٢-ab", "ab-١٢", "𝟏𝟐-x", "x-𝟏𝟐", "KelvinK", "ﬁle",
]

EDGE_WORDS = [
    "", "e", "be", "the", "code", "line", "cute", "game", "care", "fire", "here", "pure", "cave", "page",
    "case", "axe", "jive", "quite", "rope", "tape", "hope", "joke", "make", "time", "use", "user", "music",
    "under", "up", "us", "unit", "united", "ah", "oh", "hah", "get", "give", "girl", "gift", "gear", "geek",
    "begin", "target", "tiger", "giraffe", "gym", "city", "cycle", "cell", "cat", "yes", "you", "boy",
    "toy", "happy", "fly", "slow", "show", "know", "bow", "ow", "low", "now", "water", "letter", "her",
    "nation", "vision", "nature", "eight", "though", "caught", "high", "watch", "bridge", "school",
    "shoe", "chat", "think", "phone", "ghost", "back", "queen", "what", "write", "food", "see", "sea",
    "piece", "receive", "rain", "day", "key", "boat", "toe", "coin", "toy", "sauce", "saw", "out", "blue",
    "fruit", "sing", "box", "aaa", "aeiou", "queue", "ooo", "eee", "iii", "uuu", "aaaa", "bbb", "abba",
    "Mississippi", "HELLO", "CamelCase", "o'clock", "x-ray", "123", "a1b2", "café", "naïve", "zz",
]


def golden_records():
    with gzip.open(GOLDEN, "rt", encoding="utf-8") as rows:
        next(rows)
        return [json.loads(row) for row in rows]


def corpus_tokens(records):
    seen = set()
    original = L.latin_to_ipa

    def recording(token):
        seen.add(token)
        return original(token)

    L.latin_to_ipa = recording
    try:
        for record in records:
            pieces = [utterance["text"] for utterance in record.get("utterances", [])]
            pieces += infer.sentences(infer.finished(record["text"].translate(WESTERN_DIGITS)))
            for piece in pieces:
                try:
                    frontend.phonemize(piece)
                except frontend.NothingToPronounce:
                    pass
    finally:
        L.latin_to_ipa = original
    return sorted(seen)


def lexicon_sample():
    with open(LEXICON, encoding="utf-8") as rows:
        words = sorted({row.split("\t", 1)[0] for row in rows if row.strip()})
    return sorted(random.Random(SEED).sample(words, LEXICON_SAMPLE))


def case_variants(word):
    return {word, word.lower(), word.upper(), word.capitalize(), word[:1].lower() + word[1:].upper()}


def random_token(picks):
    def segment():
        alphabet = picks.choice([string.ascii_lowercase, string.ascii_uppercase, string.ascii_letters,
                                 string.ascii_letters + string.digits, "aeiouy", "bcdfghklmnprstvwxz"])
        text = "".join(picks.choice(alphabet) for _ in range(picks.randint(1, 9)))
        if picks.random() < 0.15:
            spot = picks.randrange(len(text))
            text = text[:spot] + text[spot] * picks.randint(2, 4) + text[spot:]
        return text

    parts = [segment()]
    while picks.random() < 0.25:
        parts.append(picks.choice("'’&-") + segment())
    token = "".join(parts)
    if picks.random() < 0.05:
        token += "&"
    return token


def golden_text_tokens(records):
    return {token for record in records for token in _LATIN_TOKEN.findall(record["text"])}


def table_tokens():
    tokens = set()
    for key in list(L.LOANS) + list(L.LETTER_NAMES) + list(L.DIGIT_NAMES):
        tokens |= case_variants(key)
        tokens |= case_variants(key + key[-1] * 3)
    return tokens


def evaluate(function, inputs):
    cases, raising = [], []
    for value in inputs:
        try:
            cases.append([value, function(value)])
        except Exception as error:
            raising.append([value, type(error).__name__])
    return cases, raising


def main():
    records = golden_records()
    from_corpus = corpus_tokens(records)
    picks = random.Random(SEED)
    lexicon = lexicon_sample()
    extra = table_tokens() | golden_text_tokens(records) | set(EDGE_TOKENS)
    extra |= {random_token(picks) for _ in range(RANDOM_TOKENS)}
    for word in lexicon[::4]:
        extra |= case_variants(word)
    corpus_cases, corpus_raising = evaluate(L.latin_to_ipa, from_corpus)
    extra_cases, extra_raising = evaluate(L.latin_to_ipa, sorted(extra - set(from_corpus)))
    english_cases, english_raising = evaluate(L.english_to_ipa, sorted(set(EDGE_WORDS) | set(lexicon)))
    spell_cases, spell_raising = evaluate(L.spell, sorted(set(EDGE_TOKENS) | set(EDGE_WORDS)))
    if corpus_raising or english_raising or spell_raising:
        raise SystemExit(f"reference raised: {corpus_raising[:3]} {english_raising[:3]} {spell_raising[:3]}")
    fixture = {
        "meta": {
            "seed": SEED,
            "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
            "source": "arz_frontend.latin at the golden image's model revision",
            "corpus": "every token latin_to_ipa receives while tiny_voca.text.phonemize reads each golden "
                      "utterance and each sentence of each golden text",
        },
        "loans": list(L.LOANS.items()),
        "letter_names": list(L.LETTER_NAMES.items()),
        "digit_names": list(L.DIGIT_NAMES.items()),
        "arabic_loans": list(L.ARABIC_LOANS.items()),
        "latin_to_ipa_corpus": corpus_cases,
        "latin_to_ipa_extra": extra_cases,
        "latin_to_ipa_raising": extra_raising,
        "english_to_ipa": english_cases,
        "spell": spell_cases,
    }
    body = json.dumps(fixture, ensure_ascii=False, separators=(",", ":")) + "\n"
    with open(OUTPUT, "wb") as raw, gzip.GzipFile(fileobj=raw, mode="wb", compresslevel=9, mtime=0, filename="") as packed:
        packed.write(body.encode("utf-8"))
    counts = {key: len(value) for key, value in fixture.items() if key != "meta"}
    print(f"{counts} -> {OUTPUT}")


if __name__ == "__main__":
    main()
