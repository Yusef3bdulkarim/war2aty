import gzip
import hashlib
import json
import random
import sys
from pathlib import Path

sys.path.insert(0, "/model/code")

from arz_frontend import latin as L
from arz_frontend import normalize as NZ
from arz_frontend import pipeline
from arz_frontend.variants import VARIANTS
from generate_prepare import EDGE_TEXTS, FRAGMENTS, WESTERN_DIGITS, golden_records, table_texts
from tiny_voca import infer
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "analyse.json.gz"
SEED = 20261211
RANDOM_TEXTS = 6_000
UNIT_FIELDS = ["text", "fixed", "ipa", "prefix", "hand", "numeric", "display", "raw", "future", "li_host",
               "noun_of", "loan", "unstressed"]
SHADDA_FATHA = "َّ"
NUMBER_TEXTS = ["5", "12", "2024", "3.5", "1,000", "5%", "0100 123 4567", "19999", "1st", "5 جنيه", "10 ج.م",
                "ال5", "بال5", "WiFi", "iPhone", "OK", "", "1½", "٣", "9:30", "30°C", "5k"]
CONTEXT_WORDS = ["قال", "كده", "محمد", "الفاتورة", "بتاعك", "و", "ب", "ال", "،", ".", "؟", ":", "..."]


def unit_entry(unit):
    values = {name: getattr(unit, name) for name in UNIT_FIELDS}
    values["ipa"] = list(values["ipa"])
    values["unstressed"] = sorted(values["unstressed"])
    return [values[name] for name in UNIT_FIELDS]


def analysis_entry(text, analysis):
    return {"input": text, "clauses": [[unit_entry(unit) for unit in clause] for clause in analysis.clauses],
            "display": analysis.display, "stats": analysis.stats}


def corpus_cases(records):
    seen = {}
    original = pipeline.analyse

    def recording(text, latin="translit"):
        if latin != "translit":
            raise SystemExit(f"the corpus used latin={latin!r}")
        result = original(text, latin)
        entry = analysis_entry(text, result)
        if seen.setdefault(text, entry) != entry:
            raise SystemExit("analyse gave two answers for one text")
        return result

    pipeline.analyse = recording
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
        pipeline.analyse = original
    return [seen[text] for text in sorted(seen)]


def marked(word):
    return word[:1] + SHADDA_FATHA + word[1:] if word else word


def loan_texts():
    texts = []
    for key in L.ARABIC_LOANS:
        words = key.split()
        texts += [key, f"قال {key} كده", f"{marked(words[0])} {' '.join(words[1:])}".strip(), f"{key}، {key}"]
        for prefix in NZ._LOAN_PREFIXES:
            glued = prefix + key
            texts += [glued, f"{glued} بتاعك", f"{prefix} {key}"]
        if len(words) == 2:
            texts += [f"{words[0]} كده {words[1]}", f"{words[0]}، {words[1]}", f"{words[0]}{words[1]}"]
    return texts


def phrase_texts():
    texts = []
    for phrase in NZ.PHRASES:
        joined = " ".join(phrase)
        texts += [joined, f"قال {joined} كده", f"{joined}، {joined}", " ".join(marked(w) for w in phrase),
                  " ".join(phrase[:-1]), f"{' '.join(phrase[:-1])} محمد", f"{' '.join(phrase[:-1])}، {phrase[-1]}",
                  f"و{joined}", f"{joined}{phrase[-1]}"]
    return texts


def variant_texts():
    texts = []
    for key in VARIANTS:
        texts += [key, f"قال {key} كده", marked(key), f"{key}،{key}", f"ال{key}"]
    return texts


def clitic_texts():
    texts = []
    for clitic in list(NZ.CLITIC_IPA) + list(NZ.ARTICLE_IPA):
        for number in NUMBER_TEXTS:
            texts += [f"{clitic} {number}", f"{clitic}{number}", f"{clitic}ِ {number} كده",
                      f"قال {clitic} {number} {clitic} {number}"]
    return texts


def random_text(picks, pool):
    separators = ["", " ", " ", " ", "  ", "\t", "\n", " "]
    return "".join(picks.choice(pool) + picks.choice(separators) for _ in range(picks.randint(1, 10)))


def evaluate(text):
    try:
        return analysis_entry(text, NZ.analyse(text))
    except Exception as error:
        return {"input": text, "raises": type(error).__name__}


def main():
    records = golden_records()
    from_corpus = corpus_cases(records)
    corpus_inputs = {case["input"] for case in from_corpus}
    picks = random.Random(SEED)
    pool = (FRAGMENTS + NUMBER_TEXTS + CONTEXT_WORDS + list(NZ._LOAN_PREFIXES)
            + picks.sample(sorted(L.ARABIC_LOANS), 200) + picks.sample(sorted(VARIANTS), 200)
            + [" ".join(phrase) for phrase in NZ.PHRASES] + [w for phrase in NZ.PHRASES for w in phrase])
    extra = set(EDGE_TEXTS) | set(table_texts()) | set(FRAGMENTS)
    extra |= set(loan_texts()) | set(phrase_texts()) | set(variant_texts()) | set(clitic_texts())
    extra |= {record["text"].translate(WESTERN_DIGITS) for record in records}
    extra |= {random_text(picks, pool) for _ in range(RANDOM_TEXTS)}
    extra_cases = [evaluate(text) for text in sorted(extra - corpus_inputs)]
    fixture = {
        "meta": {
            "seed": SEED,
            "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
            "source": "arz_frontend.normalize.analyse at the golden image's model revision, latin='translit'",
            "corpus": "every text pipeline._run hands analyse while tiny_voca.text.phonemize reads each golden "
                      "utterance and each sentence of each golden text, recorded before the pipeline touches "
                      "the units",
            "unit_fields": UNIT_FIELDS,
        },
        "variants": VARIANTS,
        "phrases": [list(phrase) for phrase in NZ.PHRASES],
        "corpus": from_corpus,
        "extra": extra_cases,
    }
    body = json.dumps(fixture, ensure_ascii=False, separators=(",", ":")) + "\n"
    with open(OUTPUT, "wb") as raw, gzip.GzipFile(fileobj=raw, mode="wb", compresslevel=9, mtime=0, filename="") as packed:
        packed.write(body.encode("utf-8"))
    raising = sum("raises" in case for case in extra_cases)
    print(f"corpus={len(from_corpus)} extra={len(extra_cases)} raising={raising} -> {OUTPUT}")


if __name__ == "__main__":
    main()
