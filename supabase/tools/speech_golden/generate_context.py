import gzip
import hashlib
import itertools
import json
import os
import random
import re
import sys
from pathlib import Path

if os.environ.get("PYTHONHASHSEED") != "0":
    os.execve(sys.executable, [sys.executable, *sys.argv], {**os.environ, "PYTHONHASHSEED": "0"})

sys.path.insert(0, "/model/code")

import generate_plan as plans
import generate_plan_person as person
from generate_construct_state import invented_words, lexicon_pool
from generate_runs import mixed_sentences
from generate_voice_reading import g2p, read_units
from arz_frontend import gender, homographs, lexicon, pipeline, sandhi
from arz_frontend.normalize import Analysis, Unit

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "context.json.gz"
SEED = 20261230
STATS = {"latin_dropped": 0, "latin_transliterated": 0}
ADDRESSEES = ("f", "m")
FATHA, KASRA = chr(0x64E), chr(0x650)
HARAKAT = [chr(code) for code in range(0x64B, 0x653)]
MALIK = ["مالك", "ومالك", "فمالك", "مالكش", "بمالك", "ومالكش", "المالك", "مالكة", "مالكي"]
MALIK_IPA = ["maːlik", "maːlikʃ", "wimaːlik", "wimaːlikʃ", "maːlak", "maːliki", "maːlikʃi", "malik", "ʔilmaːlik", "maːlikmaːlik"]
MALIK_NEXT = ["", "الشقة", "ال", "الأرض", "يا", "زعلان", "بالشقة", "ده", "البيت"]
LI_WORDS = ["تقولي", "قولي", "تشيلي", "شيلي", "بتقولي", "يقولي", "اعملي", "تعملي", "هتعملي", "بالي", "عالي", "مالي", "تيلي", "ليلي",
            "تقوليلي", "كلي", "تكلي", "ماتقولي", "وتقولي", "فقولي", "اتصلي", "تتصلي", "رجلي", "أكلي", "ابعتلي", "قالي", "تسألي"]
LI_IPA = ["tiʔuːli", "ʔuːli", "tiʃiːli", "jiʕmaːli", "tɑːli", "tiʕmili", "tiʔeːli", "tiʔoːli", "tiʔuːlik", "tiʔuːlji", "uːli"]
PLAIN_WORDS = ["يا", "البنت", "دلوقتي", "بسرعة", "كتاب", "هو", "الباب", "مش", "كويس", "أنا", "و", "لو", "سمحت"]


def units_of(clauses):
    return [[Unit(text=text, ipa=list(ipa), fixed=fixed) for text, ipa, fixed in clause] for clause in clauses]


def plain_job(job, index):
    target = job["t"]
    asks = "lexeme" if job.get("cls") else "form" if job.get("form") else "person"
    if job["host"] is not None:
        raise SystemExit("a job has a host before _resolve")
    return [index[id(job["u"])], job["w"], target.person, target.inti, target.form, target.form1, asks, job["mn"],
            bool(job["k"]), job.get("k_done", False)]


def answer(clauses, addressee):
    units = units_of(clauses)
    jobs = g2p()._context([Analysis(clauses=units, display="", stats=STATS)], addressee)
    flat = [unit for clause in units for unit in clause]
    before = [ipa for clause in clauses for _, ipa, _ in clause]
    index = {id(unit): k for k, unit in enumerate(flat)}
    return [[[k, unit.ipa[0]] for k, unit in enumerate(flat) if unit.ipa != before[k]],
            [[k, unit.li_host] for k, unit in enumerate(flat) if unit.li_host],
            [[k, unit.noun_of] for k, unit in enumerate(flat) if unit.noun_of],
            [plain_job(job, index) for job in jobs]]


def recorded(texts, lex):
    reader, calls = g2p(), {}
    context = reader._context

    def recording(group, addressee):
        clauses = [[[unit.text, list(unit.ipa), unit.fixed] for unit in clause] for analysis in group for clause in analysis.clauses]
        calls.setdefault(json.dumps(clauses, ensure_ascii=False), None)
        return context(group, addressee)

    reader._context = recording
    try:
        plan_calls = person.record_calls(texts, lex)
    finally:
        del reader._context
    return [json.loads(call) for call in calls], plan_calls


