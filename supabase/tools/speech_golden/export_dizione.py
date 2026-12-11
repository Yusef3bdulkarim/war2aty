import json
import shutil
import sys
from pathlib import Path

sys.path.insert(0, "/model/code")

from dizione import tables
from dizione.convert import to_text
from dizione.normalize import Normalizer

MODEL = Path("/model/phonemizer")
REPO_DIR = Path(__file__).resolve().parents[3]
SPEECH = REPO_DIR / "supabase" / "functions" / "_shared" / "speech"
ASSETS = SPEECH / "assets" / "dizione"
TABLES = SPEECH / "dizione-tables.ts"
OUT = Path(__file__).resolve().parent / "out"


def literal(value):
    return json.dumps(value, ensure_ascii=False)


def text_of(entry):
    kind, value = entry
    return " ".join(value) if kind == "arpabet" else to_text(value)


def string_map(name, entries):
    lines = [f"export const {name}: ReadonlyMap<string, string> = new Map([\n"]
    lines += [f"  [{literal(key)}, {literal(value)}],\n" for key, value in entries]
    lines.append("]);\n")
    return "".join(lines)


def pair_map(name, entries):
    lines = [f"export const {name}: ReadonlyMap<string, readonly [string, string]> = new Map([\n"]
    lines += [f"  [{literal(key)}, [{literal(one)}, {literal(many)}]],\n" for key, (one, many) in entries]
    lines.append("]);\n")
    return "".join(lines)


def string_set(name, entries):
    lines = [f"export const {name}: ReadonlySet<string> = new Set([\n"]
    lines += [f"  {literal(entry)},\n" for entry in entries]
    lines.append("]);\n")
    return "".join(lines)


def function_words_map(entries):
    lines = ["export const FUNCTION_WORDS: ReadonlyMap<string, readonly [string, string, string | null]> =\n",
             "  new Map([\n"]
    lines += [f"    [{literal(word)}, [{literal(kind)}, {literal(to_text(form))}, "
              f"{literal(to_text(final)) if final is not None else 'null'}]],\n"
              for word, (kind, form, final) in entries]
    lines.append("  ]);\n")
    return "".join(lines)


def main():
    exceptions = tables.pronunciations("exceptions.txt")
    letters = tables.mapping("letters.txt")
    functions = tables.function_words()
    normalizer = Normalizer()
    TABLES.write_text("\n".join([
        string_map("EXCEPTIONS", [(word, text_of(entry)) for word, entry in exceptions.items()]),
        string_map("LETTERS", list(letters.items())),
        function_words_map(list(functions.items())),
        pair_map("UNITS", list(normalizer.units.items())),
        pair_map("EXACT_UNITS", list(normalizer.exact_units.items())),
        string_map("CHAT", list(normalizer.chat.items())),
        pair_map("ABBREVIATIONS", list(normalizer.abbreviations.items())),
        string_set("REPLIES", sorted(normalizer.replies)),
    ]), encoding="utf-8", newline="\n")
    ASSETS.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(MODEL / "align.json", ASSETS / "align.json")
    shutil.copyfile(MODEL / "LICENSE.cmudict", ASSETS / "LICENSE.cmudict")
    OUT.mkdir(exist_ok=True)
    shutil.copyfile(MODEL / "lexicon.tsv", OUT / "lexicon.tsv")
    print(f"exceptions={len(exceptions)} letters={len(letters)} function_words={len(functions)} "
          f"units={len(normalizer.units)} exact_units={len(normalizer.exact_units)} chat={len(normalizer.chat)} "
          f"abbreviations={len(normalizer.abbreviations)} replies={len(normalizer.replies)} -> {TABLES}")


if __name__ == "__main__":
    main()
