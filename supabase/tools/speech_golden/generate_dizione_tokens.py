import gzip
import hashlib
import json
import random
import sys
from pathlib import Path

sys.path.insert(0, "/model/code")

from generate_dizione_figures import digit_token, glued_token, random_run as figures_run, templates as figures_templates
from generate_prepare import WESTERN_DIGITS, golden_records
from dizione import normalize as dizione_normalize
from tiny_voca import infer
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "dizione_tokens.json.gz"
SEED = 20261214
RANDOM_RUNS = 6_000
FIGURE_RUNS = 1_500
ALPHABET = frozenset("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789',: ")
REFERENCE = dizione_normalize.Normalizer()
CHAT_KEYS = sorted(key for key in REFERENCE.chat if set(key) <= ALPHABET - {" ", ",", ":"})
REPLIES = sorted(REFERENCE.replies)
ABBREVIATIONS = sorted(REFERENCE.abbreviations) + ["st", "dr"]
ROMAN = sorted(dizione_normalize._ROMAN)
CAPITALS = sorted(dizione_normalize._INITIALISMS | dizione_normalize._CAPITAL_PAIRS | dizione_normalize._CAPITAL_WORDS)
CARDINAL_AFTER = sorted(dizione_normalize._CARDINAL_AFTER)
LABELLED = sorted(dizione_normalize._LABELLED)
SOUNDS = sorted(dizione_normalize._SOUNDS)
LEADING = sorted(dizione_normalize._LEADING_APOSTROPHE)
STARTERS = sorted(dizione_normalize._SENTENCE_STARTERS)
NUMBERED = sorted(dizione_normalize._NUMBERED)
PAGE_LIKE = sorted(dizione_normalize._PAGE_LIKE)
YEAR_CONTEXT = sorted(dizione_normalize._YEAR_CONTEXT)
CAMEL = ["iOS", "macOS", "eSIM", "iPhone", "YouTube", "JavaScript", "iPadOS", "watchOS", "tvOS", "eBay", "PlayStation",
         "McDonald", "iOS's", "macOS's", "LinkedIn", "PowerPoint", "OpenAI", "ChatGPT", "GitHub", "WiFi", "iCloud",
         "NASAsat", "aBC", "abCD", "abCDe", "xYZ's", "AbcDEF", "HTMLParser", "XMLHttp", "iTunes", "pH", "mRNA", "kWh"]
STRETCHED = ["sooo", "soooo", "goood", "gooood", "cooool", "heyyy", "alll", "offf", "mmm", "mmmm", "tooo", "noooo",
             "yesss", "sooooo", "pleaseee", "buzzz", "hiii", "ohhh", "wowww", "aaa", "zzz", "sss", "Sss", "Zzzz", "SSS",
             "ZZZ", "sSs", "zzzz", "Ssss", "hmmm", "shhh", "byeee", "lolll", "okkk", "goooal", "fullll"]
HISSES = ["Ss", "ss", "Zz", "zz", "SS", "ZZ", "sZ", "Sz"]
APOSTROPHES = ["don't", "rock'n'roll", "rock 'n' roll", "dogs'", "'hello", "o'clock", "'90s", "y'all", "'n'", "''",
               "'", "it's", "James's", "James'", "'s", "a's", "A's", "I's", "i's", "X's", "OK's", "NASA's", "'em", "'Em",
               "'tis", "'twas", "'til", "'cause", "'bout", "'round", "'n", "'zzz", "'abc", "'II", "ab'cd'ef", "'x'"]
PLAIN = ["hello", "world", "the", "and", "model", "is", "at", "Monday", "The", "We", "price", "dog", "a", "A", "I",
         "i", "an", "plan", "Plan", "vitamin", "Vitamin", "grade", "Smith", "John", "Mary", "Main", "Street", "Who",
         "will", "thanks", "see", "you", "there", "value", "of", "Ehud", "Ur", "Ty", "thank", "okay", "x", "X"]
FIRST_NAMES = ["Elizabeth", "Henry", "Louis", "Pope", "John", "Super", "Rocky", "World", "Type", "Chapter", "War", "Part",
               "Book", "Level", "Phase", "Title", "Act", "Scene", "Volume", "Article", "Appendix", "Stage", "Class",
               "Section"]


