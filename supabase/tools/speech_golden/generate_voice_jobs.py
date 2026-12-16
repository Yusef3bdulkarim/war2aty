import difflib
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

import generate_context as context
import generate_plan as plans
import generate_plan_person as person
from generate_construct_state import invented_words, lexicon_pool
from generate_runs import mixed_sentences
from generate_voice_reading import g2p, read_units
from arz_frontend import gender, lexicon
from arz_frontend.normalize import Analysis, Unit
from arz_frontend.postprocess import prepare_word

OUTPUT = context.FIXTURES / "voice_jobs.json.gz"
SEED = 20261231
PHONES = list("btdkɡqʔfvszʃxɣħʕhmnlrwjaiueoɑː")
SHAPED_ENDINGS = ["ت", "تش", "ته", "تها", "تهم", "تني", "تنا", "تكم", "تك", "تلي", "تله", "تلها", "تلك", "ك", "كش", "تي", "ه", ""]
SHAPED_IPA = ["katabt", "fihimt", "ruħt", "simiʕt", "wiruħt", "bajaʕt", "katabtu", "katabtaha", "fihimtak", "katabtʃ", "makatabtiʃ", "xadt",
              "bint", "beːt", "ʔaʕadtilha", "ʃuftini", "t", "", "ʃaribt", "wiʃuft", "sˤaħt", "daraːt", "katabtili", "inta", "wiʔinta"]
K_WORDS = ["بعضك", "أرضك", "خطك", "حظك", "قميصك", "بعضكش", "خطكش", "حظكش", "قميصكش", "صك", "ضكي", "بيتك", "روحك", "وجعك", "كتابك", "صاك",
           "طكم", "إنتك", "كش", "ك", "طكشك", "زك", "سكش", "بعض", "خطش", "حفظ"]
K_IPA = ["baʕdˤak", "xɑtˤtˤɑk", "ħɑzˤzˤɑkʃ", "ʔamiːsˤak", "beːtak", "ruːħak", "wiɡʕak", "kitaːbak", "abuːk", "abuːkʃ", "axak", "ʃaːfk",
         "ʔinta", "wiʔinta", "bek", "kitaːbakʃ", "ʔintaː", "ʔintak"]
NOUN_HEADS = ["ʔil", "il", "ʔel", "el", "ʔi", "i", "ʔe", "e", "ʔa", "wil", "ʔʔil", "ʔul", ""]
NOUN_TAILS = ["ʔatˤʕ", "dars", "ʃʃuɣl", "ddars", "b", "bb", "bbb", "ba", "", "awwil", "iktaːb", "ɑrd", "ʔ", "ʔa", "llaban", "laban", "l", "ll",
              "lla", "ːba", "ːː", "oːdˤa", "uxt", "eː", "ssˤ", "sˤsˤeːf", "aab"]


def rows_of(words, lex):
    return {"[[" + lexicon.spread(row) + "]]" for word in words for row, _ in lex.rows(word)}


def said_word(spelling):
    raw = g2p()._raw([spelling])[0]
    return prepare_word(raw.split()[0]) if raw.split() else ""


def row_word(row):
    return said_word("[[" + lexicon.spread(row) + "]]")


def ratio(a, b):
    return difflib.SequenceMatcher(None, a, b).ratio()


def default_readings(words):
    units = read_units([Unit(text=word) for word in words], g2p()._raw)
    return {unit.text: unit.ipa[0] for unit in units if len(unit.ipa) == 1}


def progress(step):
    print(time.strftime("%H:%M:%S"), step, file=sys.stderr, flush=True)


def base_classes(lex):
    def classes(word):
        rows, bases = lex.rows(word), lex.bases(word)
        first_form = lex.class_base(word, "#I")
        told = tuple(lex.alternative(word, who, owner) for who in ("3fs", "2fs") for owner in (None, "f"))
        return [(bool(rows), len(bases), first_form is None, first_form in bases[:1], tuple(x is None for x in told), told[0] == told[1],
                 told[2] == told[3], len(word) > 3)]
    return classes