def by_class(words, classes, size, rng):
    groups = {}
    for word in words:
        for key in classes(word):
            groups.setdefault(str(key), []).append(word)
    out = set()
    for key in sorted(groups):
        out |= set(rng.sample(groups[key], min(size, len(groups[key]))))
    return sorted(out)


def ending_of(word):
    return "كش" if word.endswith("كش") else word[-1:] if word[-1:] in "كشيت" else ""


def possession_classes(lex):
    def classes(word):
        rows = lex.form_rows(word)
        owners = [{c for f in fl if f.tense == "noun" for c in f.clitics if c.startswith("poss.")} for _, fl in rows]
        mixed = any({c for f in fl for c in f.clitics if c.startswith("poss.")} and not own for (_, fl), own in zip(rows, owners))
        owned = [own for own in owners if own]
        second = tuple(any(want in own for own in owned) for want in ("poss.2ms", "poss.2fs"))
        bare_noun = any(f.tense == "noun" and not f.clitics for _, fl in rows for f in fl)
        return [(lex.is_ambiguous(word), lex.default_kind(word), min(len(owned), 2), second, word in lex.shadda_only, ending_of(word)),
                (mixed, bool(owned), bare_noun),
                ("rows of one owner", max((sum(want in own for own in owned) for want in ("poss.2ms", "poss.2fs")), default=0))]
    return classes


def form_classes(lex):
    def classes(word):
        rows = lex.form_rows(word)
        has = lambda tense, person_: any(f.tense == tense and f.person == person_ for _, fl in rows for f in fl)
        told = tuple(lex.alternative_form(word, tense, (who,)) is not None for tense, who in (("imp", "fs"), ("imp", "ms"), ("impf", "1s")))
        perfects = tuple(any(f.tense == "perf" and f.person == "3ms" and bool(f.clitics) is clitic for _, fl in rows for f in fl)
                         for clitic in (True, False))
        feminine_k = any(r.endswith(("ki", "ik")) for r, _ in rows)
        shadda = word in lex.shadda_only
        return [(told, shadda, has("imp", "fs"), has("imp", "ms"), feminine_k), (perfects, shadda, ending_of(word)),
                (lex.default_kind(word), shadda, lex.is_ambiguous(word), min(len(word), 3)),
                (lex.class_alternative(word, "formI") is not None, lex.class_alternative(word, "passive") is not None, ending_of(word))]
    return classes


def follower_classes(lex):
    def classes(word):
        tag = lex.tag(word)
        return [(word[-1:] in "ةه", word.startswith("ال"), sandhi._is_adjective(word, lex), bool(gender.verb_person(word, lex)),
                 bool(tag & lexicon.NOUN), bool(tag & lexicon.NPOSS), word in sandhi.PARTNERS)]
    return classes


class Cases:
    def __init__(self, rng):
        self.rng = rng
        self.out = []

    def add(self, *words, split=0.0):
        clause, case = 0, []
        for word in words:
            if not word:
                continue
            if case and self.rng.random() < split:
                clause += 1
            case.append([word, clause, False])
        self.out.append(case)


