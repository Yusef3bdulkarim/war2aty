import gzip
import hashlib
import inspect
import json
import os
import random
import sys
from pathlib import Path

if os.environ.get("PYTHONHASHSEED") != "0":
    os.execve(sys.executable, [sys.executable, *sys.argv], {**os.environ, "PYTHONHASHSEED": "0"})

sys.path.insert(0, "/model/code")

from generate_prepare import WESTERN_DIGITS, golden_records
from arz_frontend import lexicon
from tiny_voca import infer
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "lexicon.json.gz"
SEED = 20261217
LETTERS = "ءآأؤإئابةتثجحخدذرزسشصضطظعغفقكلمنهوىي"
TENSES = ["imp", "impf", "perf", None]
PERSON_SETS = [["fs"], ["ms"], ["1s"], ["3fs", "2fs"], ["2ms", "3ms"]]
PERSONS = [None, "3fs", "2fs", "1s"]
ADDRESSEES = [None, "f", "m"]
WITH_PERSON = [["3fs", None], ["2fs", "f"], [None, "f"], [None, "m"], ["3fs", "m"], ["1s", None]]
QUERIES = ["tag", "rows", "is_ambiguous", "form_rows", "default_kind", "voice_is_other", "alternative_form",
           "class_alternative", "class_base", "bases", "alternative"]


def plain(value):
    if isinstance(value, lexicon.Feature):
        return value.raw
    if isinstance(value, (list, tuple)):
        return [plain(item) for item in value]
    return value


def corpus_calls():
    calls = {}
    spreads = set()
    originals = {name: getattr(lexicon.Lexicon, name) for name in QUERIES}
    original_spread = lexicon.spread

    def recorder(name):
        original = originals[name]
        signature = inspect.signature(original)

        def recording(self, *args, **kwargs):
            bound = signature.bind(self, *args, **kwargs)
            bound.apply_defaults()
            values = list(bound.arguments.values())[1:]
            calls.setdefault(json.dumps([name, plain(values)], ensure_ascii=False), None)
            return original(self, *args, **kwargs)
        return recording

    def recording_spread(mnemonic):
        spreads.add(mnemonic)
        return original_spread(mnemonic)

    for name in QUERIES:
        setattr(lexicon.Lexicon, name, recorder(name))
    lexicon.spread = recording_spread
    try:
        for record in golden_records():
            pieces = [utterance["text"] for utterance in record.get("utterances", [])]
            pieces += infer.sentences(infer.finished(record["text"].translate(WESTERN_DIGITS)))
            for piece in pieces:
                try:
                    frontend.phonemize(piece)
                except frontend.NothingToPronounce:
                    pass
    finally:
        for name, original in originals.items():
            setattr(lexicon.Lexicon, name, original)
        lexicon.spread = original_spread
    return [json.loads(key) for key in calls], spreads


def synthetic_spellings(lex, rng):
    tags = sorted(lex.tags)
    readings = sorted(lex.readings)
    ambiguous = sorted(lex.ambiguous)
    out = set(rng.sample(readings, 3_000)) | set(rng.sample(ambiguous, 2_000)) | set(rng.sample(tags, 1_500))
    out |= lex.shadda_only
    prefixed = [w for w in tags if len(w) >= 3 and "و" + w not in lex.tags]
    out |= {"و" + w for w in rng.sample(prefixed, 400)} | {"ف" + w for w in rng.sample(prefixed, 400)}
    short = [w for w in tags if len(w) <= 3]
    out |= {"و" + w for w in rng.sample(short, 150)}
    while len(out) < 7_900:
        out.add("".join(rng.choice(LETTERS) for _ in range(rng.randint(1, 7))))
    return sorted(out)