def resolve_classes(lex, default):
    def classes(word):
        ipa, rows = default.get(word), lex.rows(word)
        if ipa is None or not rows:
            return []
        near = tuple(ratio(row_word(row), ipa) >= 0.75 for row, _ in rows[:4])
        same = [row_word(row) == ipa for row, _ in rows]
        shape = (lex.voice_is_other(word), word in lex.shadda_only, word.endswith("ني"), rows[0][1].strip() == "voice:default")
        out = [(near, shape), (same.index(True) if True in same else None, min(len(rows), 4), shape)]
        bases = lex.bases(word)
        if bases:
            scores = [ratio(row_word(base), ipa) for base in bases]
            best = bases[scores.index(max(scores))]
            first_form = lex.class_base(word, "#I")
            told = tuple(lex.alternative(word, who, owner, base=best) for who in ("3fs", "2fs") for owner in (None, "f"))
            out.append((len(bases), bases.index(best), scores.count(max(scores)) > 1, max(scores) >= 0.75, first_form is None, first_form == best,
                        tuple(x is None for x in told), told[0] == told[1], told[2] == told[3]))
        return out
    return classes


def mutated(ipa, rng):
    phones = list(ipa)
    for _ in range(rng.randint(1, 4)):
        at = rng.randint(0, len(phones))
        kind = rng.random()
        if kind < 0.35 and phones:
            del phones[min(at, len(phones) - 1)]
        elif kind < 0.7 and phones:
            phones[min(at, len(phones) - 1)] = rng.choice(PHONES)
        else:
            phones.insert(at, rng.choice(PHONES))
    return "".join(phones)


def person_jobs(word, ipas, rng):
    out = []
    for ipa in ipas:
        for who in ("3fs", "2fs"):
            out.append([word, ipa, who, False, None, rng.random() < 0.4, "person", None, rng.random() < 0.4, False])
    return out


def form_jobs(word, ipas, rows, rng):
    out = []
    for ipa in ipas:
        row = rng.choice(rows)[0]
        k = rng.random() < 0.3
        for form in ("perf", "imp", "impf"):
            out.append([word, ipa, None, rng.random() < 0.05, form, False, "form", row, k, k and rng.random() < 0.5])
        out.append([word, ipa, None, False, rng.choice(["formI", "passive", None]), False, "lexeme", rng.choice(rows)[0], k, False])
    return out


def direct_jobs(lex, words, default, rng):
    out = []
    for word in words:
        rows, ipa = lex.rows(word), default.get(word)
        if ipa is None:
            continue
        if not rows:
            out += person_jobs(word, [ipa], rng)
            continue
        others = [row_word(row) for row, _ in rows]
        ipas = list(dict.fromkeys([ipa, *rng.sample(others, min(2, len(others))), mutated(ipa, rng), mutated(rng.choice(others), rng)]))
        out += form_jobs(word, ipas, rows, rng)
        if not lex.bases(word):
            out += person_jobs(word, ipas[:1], rng)
            continue
        out += person_jobs(word, ipas, rng)
        prefix = rng.choice("وف")
        host = said_word(word)
        spoken = said_word(prefix + word)
        heads = {"و": ["wi", "w", "wu"], "ف": ["fa", "fi"]}[prefix]
        hosted = [spoken, rng.choice(heads) + host, rng.choice([host, host[1:], host + "i", rng.choice(heads) + mutated(host, rng)])]
        out += person_jobs(prefix + word, list(dict.fromkeys(hosted)), rng)
        if rng.random() < 0.15:
            out += person_jobs(rng.choice("بلهك") + word, [rng.choice(heads) + host], rng)
    return out


def swapped_matches(lex, words, rng):
    out = []
    for word in words:
        bases = lex.bases(word)
        if len(bases) < 2:
            continue
        spoken = [row_word(base) for base in bases]
        for _ in range(60):
            ipa = mutated(rng.choice(spoken), rng)
            scores, swapped = [ratio(x, ipa) for x in spoken], [ratio(ipa, x) for x in spoken]
            if scores.index(max(scores)) != swapped.index(max(swapped)) and max(scores) >= 0.75:
                out += person_jobs(word, [ipa], rng)
    return out