def possession_cases(cases, owned, followers, vocab, rng):
    before, after = sorted(pipeline._POSS_BEFORE), sorted(pipeline._POSS_AFTER)
    relatives = sorted(gender._REL)
    pronouns = plans.sets(*plans.PRONOUN_SETS)
    things = ["حاجة", "حاجه", "والحاجة"]
    for word in owned:
        for _ in range(5):
            cases.add(rng.choice(["", rng.choice(vocab)]), rng.choice(before), word, rng.choice(["", rng.choice(vocab)]), split=0.08)
            cases.add(rng.choice(["", rng.choice(vocab)]), word, rng.choice(after), split=0.08)
            cases.add(rng.choice(["", rng.choice(vocab)]), word, rng.choice(followers + things), split=0.04)
        gap = [rng.choice(PLAIN_WORDS) for _ in range(rng.randint(0, 4))]
        cases.add(rng.choice(relatives), *gap, word, rng.choice(after), split=0.06)
        cases.add(rng.choice(pronouns), word, rng.choice(after), split=0.06)
        cases.add(word)
        cases.add(rng.choice(relatives), *gap, rng.choice(before), word, split=0.06)
        for mark in (FATHA, KASRA, rng.choice(HARAKAT)):
            cases.add(rng.choice(before), word + mark)
    steady = rng.sample(owned, min(60, len(owned)))
    for word in before:
        for host in rng.sample(steady, 8):
            cases.add(word, host)
    for word in after + things:
        for host in rng.sample(steady, 8):
            cases.add(host, word)
    for relative, host, length in itertools.product(relatives, steady[:12], range(5)):
        cases.add(relative, *rng.sample(PLAIN_WORDS[1:5], min(length, 4)), host, "ده")
    for word in followers:
        for host in rng.sample(steady, 3):
            cases.add(host, word)


def marked_cue_cases(cases, owned, rng):
    cues = [(sorted(pipeline._NOUN_BEFORE), "{cue} قطع"), (sorted(pipeline._POSS_BEFORE), "{cue} {host}"),
            (sorted(pipeline._POSS_AFTER), "{host} {cue}"), (sorted(gender._REL), "{cue} {host} ده"),
            (plans.sets("THIRD_M", "SECOND_PRON", "FIRST_PERSON"), "{cue} {host} ده"), (["الشقة", "البيت"], "مالك {cue}")]
    for words, shape in cues:
        for word in words:
            middle = rng.randint(1, len(word))
            for cue in (word + rng.choice(HARAKAT), word[:middle] + rng.choice(HARAKAT) + word[middle:]):
                cases.add(*shape.format(cue=cue, host=rng.choice(owned)).split())


def rewritten_cases(cases, lex, vocab, rng):
    spellings = sorted(set(lex.tags) | set(lex.ambiguous) | set(lex.readings))
    participles = [w for w in spellings if re.fullmatch("[ء-ي]ا[ء-ي]{2}ه", w)]
    words = ["مايته", "لافته", "هيصلي", "برد", "معلم", "بيه", "وبيه", "حاجة", "حاجه", "كل", "حر", "الحر", "الضهر", "حمام", "مية", "ميه"]
    words += rng.sample(participles, min(60, len(participles)))
    before = plans.sets("SECOND_PRON", "THIRD_M", "THIRD_F", "FEM_PRON") + sorted(pipeline._NOUN_BEFORE) + plans.THINGS + plans.HUMANS
    for word, opening in itertools.product(words, before):
        cases.add(rng.choice(["", "", rng.choice(vocab)]), opening, word, rng.choice(["", "", rng.choice(vocab)]))


def noun_cases(cases, words, vocab, rng):
    before = sorted(pipeline._NOUN_BEFORE)
    for word in words:
        for opening in rng.sample(before, 3):
            cases.add(rng.choice(["", rng.choice(vocab)]), opening, word, rng.choice(["", "ده", rng.choice(vocab)]), split=0.08)
        cases.add(rng.choice(vocab), word)
        cases.add(rng.choice(before), word + rng.choice(HARAKAT))
    steady = ["قطع", "شغل", "درس", "ضرب", "كتب", "فتح"] + rng.sample(words, 10)
    for opening, word in itertools.product(before, steady):
        cases.add(opening, word)


def sense_cases(cases, vocab, rng):
    words = sorted(set(homographs.NOUN_VERB) | {w for w in homograph_words() if len(w) > 1})
    before = sorted(pipeline._NOUN_BEFORE)
    for word in words:
        for _ in range(14):
            cases.add(rng.choice(["", rng.choice(vocab)]), rng.choice(before + PLAIN_WORDS), word,
                      rng.choice(["", rng.choice(vocab), rng.choice(PLAIN_WORDS + plans.OBJECTS)]), split=0.05)


def homograph_words():
    return set(re.findall("[ء-ي]+", Path(homographs.__file__).read_text(encoding="utf-8")))


