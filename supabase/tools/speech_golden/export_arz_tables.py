import json
import sys
from pathlib import Path

sys.path.insert(0, "/model/code")

from arz_frontend import gender, homographs, pipeline, sandhi

REPO_DIR = Path(__file__).resolve().parents[3]
SPEECH = REPO_DIR / "supabase" / "functions" / "_shared" / "speech"
GENDER_TABLES = SPEECH / "gender-tables.ts"
HOMOGRAPH_TABLES = SPEECH / "homographs-tables.ts"
SANDHI_TABLES = SPEECH / "sandhi-tables.ts"
VOICE_TABLES = SPEECH / "voice-tables.ts"
GENDER_SETS = ["MALE_NAMES", "MASC_ADJ", "_EVALUATIVE", "_NOT_IMPF", "SECOND_PRON", "SECOND_CONJ", "FEM_PRON",
               "FIRST_PERSON", "THIRD_F", "THIRD_M", "PLURAL_PRON", "_K_NOUNS", "_K_STEM_BASE", "_K_NOT_STEM",
               "_T_NOUN_BASE", "_K_STEM_LEX", "_FEM_STATES", "FEM_VOCATIVE", "MASC_VOCATIVE", "FEM_FORMS",
               "_EXCLAM", "_ADDR_ADJ_BEFORE", "_QUESTION", "_COMPLEMENT_TAKERS", "_ADDR_STRONG", "_NOT_2FS",
               "_WATER_BEFORE", "_WATER_AFTER", "_COUNTED", "_HEAT_CTX", "_HEAT_AFTER", "_PIGEON_CTX", "_EAT_AFTER",
               "_NOON_BEFORE", "_NOON_AFTER", "_NUMBER_WORDS", "_REL", "MASC_SUBJ", "NAME_WORDS",
               "_NOT_SUBJECT", "_HUMAN_AT", "CHANGE_VERBS", "NEWS_VERBS", "_HUMAN_PL", "_TIME_NOUNS",
               "INTRANSITIVE", "FEM_ANIMATE", "FEM_NOUNS", "_ADVERBS", "_CLAUSE_OPEN", "_QUANT_PRON", "_DEF_TIME",
               "_ME", "_GOD", "_DEMONSTRATIVE", "_FEM_HEADS", "_NAME_FUNCTION",
               "_POLITE", "_INTRANS_LEMMAS", "_IMPERSONAL", "_IMP_OPENERS", "_ONE_S_BEFORE", "_NO_OBJECT_AFTER"]
SANDHI_SETS = ["PLACES", "PARTNERS", "TYPE_HEADS", "_VERBISH", "NUMBER_HEADS", "KIN", "FUNCTION", "NOT_NOUN",
               "QUANT_BEFORE", "PREDICATE_BEFORE", "DEF_ADVERBS", "_DAY_NAMES", "ADJ_HEADS", "ADJ_PARTNERS",
               "ORDINAL_ADJ", "NOT_PARTNER", "_ELATIVES", "_NEG", "_WALA_NEXT"]
VOICE_SETS = ["_MSA_HOSTS", "_NOUN_BEFORE", "_POSS_BEFORE", "_POSS_AFTER"]
SANDHI_MAPS = [("_NUMERAL", "number"), ("_T_NOUNS", "string"), ("_HUNDRED_WORDS", "string")]


def literal(value):
    return json.dumps(value, ensure_ascii=False)


def ts_name(name):
    return name.lstrip("_")


def string_set(name, entries):
    if not all(isinstance(entry, str) and entry for entry in entries):
        raise SystemExit(f"{name} holds something other than words")
    lines = [f"export const {ts_name(name)}: ReadonlySet<string> = new Set([\n"]
    lines += [f"  {literal(entry)},\n" for entry in sorted(entries)]
    lines.append("]);\n")
    return "".join(lines)


def noun_verb_map(entries):
    lines = ["export const NOUN_VERB: ReadonlyMap<\n  string,\n"
             "  readonly [noun: string, verb: string, fallback: string, nextCues: boolean]\n> = new Map([\n"]
    for spelling, (noun, verb, fallback, next_cues) in entries.items():
        lines.append(f"  [{literal(spelling)}, [{literal(noun)}, {literal(verb)}, {literal(fallback)}, "
                     f"{literal(next_cues)}]],\n")
    lines.append("]);\n")
    return "".join(lines)


def word_map(name, value_type, entries):
    lines = [f"export const {ts_name(name)}: ReadonlyMap<string, {value_type}> = new Map([\n"]
    lines += [f"  [{literal(word)}, {literal(value)}],\n" for word, value in entries.items()]
    lines.append("]);\n")
    return "".join(lines)


def collocation_map(entries):
    lines = ["export const COLLOCATIONS: ReadonlyMap<string, ReadonlySet<string>> = new Map([\n"]
    for head, partners in entries.items():
        lines.append(f"  [{literal(head)}, new Set<string>({literal(sorted(partners))})],\n")
    lines.append("]);\n")
    return "".join(lines)


def sandhi_tables():
    blocks = [string_set(name, getattr(sandhi, name)) for name in SANDHI_SETS]
    blocks.append(string_set("IDIOMS", [" ".join(pair) for pair in sandhi.IDIOMS]))
    blocks.append(collocation_map(sandhi.COLLOCATIONS))
    blocks += [word_map(name, value_type, getattr(sandhi, name)) for name, value_type in SANDHI_MAPS]
    return "\n".join(blocks)


def homograph_sets():
    return [(name, value) for name, value in vars(homographs).items() if isinstance(value, frozenset)]


def main():
    GENDER_TABLES.write_text("\n".join(string_set(name, getattr(gender, name)) for name in GENDER_SETS),
                             encoding="utf-8", newline="\n")
    sets = homograph_sets()
    HOMOGRAPH_TABLES.write_text("\n".join([string_set(name, value) for name, value in sets]
                                          + [noun_verb_map(homographs.NOUN_VERB)]), encoding="utf-8", newline="\n")
    SANDHI_TABLES.write_text(sandhi_tables(), encoding="utf-8", newline="\n")
    VOICE_TABLES.write_text("\n".join(string_set(name, getattr(pipeline, name)) for name in VOICE_SETS),
                            encoding="utf-8", newline="\n")
    print(f"gender sets={len(GENDER_SETS)} homograph sets={len(sets)} noun_verb={len(homographs.NOUN_VERB)} "
          f"sandhi sets={len(SANDHI_SETS)} collocations={len(sandhi.COLLOCATIONS)} "
          f"sandhi maps={len(SANDHI_MAPS)} voice sets={len(VOICE_SETS)}")


main()
