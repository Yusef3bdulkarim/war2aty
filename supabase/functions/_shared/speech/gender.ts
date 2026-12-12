import {
  ADJF,
  ADJM,
  ADJP,
  type Lexicon,
  NOUN,
  NPOSS,
  P1S,
  P23,
  P2FS,
  P3FS,
  P3MS,
  PPL,
} from "./lexicon.ts";
import {
  FEM_PRON,
  FIRST_PERSON,
  NOT_IMPF,
  PLURAL_PRON,
  SECOND_CONJ,
  SECOND_PRON,
  THIRD_F,
  THIRD_M,
} from "./gender-tables.ts";
import { pythonLength } from "./python-text.ts";

export {
  EVALUATIVE,
  FEM_PRON,
  FIRST_PERSON,
  MALE_NAMES,
  MASC_ADJ,
  NOT_IMPF,
  PLURAL_PRON,
  SECOND_CONJ,
  SECOND_PRON,
  THIRD_F,
  THIRD_M,
} from "./gender-tables.ts";

export type Person = "3fs" | "2fs" | "1s" | "3ms" | "23" | "pl";
export type PronounPerson = "2fs" | "2" | "1s" | "3fs" | "3ms" | "pl";

const PERSON_BITS: readonly [bit: number, person: Person][] = [
  [P3FS, "3fs"],
  [P2FS, "2fs"],
  [P1S, "1s"],
  [P3MS, "3ms"],
  [P23, "23"],
  [PPL, "pl"],
];
const ANY_PERSON = P3FS | P2FS | P1S | P3MS | P23 | PPL;
const NOMINAL = NOUN | NPOSS | ADJF | ADJM | ADJP;

const IMPF_3MS = /^(?:و|ف)?(?:(?:ب|ه|ح)ي[ء-ي]{2,}|(?:م|ما)(?:ب|ه)?ي[ء-ي]{2,}ش)$/;
const IMPF_T = /^(?:و|ف)?(?:(?:ب|ه|ح)ت[ء-ي]{2,}|(?:م|ما)(?:ب|ه)?ت[ء-ي]{2,}ش)$/;
const IMPF_1P = /^(?:و|ف)?(?:ب|ه|ح)ن[ء-ي]{2,}$/;

export function pronPerson(word: string): PronounPerson | null {
  if (FEM_PRON.has(word)) return "2fs";
  if (SECOND_PRON.has(word) || SECOND_CONJ.has(word)) return "2";
  if (FIRST_PERSON.has(word)) return "1s";
  if (THIRD_F.has(word)) return "3fs";
  if (THIRD_M.has(word)) return "3ms";
  if (PLURAL_PRON.has(word)) return "pl";
  return null;
}

export function verbPerson(word: string, lex: Lexicon): Person | null {
  const length = pythonLength(word);
  if (NOT_IMPF.has(word) || word.startsWith("ال") || length < 3) return null;
  if (lex.isAmbiguous(word)) return null;
  const mask = lex.tag(word);
  for (const [bit, person] of PERSON_BITS) {
    if (mask & bit && !(mask & ANY_PERSON & ~bit)) return person;
  }
  if (mask & ANY_PERSON) return null;
  if (length < 4 || mask & NOMINAL) return null;
  if (IMPF_3MS.test(word)) return word.endsWith("و") || word.endsWith("وا") ? "pl" : "3ms";
  if (IMPF_T.test(word) && !word.endsWith("ة")) {
    if (word.endsWith("و") || word.endsWith("وا")) return "pl";
    return word.endsWith("ي") ? "2fs" : "23";
  }
  if (IMPF_1P.test(word)) return "pl";
  return null;
}