def li_cases(cases, lex, vocab, rng):
    hosts = [w for w in sorted(set(lex.tags) | set(lex.ambiguous)) if w.endswith("لي") and gender.dative_li_host(w, lex)]
    near = [w for w in sorted(set(lex.tags) | set(lex.ambiguous)) if w.endswith("لي") and not gender.dative_li_host(w, lex)]
    for word in LI_WORDS + rng.sample(hosts, min(250, len(hosts))) + rng.sample(near, min(80, len(near))):
        cases.add(word)
        cases.add(word, rng.choice(vocab))
        cases.add(rng.choice(PLAIN_WORDS), word, rng.choice(vocab), split=0.1)


def k_cases(cases, lex, vocab, rng):
    spelled = [w for w in sorted(set(lex.tags) | set(lex.ambiguous) | set(lex.readings)) if w.endswith(("ك", "كش"))]
    for word in rng.sample(spelled, min(900, len(spelled))) + plans.ADDRESS_WORDS + ["ك", "كش", "لك", "إنتَ", "إنتِ"]:
        for mark in ("", FATHA, KASRA, rng.choice(HARAKAT)):
            cases.add(rng.choice(["", rng.choice(vocab)]), word + mark, rng.choice(["", rng.choice(vocab)]))


def from_seqs(seqs):
    return [[[raw, clause, ipa is None] for _, raw, ipa, clause in seq] for seq in seqs]


def only(words):
    empty = {name: [] for name in ("imp", "perf3ms", "noun_read", "both", "part", "other", "none", "both_t", "shadda", "vo_adj")}
    return {**empty, "listed": words}


def voiced(cases, rng):
    texts = sorted({text for case in cases for text, _, _ in case})
    units = read_units([Unit(text=text) for text in texts], g2p()._raw)
    said = {unit.text: list(unit.ipa) for unit in units}
    out = []
    for case in cases:
        clauses = []
        for _, group in itertools.groupby(case, key=lambda unit: unit[1]):
            clause = []
            for text, _, silent in group:
                ipa, fixed = said[text], False
                if silent or rng.random() < 0.004:
                    ipa, fixed = rng.choice([([*ipa, "bi"], False), (ipa, True), ([], False), ([], True)])
                clause.append([text, ipa, fixed])
            clauses.append(clause)
        out.append(clauses)
    return out


def made_up_cases(owned, rng):
    unit = lambda text, *ipa, fixed=False: [text, list(ipa), fixed]
    out = []
    for word, ipa, nxt in itertools.product(MALIK, MALIK_IPA, MALIK_NEXT):
        tail = [unit(nxt, "bi")] if nxt else []
        out.append([[unit(word, ipa), *tail]])
        if nxt.startswith("ال"):
            out.append([[unit(word, ipa)], tail])
    for word, ipa in itertools.product(LI_WORDS, LI_IPA):
        out.append([[unit(word, ipa)]])
        out.append([[unit("يا", "ja"), unit(word, ipa)]])
        out.append([[unit("يا", "ja", "ja"), unit(word, ipa)]])
        out.append([[unit("يا", "ja", fixed=True), unit(word, ipa)]])
        out.append([[unit("يا", "ja")], [unit(word, ipa)]])
    shapes = [lambda t: unit(t, "bat"), lambda t: unit(t, "bat", "bit"), lambda t: unit(t), lambda t: unit(t, "bat", fixed=True),
              lambda t: unit(t, "bat", "bit", fixed=True)]
    for _ in range(3_000):
        words = [rng.choice(["في", "من", "على", "يا", "اللي"]), rng.choice(owned + ["قطع", "شغل", "درس"]), rng.choice(["ده", "فين", "بتاعك"])]
        shape = rng.choices(shapes, weights=[6, 1, 1, 1, 1], k=3)
        out.append([[make(word) for make, word in zip(shape, words)]])
    return out