def unlike_jobs(words, rng):
    return [job for word in words for job in person_jobs(word, ["ʒ", ""], rng)]


def inner_ni_jobs(lex, words, rng):
    return [job for word in words for job in form_jobs(word, ["ʒ", row_word(lex.rows(word)[0][0])], lex.rows(word), rng)]


def short_hosts(lex, rng):
    short = [w for w in sorted(lex.ambiguous) if len(w) <= 3 and lex.bases(w)]
    short = rng.sample(short, min(250, len(short)))
    g2p()._raw(short)
    out = []
    for word in short:
        host = said_word(word)
        for prefix, head in (("و", "wi"), ("ف", "fa")):
            out += person_jobs(prefix + word, [head + host], rng)
    return out


def shaped_jobs(pool, rng):
    out = []
    stems = ["كتب", "فهم", "رح", "وشف", "فرح", "البن", "بن", "ورح", "والبن", "وصل", "و", "ف", ""]
    for stem in stems + rng.sample(pool, 200):
        for ending in rng.sample(SHAPED_ENDINGS, 5):
            out += person_jobs(stem + ending, rng.sample(SHAPED_IPA, 3), rng)
    for word in K_WORDS:
        for ipa in K_IPA:
            for who, inti, k in ((None, False, True), (None, True, True), (None, True, False), (None, False, False)):
                out.append([word, ipa, who, inti, None, False, "person", None, k, False])
    return out


def job_answers(rows):
    units = [Unit(text=row[0], ipa=[row[1]]) for row in rows]
    jobs = []
    for unit, (word, _, who, inti, form, form1, asks, row, k, k_done) in zip(units, rows):
        target = gender.Target()
        target.person, target.inti, target.form, target.form1 = who, inti, form, form1
        job = {"u": unit, "w": word, "t": target, "k": k, "mn": row, "host": None}
        if asks != "person":
            job |= {"form": True, "k_done": k_done}
        if asks == "lexeme":
            job["cls"] = True
        jobs.append(job)
    g2p()._resolve(jobs)
    g2p()._apply_jobs(jobs)
    return [[*row, unit.ipa[0]] for row, unit in zip(rows, units)]


def mark_answers(rows):
    units = []
    for li_host, noun_of in rows:
        unit = Unit(text="كلمة", ipa=["spoken"])
        unit.li_host, unit.noun_of = li_host, noun_of
        units.append(unit)
    group = [[Analysis(clauses=[units], display="", stats=context.STATS)]]
    g2p()._dative_li(group)
    g2p()._nouns_of(group)
    return [[*row, unit.ipa[0]] for row, unit in zip(rows, units)]


def marked_words(lex, rng):
    hosts = sorted(w[:-1] for w in set(lex.tags) | set(lex.ambiguous) if w.endswith("لي") and gender.dative_li_host(w, lex))
    words = ["ال" + w for w in sorted(set(lex.ambiguous) | set(lex.shadda_only))
             if len(w) >= 3 and (lex.default_kind(w) or ("", ""))[:2] == ("perf", "3ms")]
    rows = [[host, ""] for host in rng.sample(hosts, min(500, len(hosts))) + ["كتاب", "قول", "قال", "ل", "كل", "شلل", "تقولي", "بيت"]]
    rows += [["", word] for word in rng.sample(words, min(1_500, len(words))) + ["كتاب", "إيد", "إيه", "إلا", "ال", "الأ", "للبيت", "اتنين", "امتى"]]
    return rows + [[rng.choice(hosts), rng.choice(words)] for _ in range(40)]


def invented_marks():
    reader = g2p()
    out = []
    reader._raw = lambda asked: list(asked)
    try:
        for head in NOUN_HEADS:
            for tail in NOUN_TAILS:
                out.append(mark_answers([["", head + tail]])[0])
        for host in ("tiʔˈuːl", "tiʔuːl bat", "l", "tiʔuː", "ʔuːll", "ʔilli", "bat tiʔuːl"):
            out.append(mark_answers([[host, ""]])[0])
    finally:
        del reader._raw
    return out