def letters(rng, low=1, high=8, alphabet="abcdefghijklmnopqrstuvwxyz"):
    return "".join(rng.choice(alphabet) for _ in range(rng.randint(low, high)))


def lexicon_words(count, rng):
    lexicon = (Path("/model/phonemizer") / "lexicon.tsv").read_text(encoding="utf-8").splitlines()
    words = [line.split("\t", 1)[0] for line in lexicon if line and not line.startswith("#")]
    words = [word for word in words if set(word) <= ALPHABET - {" ", ",", ":"}]
    return rng.sample(words, count)


def cased(rng, word):
    pick = rng.random()
    if pick < 0.5:
        return word
    if pick < 0.7:
        return word[:1].upper() + word[1:]
    if pick < 0.85:
        return word.upper()
    return "".join(char.upper() if rng.random() < 0.5 else char for char in word)


def word_token(rng, vocabulary):
    pick = rng.random()
    if pick < 0.3:
        return cased(rng, rng.choice(vocabulary))
    if pick < 0.37:
        return cased(rng, rng.choice(CHAT_KEYS))
    if pick < 0.41:
        return rng.choice(REPLIES + [r.upper() for r in REPLIES])
    if pick < 0.47:
        return cased(rng, rng.choice(ABBREVIATIONS))
    if pick < 0.5:
        return rng.choice(ROMAN)
    if pick < 0.56:
        return rng.choice(CAPITALS)
    if pick < 0.6:
        return rng.choice(CAMEL)
    if pick < 0.64:
        return rng.choice(STRETCHED)
    if pick < 0.67:
        return rng.choice(HISSES + SOUNDS)
    if pick < 0.71:
        return rng.choice(APOSTROPHES)
    if pick < 0.75:
        return rng.choice(FIRST_NAMES + CARDINAL_AFTER + LABELLED)
    if pick < 0.79:
        return letters(rng, 1, 6, "ABCDEFGHIJKLMNOPQRSTUVWXYZ")
    if pick < 0.83:
        return letters(rng, 1, 3)
    if pick < 0.88:
        return rng.choice(STARTERS + NUMBERED + PAGE_LIKE + YEAR_CONTEXT)
    return rng.choice(PLAIN)


def random_run(rng, vocabulary):
    tokens = [word_token(rng, vocabulary)]
    for _ in range(rng.randint(0, 7)):
        pick = rng.random()
        if pick < 0.12:
            tokens.append(digit_token(rng))
        elif pick < 0.2:
            tokens.append(glued_token(rng))
        else:
            tokens.append(word_token(rng, vocabulary))
    return " ".join(tokens)