def synthetic_calls(lex, rng, spellings):
    calls = []
    for spelling in spellings:
        calls += [[name, [spelling]] for name in ("tag", "rows", "is_ambiguous", "form_rows", "default_kind",
                                                 "voice_is_other", "bases")]
        calls += [["class_alternative", [spelling, "formI"]], ["class_alternative", [spelling, "passive"]],
                  ["class_base", [spelling, "#I"]]]
        mnemonics = [mnemonic for mnemonic, _ in lex.rows(spelling)]
        bases = [None, "x"] + mnemonics[1:3]
        for _ in range(4):
            calls.append(["alternative_form", [spelling, rng.choice(TENSES), rng.choice(PERSON_SETS),
                                               rng.choice(bases)]])
            calls.append(["alternative", [spelling, rng.choice(PERSONS), rng.choice(ADDRESSEES), rng.choice(bases)]])
        if mnemonics:
            calls.append(["alternative", [spelling, "3fs", "f", None]])
            calls.append(["alternative", [spelling, "2fs", "f", mnemonics[-1]]])
    many = [spelling for spelling in sorted(lex.readings) if len(lex.rows(spelling)) >= 3]
    for spelling in rng.sample(many, min(1_500, len(many))):
        for base in [None] + [mnemonic for mnemonic, _ in lex.rows(spelling)][:4]:
            for person, addressee in (("3fs", None), ("2fs", None), ("3fs", "f"), (None, "f")):
                calls.append(["alternative", [spelling, person, addressee, base]])
    return calls


def answer(lex, name, args):
    method = getattr(lex, name)
    if name == "alternative_form":
        return plain(method(args[0], args[1], tuple(args[2]), *args[3:]))
    return plain(method(*args))


def feature_case(raw):
    f = lexicon.Feature(raw)
    return [raw, f.lemma, f.tense, f.person, list(f.clitics), f.wa, f.neg,
            [f.with_person(person, addressee) for person, addressee in WITH_PERSON]]


def main():
    root = os.environ["ARZ_ESPEAK_ROOT"]
    lex = lexicon.for_root(root)
    if lex.source != "tree":
        raise SystemExit(f"the lexicon came from {lex.source!r}, not the tree")
    corpus, corpus_spreads = corpus_calls()
    rng = random.Random(SEED)
    extra = synthetic_calls(lex, rng, synthetic_spellings(lex, rng))
    seen = {json.dumps(call, ensure_ascii=False) for call in corpus}
    extra = [call for call in extra if json.dumps(call, ensure_ascii=False) not in seen]
    spellings = {args[0] for _, args in corpus + extra}
    features = set()
    mnemonics = set(corpus_spreads)
    for spelling in spellings:
        for mnemonic, feats in lex.rows(spelling):
            mnemonics.add(mnemonic)
            features |= {part.strip() for part in feats.split(",")}
    mnemonics |= {mnemonic.replace(".", "") for mnemonic in mnemonics}
    features |= {"", "x", "wa", "كتب", "كتب:", "كتب:wa", "كتب:wa+perf.1s+neg+obj.2ms", "كتب:adj.f(ه)(x)",
                 "كتب:pp.m(ه)", "كتب:perf.1s+dat.2fs+poss.2ms", "a:b:perf.2ms", "كتب:perf", "كتب:impf.b.2fs+neg"}
    k_stem, t_noun, t_verb = lexicon.live_word_sets(root)
    fixture = {
        "meta": {
            "seed": SEED,
            "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
            "source": "arz_frontend.lexicon.Lexicon of the fork's tree at the golden image's model revision "
                      "(source 'tree'): each query's answer",
            "corpus": "every Lexicon query and spread call made while tiny_voca.text.phonemize reads each golden "
                      "record, its utterances and its infer.sentences pieces",
            "synthetic": "seeded spellings: readings, ambiguous and tag keys, every shadda-only key, و/ف before a "
                         "key, short prefixed keys and random letters; each with every query and random arguments",
            "counts": {"corpus": len(corpus), "synthetic": len(extra), "spread": len(mnemonics),
                       "features": len(features)},
        },
        "sets": {
            "adjectives": sorted(lex.adjectives),
            "verbs": sorted(lex.verbs),
            "shadda_only": sorted(lex.shadda_only),
            "k_stem": list(k_stem),
            "t_noun": list(t_noun),
            "t_verb": list(t_verb),
            "sizes": [len(lex.readings), len(lex.ambiguous), len(lex.tags)],
        },
        "corpus": [[name, args, answer(lex, name, args)] for name, args in corpus],
        "synthetic": [[name, args, answer(lex, name, args)] for name, args in extra],
        "spread": [[m, lexicon.spread(m)] for m in sorted(mnemonics)],
        "features": [feature_case(raw) for raw in sorted(features)],
    }
    payload = json.dumps(fixture, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with OUTPUT.open("wb") as out:
        with gzip.GzipFile(fileobj=out, mode="wb", mtime=0, filename="") as packed:
            packed.write(payload)
    print(json.dumps(fixture["meta"]["counts"]), OUTPUT.stat().st_size)


main()
