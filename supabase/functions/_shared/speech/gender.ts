import {
  ADJF,
  ADJM,
  ADJP,
  IMPMS,
  K2FS,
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
  FEM_STATES,
  FIRST_PERSON,
  K_NOT_STEM,
  K_NOUNS,
  K_STEM_BASE,
  K_STEM_LEX,
  NOT_IMPF,
  PLURAL_PRON,
  SECOND_CONJ,
  SECOND_PRON,
  T_NOUN_BASE,
  THIRD_F,
  THIRD_M,
} from "./gender-tables.ts";
import { PYTHON_WHITESPACE, pythonLength } from "./python-text.ts";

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

const VERB_TAGS = P3FS | P2FS | P1S | P3MS | P23 | PPL | K2FS;
const PERSON_OR_ADJECTIVE = P3FS | P2FS | P1S | P3MS | ADJF | ADJM | ADJP | K2FS | P23 | PPL;

const VOWELS = "aeiouɑ";
const VOWEL = new RegExp(`[${VOWELS}]`, "gu");
const DEFINITE = /^(?:و|ف|ب|ك|ل)?(?:ال|لل)/;
const LEADING_WA_FA = /^(?:و|ف)/;
const PROCLITIC_STEM = /^(?:و|ف)?(?:ب|ل|ك)/;
const PLURAL_VERB_HOST = /^(?:و|ف)?(?:ب|ه|ح|م|ما)?[يتن][ء-ي]{2,}و$/u;
const DATIVE_T_HOST = /^(?:و|ف)?(?:ب|ه|م|ما)?ت[ء-ي]{2,}ل$/u;
const NOT_SPACE = `[^${PYTHON_WHITESPACE}]`;
const FEM_ADJ = new RegExp(
  `^(?:و|ف|مش)?(?:${NOT_SPACE}{2,}انة|${NOT_SPACE}{2,}انه|م${NOT_SPACE}{2,}ة|${NOT_SPACE}ا${NOT_SPACE}{2}ة` +
    `|${NOT_SPACE}{2,}ية|كويسة|كويسه|حلوة|حلوه|جميلة|جميله|شاطرة|شاطره|جاهزة|جاهزه` +
    "|سعيدة|سعيده|صغيرة|كبيرة|مرتاحة|فاضية|فاضيه|عايزة|عاوزة|ناوية)$",
  "u",
);
const WA_FA_IPA = /^(?:wi|wu|wo|w|fa|fi)/;
const T_SHAPE = new RegExp(`[${VOWELS}][^${VOWELS}ː]t$`, "u");
const T_LONG_SHAPE = /[ei]ːt$/;
const CLITIC_SPELL = /ت(?:ه|ها|هم|ني|نا|كم|ك|لي|له|لها|لك|لنا|لهم|لكم)$/;
const CLITIC_3FS: Readonly<Record<string, string>> = {
  u: "u",
  aha: "ha",
  uhum: "hum",
  ini: "ni",
  ina: "na",
  ukum: "kum",
  ak: "ak",
  ik: "ik",
  ili: "li",
  ilu: "lu",
  ilha: "laha",
  ilak: "lak",
  ilik: "lik",
  ilna: "lina",
  ilhum: "luhum",
  ilkum: "lukum",
};
const CLITIC_IPA = new RegExp(
  `^([^\\n]*[${VOWELS}]ː?[^${VOWELS}ː])t(` +
    Object.keys(CLITIC_3FS).sort((a, b) => b.length - a.length).join("|") + ")$",
  "u",
);
const SYNCOPE = new RegExp(`([${VOWELS}]ː?)([^${VOWELS}ː])[iue]([^${VOWELS}ː])it`, "gu");
const PHARYNGEAL_IT = /([ħʕ])it$/;
const SHORT_K_SH = /[aɑ]kʃ$/;
const LONG_K_SH = new RegExp(`[${VOWELS}]ːkʃ$`);
const LONG_K = new RegExp(`[${VOWELS}]ːk$`);
const SHORT_K = /[aɑe]k$/;
const PHARYNGEAL_K = /[ħʕ][aɑe]k$/;
const BARE_K = new RegExp(`[^${VOWELS}ː]k$`, "u");

type GenderWords = {
  readonly kStem: ReadonlySet<string>;
  readonly tNoun: ReadonlySet<string>;
  readonly tVerb: ReadonlySet<string>;
};

const wordsByLexicon = new WeakMap<Lexicon, GenderWords>();

function genderWords(lex: Lexicon): GenderWords {
  const known = wordsByLexicon.get(lex);
  if (known) return known;
  const [kStem, tNoun, tVerb] = lex.wordSets;
  const words: GenderWords = {
    kStem: new Set([...kStem, ...K_STEM_BASE].filter((word) => !K_NOT_STEM.has(word))),
    tNoun: new Set([...tNoun, ...T_NOUN_BASE]),
    tVerb: new Set(tVerb),
  };
  wordsByLexicon.set(lex, words);
  return words;
}

function stripClitic(word: string): string {
  return pythonLength(word) > 3 ? word.replace(LEADING_WA_FA, "") : word;
}

function plainIpa(ipa: string): string {
  return ipa.replaceAll("ˈ", "").replaceAll("ˌ", "");
}

function vowelCount(ipa: string): number {
  return ipa.match(VOWEL)?.length ?? 0;
}