def templates(rng, vocabulary):
    runs = []
    for key in CHAT_KEYS:
        for variant in {key, key.upper(), key[:1].upper() + key[1:]}:
            runs += [variant, f"{variant} thanks", f"see you there {variant}", f"the value of {variant}",
                     f"i j {variant}", f"{variant} {variant}", f"Thank you {variant}"]
    for reply in REPLIES:
        for variant in (reply, reply.upper()):
            runs += [variant, f"{variant} 5", f"5 {variant}", f"{variant} B", f"B {variant} C", f"{variant}'s",
                     f"'{variant}'", f"{variant}'"]
    for roman in ROMAN:
        for before in FIRST_NAMES + ["the", "hello"]:
            runs += [f"{before} {roman}", f"{before} {roman}'s", f"{before.lower()} {roman}"]
    for before in FIRST_NAMES + ["the", "World"]:
        runs += [f"{before} I", f"{before} I am", f"{before.lower()} I"]
    for label in LABELLED + ["hello", "the"]:
        for case in (label, label[:1].upper() + label[1:]):
            runs += [f"{case} A", f"{case} A dog", f"{case} A's", f"A {case}", f"{case} a", f"{case} B is"]
    for capital in CAPITALS + [letters(rng, 2, 5, "ABCDEFGHIJKLMNOPQRSTUVWXYZ") for _ in range(200)]:
        runs += [capital, f"the {capital} is", f"{capital}'s", f"HELLO {capital} WORLD", f"WE ARE {capital}"]
    for camel in CAMEL:
        runs += [camel, f"my {camel}", f"THE {camel} IS HERE"]
    for stretched in STRETCHED:
        runs += [stretched, f"it was {stretched}", f"{stretched} good"]
    for hiss in HISSES + SOUNDS:
        runs += [hiss, f"Sh {hiss}", f"{hiss} tsk", f"the {hiss}", f"{hiss} hmm", f"'{hiss}'", f"{hiss}'", f"psst {hiss} mm"]
    for apostrophe in APOSTROPHES:
        runs += [apostrophe, f"the {apostrophe}", f"{apostrophe} is", f"hello{apostrophe}"]
    for key in ABBREVIATIONS:
        for variant in {key, key.upper(), key[:1].upper() + key[1:]}:
            runs += [variant, f"{variant} Smith", f"John {variant} Smith", f"Main {variant}", f"{variant} 5",
                     f"{variant} five", f"ref {variant} 12", f"{variant} the", f"the {variant} load", f"{variant} Who"]
    for number in ["4070", "3080", "9001", "1066", "1999", "2024", "2099", "1500", "12345678", "0123", "800", "5000",
                   "123456", "1234", "3000", "10000"]:
        for before in ["RTX", "ISO", "IN", "in", "since", "phone", "pin", "code", "order", "ref", "the", "Jan", "call",
                       "enter", "account", "GPU", "OK"]:
            runs += [f"{before} {number}", f"{before} {number} Ti", f"{before} {number} files", f"{before} {number} people"]
    for _ in range(300):
        runs.append(" ".join(cased(rng, rng.choice(vocabulary)).upper() for _ in range(rng.randint(3, 6))))
    return runs


def token_of(token):
    if isinstance(token, dizione_normalize.Punct):
        return ["p", token.mark]
    phones = [list(phone) for phone in token.phones] if token.phones is not None else None
    return ["w", token.text, token.attach, token.raw, token.spell, phones]


def main():
    import dizione
    normalizer = dizione.get().normalizer
    original = type(normalizer).tokens
    captured = []

    def recording(self, text):
        result = original(self, text)
        captured.append({"input": text, "output": [token_of(token) for token in result]})
        return result

    type(normalizer).tokens = recording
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
        vocabulary = lexicon_words(4_000, rng)
        figure_rng = random.Random(SEED + 1)
        runs = templates(rng, vocabulary) + [random_run(rng, vocabulary) for _ in range(RANDOM_RUNS)]
        runs += figures_templates(figure_rng) + [figures_run(figure_rng) for _ in range(FIGURE_RUNS)]
        for run in runs:
            normalizer.tokens(run)
    finally:
        type(normalizer).tokens = original
    extra = {case["input"]: case for case in captured if case["input"] not in corpus}
    outside = sorted({char for key in list(corpus) + list(extra) for char in key} - ALPHABET)
    if outside:
        raise SystemExit(f"runs hold characters outside the alphabet: {outside!r}")
    fixture = {
        "meta": {
            "seed": SEED,
            "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
            "source": "dizione.normalize.Normalizer.tokens of the engine's own normalizer, at the golden image's "
                      "model revision; a Word is [\"w\", text, attach, raw, spell, phones], a Punct [\"p\", mark]",
            "corpus": "every run Normalizer.tokens receives while tiny_voca.text.phonemize reads each golden "
                      "utterance and each sentence of each golden text",
            "extra": "seeded runs over the alphabet an English run can hold: A-Z a-z 0-9 ' , : and the space",
        },
        "abbreviations": {key: list(value) for key, value in sorted(normalizer.abbreviations.items())},
        "replies": sorted(normalizer.replies),
        "corpus": [corpus[key] for key in sorted(corpus)],
        "extra": [extra[key] for key in sorted(extra)],
    }
    body = json.dumps(fixture, ensure_ascii=False, separators=(",", ":")) + "\n"
    with open(OUTPUT, "wb") as raw, gzip.GzipFile(fileobj=raw, mode="wb", compresslevel=9, mtime=0, filename="") as packed:
        packed.write(body.encode("utf-8"))
    print(f"corpus={len(fixture['corpus'])} extra={len(fixture['extra'])} -> {OUTPUT}")


if __name__ == "__main__":
    main()