def similarity_pairs(jobs, rng):
    pairs = {(row_word(row[7]), row[1]) for row in rng.sample([job for job in jobs if job[7]], 4_000)}
    for _ in range(7_000):
        alphabet = rng.sample(PHONES, rng.randint(1, 5))
        pairs.add(tuple("".join(rng.choice(alphabet) for _ in range(rng.randint(0, 14))) for _ in range(2)))
    for _ in range(3_000):
        word = "".join(rng.choice(PHONES) for _ in range(rng.randint(1, 12)))
        pairs.add((word, mutated(word, rng)))
    return [[a, b, ratio(a, b)] for a, b in sorted(pairs)]


def sentence_answers(all_clauses):
    reader, analyses, jobs, cases, seen = g2p(), [], [], [], set()
    for clauses in all_clauses:
        key = json.dumps(clauses, ensure_ascii=False)
        if key in seen:
            continue
        seen.add(key)
        answers = []
        for addressee in context.ADDRESSEES:
            units = context.units_of(clauses)
            analysis = Analysis(clauses=units, display="", stats=context.STATS)
            asked = reader._context([analysis], addressee)
            flat = [unit for clause in units for unit in clause]
            answers.append((flat, bool(asked) or any(unit.li_host or unit.noun_of for unit in flat)))
            analyses.append([analysis])
            jobs += asked
        if any(is_asked for _, is_asked in answers):
            cases.append((clauses, [flat for flat, _ in answers]))
    reader._dative_li(analyses)
    reader._nouns_of(analyses)
    reader._resolve(jobs)
    reader._apply_jobs(jobs)
    out = []
    for clauses, answers in cases:
        before = [ipa for clause in clauses for _, ipa, _ in clause]
        out.append([clauses, *([[k, unit.ipa[0]] for k, unit in enumerate(flat) if unit.ipa != before[k]] for flat in answers)])
    return out


def context_cases(lex, builder, pools, words, vocab, listed, rng):
    cases = context.Cases(rng)
    owned = [w for w in listed if context.possible_noun(w, lex)]
    for word in rng.sample(owned, min(500, len(owned))):
        cases.add(rng.choice(["عند", "في", "يا", "من"]), word)
        cases.add(word, rng.choice(["دي", "ده", "فين"]))
    context.li_cases(cases, lex, vocab, rng)
    context.noun_cases(cases, rng.sample(listed, min(400, len(listed))), vocab, rng)
    context.k_cases(cases, lex, vocab, rng)
    planned = []
    for seqs, size in ((plans.homograph_cases(builder, context.only(listed), vocab), 5_000),
                       (plans.form_cases(builder, context.only(listed), vocab), 3_000),
                       (plans.homograph_cases(builder, pools, vocab), 2_000), (plans.form_cases(builder, pools, vocab), 2_500),
                       (plans.third_fem_cases(builder, pools, vocab), 2_500), (plans.windows(builder, words, 2_500), 2_500)):
        planned += context.from_seqs(rng.sample(seqs, min(size, len(seqs))))
    return context.voiced(cases.out, rng) + context.voiced(planned, rng)