export function isKSuffix(word: string, lex: Lexicon): boolean {
  const w = word.endsWith("كش") && pythonLength(word) > 3 ? word.slice(0, -1) : word;
  const length = pythonLength(w);
  if (!w.endsWith("ك") || length < 2) return false;
  if (w === "لك") return true;
  const definite = DEFINITE.exec(w);
  if (
    definite && !w.startsWith("لك") && !w.startsWith("للك") &&
    length - pythonLength(definite[0]) >= 2
  ) {
    return false;
  }
  const { kStem } = genderWords(lex);
  if (kStem.has(w) || kStem.has(stripClitic(w))) return false;
  const stem = w.replace(PROCLITIC_STEM, "");
  if (pythonLength(stem) >= 3 && stem !== w && (K_NOUNS.has(stem) || K_STEM_LEX.has(stem))) {
    return false;
  }
  return length >= 3;
}

export function kGenderWritten(word: string, lex: Lexicon): boolean {
  const w = word.endsWith("كش") ? word.slice(0, -1) : word;
  const length = pythonLength(w);
  if (w.endsWith("اك") && length > 4) {
    const stem = w.slice(0, -2);
    for (const host of [stem + "ة", stem + "ه"]) {
      if (lex.tag(host) & ADJF || FEM_ADJ.test(host) || FEM_STATES.has(host)) return true;
    }
  }
  if (w.endsWith("وك") && length > 4) {
    const host = w.slice(0, -1);
    if (PLURAL_VERB_HOST.test(host)) return true;
    if (verbPerson(host + "ا", lex) === "pl" || lex.tag(host + "ا") & PERSON_OR_ADJECTIVE) {
      return true;
    }
    if (lex.isAmbiguous(host + "ا")) return true;
    if (lex.verbs.has(host.slice(0, -1))) return true;
  }
  return false;
}

export function tPerfect(word: string, ipa: string, lex: Lexicon, third = false): boolean {
  if (!word.endsWith("ت") || DEFINITE.test(word)) return false;
  const { tNoun, tVerb } = genderWords(lex);
  if (tNoun.has(word) || tNoun.has(stripClitic(word))) return false;
  const plain = plainIpa(ipa);
  let nuclei = vowelCount(plain);
  if (
    LEADING_WA_FA.test(word) && WA_FA_IPA.test(plain) && pythonLength(word) > 3 &&
    !tVerb.has(word)
  ) {
    nuclei -= 1;
  }
  if (T_SHAPE.test(plain)) return third ? nuclei >= 2 : nuclei >= 1;
  return !third && T_LONG_SHAPE.test(plain) && nuclei >= 2;
}

export function isTTarget(word: string, ipa: string, lex: Lexicon): boolean {
  const tag = lex.tag(word);
  if (tag & (NOUN | NPOSS) && !(tag & VERB_TAGS) && !lex.isAmbiguous(word)) return false;
  const candidates = [word];
  if (LEADING_WA_FA.test(word) && pythonLength(word) > 3) candidates.push(word.slice(1));
  for (const candidate of candidates) {
    if (
      candidate && lex.isAmbiguous(candidate) &&
      (lex.alternative(candidate, "3fs") || lex.alternative(candidate, "2fs"))
    ) {
      return true;
    }
  }
  if (word.endsWith("ت")) return tPerfect(word, ipa, lex) || tPerfect(word, ipa, lex, true);
  if (CLITIC_SPELL.test(word) && !DEFINITE.test(word)) return CLITIC_IPA.test(plainIpa(ipa));
  return false;
}

export function dativeLiHost(word: string, lex: Lexicon): boolean {
  if (!word.endsWith("لي") || word.endsWith("يلي") || pythonLength(word) < 4) return false;
  if (lex.tag(word) & NOMINAL || lex.adjectives.has(word)) return false;
  const host = word.slice(0, -1);
  if (lex.tag(host) & (P23 | IMPMS | P3MS)) return true;
  return DATIVE_T_HOST.test(host) || host === "قول" || host === "شيل";
}

export function femK(ipa: string, lowered = false): string {
  if (SHORT_K_SH.test(ipa)) return ipa.slice(0, -3) + "ikiːʃ";
  if (LONG_K_SH.test(ipa)) return ipa.slice(0, -1) + "iːʃ";
  if (LONG_K.test(ipa)) return ipa + "i";
  if (SHORT_K.test(ipa)) {
    const low = lowered || PHARYNGEAL_K.test(ipa);
    return ipa.slice(0, -2) + (low ? "ek" : "ik");
  }
  if (BARE_K.test(ipa)) return ipa + "i";
  return ipa;
}

export function femT(ipa: string): string {
  if (ipa.endsWith("tʃ")) return ipa.slice(0, -1) + "iːʃ";
  if (ipa.endsWith("tiʃ")) return ipa.slice(0, -1) + "ːʃ";
  if (ipa.endsWith("t")) return ipa + "i";
  return ipa;
}

export function thirdF(ipa: string): string {
  if (ipa.endsWith("t")) {
    const word = (ipa.slice(0, -1) + "it").replace(SYNCOPE, "$1$2$3it");
    return word.replace(PHARYNGEAL_IT, "$1et");
  }
  const match = CLITIC_IPA.exec(ipa);
  if (match && vowelCount(match[1]) >= 2) {
    return (match[1] + "it" + CLITIC_3FS[match[2]]).replace(SYNCOPE, "$1$2$3it");
  }
  return ipa;
}

export function femInta(ipa: string): string {
  return ipa.replace(/inta$/, "inti");
}
