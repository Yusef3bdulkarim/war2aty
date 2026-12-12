import os
import sys
from pathlib import Path

sys.path.insert(0, "/model/code")

from arz_frontend import lexicon

OUT = Path(__file__).resolve().parent / "out" / "arz_lexicon.tsv"
FIELD = "\x1f"
ROW = "\x1e"
RESERVED = ("\t", "\n", FIELD, ROW)


def checked(text):
    if not text or any(mark in text for mark in RESERVED):
        raise SystemExit(f"cannot write {text!r}")
    return text


def word_list(name, words):
    return name + "\t" + " ".join(checked(word) for word in sorted(words)) + "\n"


def readings_of(value):
    rows = []
    for row in value.split("\n"):
        mnemonic, features = row.split("\t", 1)
        rows.append(checked(mnemonic) + FIELD + (checked(features) if features else ""))
    return ROW.join(rows)


def main():
    root = os.environ["ARZ_ESPEAK_ROOT"]
    lex = lexicon.for_root(root)
    if lex.source != "tree":
        raise SystemExit(f"the lexicon came from {lex.source!r}, not the tree")
    k_stem, t_noun, t_verb = lexicon.live_word_sets(root)
    keys = sorted(set(lex.tags) | set(lex.ambiguous) | set(lex.readings))
    OUT.parent.mkdir(exist_ok=True)
    with OUT.open("w", encoding="utf-8", newline="\n") as out:
        out.write(word_list("\x00adjectives", lex.adjectives))
        out.write(word_list("\x00verbs", lex.verbs))
        out.write(word_list("\x00k_stem", k_stem))
        out.write(word_list("\x00t_noun", t_noun))
        out.write(word_list("\x00t_verb", t_verb))
        for key in keys:
            flags = ("a" if key in lex.ambiguous else "") + ("s" if key in lex.shadda_only else "")
            tag = lex.tags.get(key)
            reading = lex.readings.get(key)
            out.write("\t".join((
                checked(key),
                "" if tag is None else str(tag),
                flags,
                "" if reading is None else readings_of(reading),
            )) + "\n")
    print(f"{OUT.name}: {len(keys)} spellings, {OUT.stat().st_size} B; "
          f"readings {len(lex.readings)}, ambiguous {len(lex.ambiguous)}, tags {len(lex.tags)}, "
          f"shadda-only {len(lex.shadda_only)}, adjectives {len(lex.adjectives)}, verbs {len(lex.verbs)}")


main()