def main():
    rng = random.Random(SEED)
    lex = g2p().lex
    if lex.source != "tree":
        raise SystemExit(f"the lexicon came from {lex.source!r}, not the tree")
    corpus, plan_calls = recorded(person.corpus_texts(), lex)
    builder, pools, words = plans.setup(lex, plan_calls, rng)
    vocab = sorted(set(builder.vocab))
    sentences, _ = recorded(mixed_sentences(lexicon_pool(lex, rng), rng) + plans.sentence_texts(rng, vocab, words), lex)

    spellings = sorted(set(lex.ambiguous) | set(lex.shadda_only))
    owned = by_class(spellings, possession_classes(lex), 14, rng)
    formed = by_class(spellings, form_classes(lex), 14, rng)
    everything = sorted(set(lex.tags) | set(lex.ambiguous) | set(lex.readings) | set(invented_words(rng)) | set(sandhi.PARTNERS))
    followers = by_class(everything, follower_classes(lex), 12, rng)
    nounable = [w for w in owned if possible_noun(w, lex)]
    cases = Cases(rng)
    possession_cases(cases, sorted(set(nounable) | set(rng.sample(owned, min(120, len(owned))))), followers, vocab, rng)
    marked_cue_cases(cases, nounable, rng)
    rewritten_cases(cases, lex, vocab, rng)
    noun_cases(cases, sorted(set(formed) | set(owned)), vocab, rng)
    sense_cases(cases, vocab, rng)
    li_cases(cases, lex, vocab, rng)
    k_cases(cases, lex, vocab, rng)
    planned = []
    for seqs, size in ((plans.homograph_cases(builder, only(formed), vocab), 9_000), (plans.form_cases(builder, only(formed), vocab), 5_000),
                       (plans.homograph_cases(builder, pools, vocab), 4_000), (plans.form_cases(builder, pools, vocab), 4_000),
                       (plans.third_fem_cases(builder, pools, vocab), 1_500), (plans.windows(builder, words, 5_000), 5_000)):
        planned += from_seqs(rng.sample(seqs, min(size, len(seqs))))

    table, order = {}, []

    def packed(clauses):
        out = []
        for clause in clauses:
            row = []
            for unit in clause:
                key = json.dumps(unit, ensure_ascii=False)
                if key not in table:
                    table[key] = len(order)
                    order.append(unit)
                row.append(table[key])
            out.append(row)
        return out

    seen = set()

    def answered(all_clauses):
        kept = []
        for clauses in all_clauses:
            key = json.dumps(clauses, ensure_ascii=False)
            if key not in seen:
                seen.add(key)
                kept.append([packed(clauses), *(answer(clauses, addressee) for addressee in ADDRESSEES)])
        return kept

    groups = {"corpus": answered(corpus), "sentences": answered(sentences), "focused": answered(voiced(cases.out, rng)),
              "planned": answered(voiced(planned, rng)), "made_up": answered(made_up_cases(nounable, rng))}
    kinds = lambda group: [sum(1 for case in group for out in case[1:] if out[part]) for part in range(4)]
    asks = lambda group: {name: sum(1 for case in group for out in case[1:] for job in out[3] if job[6] == name)
                          for name in ("lexeme", "form", "person")}
    counts = {name: [len(group), kinds(group), asks(group)] for name, group in groups.items()}
    meta = {
        "seed": SEED,
        "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
        "source": "arz_frontend.pipeline.EgyptianG2P._context, at the golden image's model revision",
        "units": "[text, ipa, fixed], as _prepare leaves them",
        "cases": "[clauses of unit numbers, answer for 'f', answer for 'm']",
        "answer": "[[unit, new ipa]], [[unit, li_host]], [[unit, noun_of]], [[unit, word, person, inti, form, form1, what the job asks, "
                  "mnemonic, feminine k, k done]]",
        "counts": counts,
    }
    payload = json.dumps({"meta": meta, "units": order, **groups}, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with OUTPUT.open("wb") as out:
        with gzip.GzipFile(fileobj=out, mode="wb", mtime=0, filename="") as packed_file:
            packed_file.write(payload)
    print(json.dumps(counts), len(order), OUTPUT.stat().st_size, hashlib.sha256(OUTPUT.read_bytes()).hexdigest())


def possible_noun(word, lex):
    return any(f.tense == "noun" and any(c.startswith("poss.") for c in f.clitics) for _, fl in lex.form_rows(word) for f in fl)


if __name__ == "__main__":
    main()