def main():
    rng = random.Random(SEED)
    lex = g2p().lex
    if lex.source != "tree":
        raise SystemExit(f"the lexicon came from {lex.source!r}, not the tree")
    corpus, plan_calls = context.recorded(person.corpus_texts(), lex)
    builder, pools, words = plans.setup(lex, plan_calls, rng)
    vocab = sorted(set(builder.vocab))
    pool = lexicon_pool(lex, rng)
    sentences, _ = context.recorded(mixed_sentences(pool, rng) + plans.sentence_texts(rng, vocab, words), lex)

    spellings = sorted(set(lex.ambiguous) | set(lex.shadda_only))
    asked = set(context.by_class(spellings, context.form_classes(lex), 12, rng)) | set(context.by_class(spellings, base_classes(lex), 25, rng))
    asked = sorted(asked | set(rng.sample(spellings, 2_500)))
    progress(f"{len(asked)} of {len(spellings)} spellings")
    g2p()._raw(sorted(rows_of(asked, lex)))
    default = default_readings(asked)
    listed = context.by_class(asked, resolve_classes(lex, default), 8, rng)
    listed = sorted(set(listed) | set(rng.sample(asked, 600)))
    g2p()._raw([prefix + word for prefix in ("", "و", "ف") for word in listed])
    progress(f"{len(listed)} listed")
    invented = sorted(set(invented_words(rng)))

    voice = {}
    raw = g2p()._raw

    def recording_raw(asked):
        said = raw(asked)
        voice.update(zip(asked, said))
        return said

    progress("jobs")
    inner_ni = [w for w in spellings if "ني" in w[:-2] and not w.endswith("ني") and lex.rows(w) and w not in lex.shadda_only]
    inner_ni = rng.sample(inner_ni, min(60, len(inner_ni)))
    g2p()._raw(sorted(rows_of(inner_ni, lex)))
    rows = direct_jobs(lex, listed, default, rng) + short_hosts(lex, rng) + shaped_jobs(invented + pool, rng)
    rows += swapped_matches(lex, listed, rng) + inner_ni_jobs(lex, inner_ni, rng)
    rows += unlike_jobs(rng.sample([w for w in listed if lex.bases(w)], 60), rng)
    rows = [json.loads(row) for row in dict.fromkeys(json.dumps(row, ensure_ascii=False) for row in rows)]
    marks = marked_words(lex, rng)
    progress(f"{len(rows)} jobs, {len(marks)} marks")
    focused = context_cases(lex, builder, pools, words, vocab, listed, rng)
    progress(f"{len(focused)} focused")
    g2p()._raw = recording_raw
    try:
        answered = {"corpus": sentence_answers(corpus), "sentences": sentence_answers(sentences), "focused": sentence_answers(focused)}
        jobs, marks = job_answers(rows), mark_answers(marks)
    finally:
        del g2p()._raw
    progress("answered")
    pairs = similarity_pairs(rows, rng)
    invented_readings = invented_marks()

    table, order = {}, []

    def packed(clauses):
        out = []
        for clause in clauses:
            numbers = []
            for unit in clause:
                key = json.dumps(unit, ensure_ascii=False)
                if key not in table:
                    table[key] = len(order)
                    order.append(unit)
                numbers.append(table[key])
            out.append(numbers)
        return out

    groups = {name: [[packed(clauses), *answers] for clauses, *answers in cases] for name, cases in answered.items()}
    changed = lambda cases: sum(1 for case in cases for answer in case[1:] if answer)
    counts = {**{name: [len(cases), changed(cases)] for name, cases in groups.items()},
              "jobs": [len(jobs), sum(1 for job in jobs if job[1] != job[-1])],
              "marks": [len(marks), sum(1 for mark in marks if mark[-1] != "spoken")],
              "invented_marks": len(invented_readings), "similarity": len(pairs), "voice": len(voice)}
    meta = {
        "seed": SEED,
        "golden_sha256": hashlib.sha256(context.GOLDEN.read_bytes()).hexdigest(),
        "source": "arz_frontend.pipeline.EgyptianG2P: _dative_li, _nouns_of, _resolve and _apply_jobs after _context, at the golden "
                  "image's model revision",
        "units": "[text, ipa, fixed], as _prepare leaves them",
        "sentences": "[clauses of unit numbers, [[unit, new ipa]] for 'f', the same for 'm']",
        "jobs": "[word, ipa, person, inti, form, form1, what the job asks, mnemonic, feminine k, k done, new ipa]",
        "marks": "[li_host, noun_of, new ipa] of a unit read 'spoken'",
        "invented_marks": "the same, from a voice that says the spelling itself",
        "similarity": "[a, b, difflib.SequenceMatcher(None, a, b).ratio()]",
        "voice": "[spelling, what the native voice says]",
        "counts": counts,
    }
    payload = json.dumps({"meta": meta, "units": order, **groups, "jobs": jobs, "marks": marks, "invented_marks": invented_readings,
                          "similarity": pairs, "voice": sorted(voice.items())}, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with OUTPUT.open("wb") as out:
        with gzip.GzipFile(fileobj=out, mode="wb", mtime=0, filename="") as packed_file:
            packed_file.write(payload)
    print(json.dumps(counts), len(order), OUTPUT.stat().st_size, hashlib.sha256(OUTPUT.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
