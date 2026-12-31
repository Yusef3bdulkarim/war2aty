import {
  ADJF,
  ADJM,
  ADJP,
  IMPMS,
  K2FS,
  type Kind,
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
  ADDR_ADJ_BEFORE,
  ADDR_STRONG,
  ADVERBS,
  CHANGE_VERBS,
  CLAUSE_OPEN,
  COMPLEMENT_TAKERS,
  COUNTED,
  DEF_TIME,
  DEMONSTRATIVE,
  EAT_AFTER,
  EVALUATIVE,
  EXCLAM,
  FEM_ANIMATE,
  FEM_FORMS,
  FEM_HEADS,
  FEM_NOUNS,
  FEM_PRON,
  FEM_STATES,
  FEM_VOCATIVE,
  FIRST_PERSON,
  GOD,
  HEAT_AFTER,
  HEAT_CTX,
  HUMAN_AT,
  HUMAN_PL,
  IMP_OPENERS,
  IMPERSONAL,
  INTRANS_LEMMAS,
  INTRANSITIVE,
  K_NOT_STEM,
  K_NOUNS,
  K_STEM_BASE,
  K_STEM_LEX,
  MALE_NAMES,
  MASC_ADJ,
  MASC_SUBJ,
  MASC_VOCATIVE,
  ME,
  NAME_FUNCTION,
  NAME_WORDS,
  NEWS_VERBS,
  NO_OBJECT_AFTER,
  NOON_AFTER,
  NOON_BEFORE,
  NOT_2FS,
  NOT_IMPF,
  NOT_SUBJECT,
  NUMBER_WORDS,
  ONE_S_BEFORE,
  PIGEON_CTX,
  PLURAL_PRON,
  POLITE,
  QUANT_PRON,
  QUESTION,
  REL,
  SECOND_CONJ,
  SECOND_PRON,
  T_NOUN_BASE,
  THIRD_F,
  THIRD_M,
  TIME_NOUNS,
  WATER_AFTER,
  WATER_BEFORE,
} from "./gender-tables.ts";
import type { SenseUnit } from "./homographs.ts";
import { FEMALE_NAMES } from "./names.ts";
import { PYTHON_WHITESPACE, pythonLength, pythonStrip } from "./python-text.ts";
import { bare } from "./read-numbers.ts";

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

export const VERB_TAGS = P3FS | P2FS | P1S | P3MS | P23 | PPL | K2FS;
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

export const PAUSE = "‖";

const SOFTENERS: readonly string[] = ["مش", "لسه", "لسة", "كمان", "برضه"];
const SPACE = `[${PYTHON_WHITESPACE}]`;
const ARABIC_LETTER = "\\u0621-\\u064A";
const KASRA_SUFFIX = new RegExp(`[كت]\\u0650(?![${ARABIC_LETTER}])`, "gu");
const FATHA_SUFFIX = new RegExp(`[كت]\\u064E(?![${ARABIC_LETTER}])`, "gu");
const TOKEN = new RegExp("[\\u0621-\\u0652]+|[،,.؟?!:;؛…]+", "gu");
const PUNCTUATION_TOKEN = /^[،,.؟?!:;؛…]/u;
const START_VOC = new RegExp(`^${SPACE}*([${ARABIC_LETTER}]+)${SPACE}*[،,!]`, "u");
const END_VOC = new RegExp(`[،,]${SPACE}*([${ARABIC_LETTER}]+)${SPACE}*[؟?!.]*${SPACE}*$`, "u");
const FEM_KI = new RegExp(`^[${ARABIC_LETTER}]{2,}[^ي]كي(?:ش)?$`, "u");
const KI_NOT = new RegExp(
  "(?:حكي|بكي|شكي|سكي|زكي|ذكي|مكي|تركي|ملكي|بنكي|فلكي|سلكي|حركي|شركي|" +
    "تيكي|نيكي|ريكي|ميكي|دكي|ركي|شتكي|روكي|انكي|وكي|لكي|تكي)(?:ش)?$",
  "u",
);
const FEM_IKI = /(?:لي|دي|في|بي|علي|ولي)كي(?:ش)?$/u;
const NEGATIVE_2FS = new RegExp(`^(?:م|ما)?ت[${ARABIC_LETTER}]{2,}يش$`, "u");
const LEADING_WA_FA_MISH = /^(?:و|ف|مش)/;
const ARTICLE = /^ال/;
const STATE = new RegExp(
  `^(?:${NOT_SPACE}{2,}ان|${NOT_SPACE}ا${NOT_SPACE}{2}|م${NOT_SPACE}{2,})[ةه]?$`,
  "u",
);
const PRED_VERB = new RegExp(
  "^(?:و|ف)?(?:ما|م)?(?:ب|ه)?(?:شاف|شوف|شف|لقي|لاقي|لقا|لقت|ساب|سيب|سب|خلي|خلت|حس|سمع|" +
    `يشوف|تشوف|يلاقي|تلاقي|نشوف|أشوف|اشوف|ألاقي|الاقي)[${ARABIC_LETTER}]*ك$`,
  "u",
);
const VERB_KINDS: readonly string[] = ["imp", "impf", "perf"];

function vocTarget(words: readonly string[], i: number): string | null {
  const word = words[i];
  if (word === "يا" && i + 1 < words.length) return words[i + 1];
  if (word.startsWith("يا") && pythonLength(word) > 3) {
    const target = word.slice(2);
    if (
      FEMALE_NAMES.has(target) || MALE_NAMES.has(target) || FEM_VOCATIVE.has(target) ||
      MASC_VOCATIVE.has(target)
    ) {
      return target;
    }
  }
  return null;
}

export function isFemAdj(word: string, lex: Lexicon): boolean {
  if (word.startsWith("ال")) return false;
  if (lex.tag(word) & ADJF) return true;
  return FEM_ADJ.test(word);
}

export function isMascAdj(word: string, lex: Lexicon): boolean {
  const stem = pythonLength(word) > 4 ? word.replace(LEADING_WA_FA_MISH, "") : word;
  return MASC_ADJ.has(word) || MASC_ADJ.has(stem) || lex.adjectives.has(word) ||
    lex.adjectives.has(stem) || (lex.tag(word) & ADJM) !== 0;
}

export function isState(word: string, lex: Lexicon, g: "f" | "m", loose = false): boolean {
  const stem = pythonLength(word) > 4 ? word.replace(LEADING_WA_FA, "") : word;
  if (g === "m") return MASC_ADJ.has(stem) && !EVALUATIVE.has(stem);
  const tagged = (lex.tag(stem) & ADJF) !== 0;
  if (loose) return tagged || !stem.startsWith("م") || FEM_STATES.has(stem);
  if (EVALUATIVE.has(stem) || EVALUATIVE.has(word)) return false;
  if (stem.startsWith("م")) return tagged || FEM_STATES.has(stem);
  return STATE.test(stem) && (tagged || FEM_ADJ.test(stem));
}

export function impFsLike(word: string, lex: Lexicon): boolean {
  if (FEM_FORMS.has(word)) return true;
  if (!word.endsWith("ي") || pythonLength(word) < 3 || lex.tag(word) & NOMINAL) return false;
  if (lex.isAmbiguous(word) && !VERB_KINDS.includes((lex.defaultKind(word) ?? [""])[0])) {
    return false;
  }
  const host = word.slice(0, -1);
  if (lex.tag(host) & IMPMS) return true;
  return lex.isAmbiguous(host) &&
    lex.formRows(host).some(([, features]) =>
      features.some((f) => f.tense === "imp" && f.person === "ms" && !f.clitics.length)
    );
}

export function is2fsForm(word: string, lex: Lexicon): number {
  if (FEM_FORMS.has(word)) return 1;
  if (
    ((FEM_KI.test(word) && !KI_NOT.test(word)) || FEM_IKI.test(word)) && !word.startsWith("ال")
  ) {
    return 1;
  }
  if (
    NOT_2FS.has(word) ||
    (pythonLength(word) > 4 && "وف".includes(word[0]) && NOT_2FS.has(word.slice(1)))
  ) {
    return 0;
  }
  if (NEGATIVE_2FS.test(word)) return word.endsWith("ليش") ? 0.5 : 1;
  if (word.startsWith("ال") || (lex.isAmbiguous(word) && lex.voiceIsOther(word))) return 0;
  const tag = lex.tag(word);
  if (tag & K2FS && !word.endsWith("ك") && !word.endsWith("كش")) return 1;
  if (!(tag & P2FS)) return 0;
  if (word.endsWith("لي") && !word.endsWith("يلي")) return 0.5;
  return 1;
}

export function isVerbK(word: string): boolean {
  return PRED_VERB.test(word);
}

function questionClauses(
  words: readonly string[],
  qmarks: ReadonlyMap<number, boolean>,
): boolean[] {
  const questions = new Array<boolean>(words.length).fill(false);
  let start = 0;
  while (start < words.length) {
    let end = start;
    while (end < words.length && words[end] !== PAUSE) end += 1;
    const question = words.slice(start, end).some((word) => QUESTION.has(word)) ||
      (qmarks.get(end) ?? false);
    questions.fill(question, start, end);
    start = end + 1;
  }
  return questions;
}

export function addresseeCues(
  words: readonly string[],
  lex: Lexicon,
  qmarks: ReadonlyMap<number, boolean>,
): [fem: number, masc: number] {
  let fem = 0;
  let masc = 0;
  const n = words.length;
  const questions = questionClauses(words, qmarks);
  for (let i = 0; i < n; i++) {
    const word = words[i];
    if (word === PAUSE) continue;
    const prev = i > 0 && words[i - 1] !== PAUSE ? words[i - 1] : "";
    const next = i + 1 < n && words[i + 1] !== PAUSE ? words[i + 1] : "";
    const next2 = i + 2 < n && next && words[i + 2] !== PAUSE ? words[i + 2] : "";
    if (FEM_PRON.has(word)) {
      fem += 2;
    } else if ((SECOND_PRON.has(word) || SECOND_CONJ.has(word)) && next) {
      const softened = SOFTENERS.includes(next);
      if (
        next.startsWith("ال") && (next.endsWith("ة") || next.endsWith("ه")) &&
        pythonLength(next) > 4 && isFemAdj(next.slice(2), lex)
      ) {
        fem += 2;
      } else if (isFemAdj(next, lex) || (softened && isFemAdj(next2, lex))) {
        fem += 2;
      } else if (isMascAdj(next, lex) || (softened && isMascAdj(next2, lex))) {
        masc += 2;
      }
    }
    const form2fs = is2fsForm(word, lex);
    if (!prev && next && impFsLike(word, lex) && impFsLike(next, lex)) fem += 1;
    if (form2fs) {
      fem += form2fs;
    } else if (
      (ADDR_ADJ_BEFORE.has(prev) && !SECOND_PRON.has(prev) && !FEM_PRON.has(prev)) ||
      (!prev && !THIRD_F.has(next) && !FIRST_PERSON.has(next) && !THIRD_M.has(next))
    ) {
      const opening = !prev;
      let g: "f" | "m" | null = null;
      if (isFemAdj(word, lex) && !FEMALE_NAMES.has(word) && isState(word, lex, "f", !opening)) {
        g = "f";
      } else if (isMascAdj(word, lex) && (!opening || isState(word, lex, "m"))) {
        g = "m";
      }
      if (g) {
        const after = words.slice(i + 1, i + 3).filter((x) => x !== PAUSE).map((x) =>
          verbPerson(x, lex)
        );
        const prev2 = i > 1 && prev ? words[i - 2] : "";
        const stem = word.replace(LEADING_WA_FA_MISH, "");
        let weight = 0.5;
        if (after[0] === "1s" && COMPLEMENT_TAKERS.has(stem.slice(0, -1))) {
          weight = 0;
        } else if (
          questions[i] || ADDR_STRONG.has(prev) || ADDR_STRONG.has(prev2) ||
          after.some((person) => person === "2fs" || person === "23")
        ) {
          weight = 1;
        }
        if (g === "f") fem += weight;
        else masc += weight;
      }
    }
    if (
      prev && prev.endsWith("ك") && isKSuffix(prev, lex) && isFemAdj(word, lex) &&
      !FEMALE_NAMES.has(word) && !word.startsWith("ال") && isVerbK(prev)
    ) {
      fem += 1;
    }
    const target = vocTarget(words, i);
    if (target) {
      const noArticle = target.replace(ARTICLE, "");
      if (FEMALE_NAMES.has(target) || FEM_VOCATIVE.has(noArticle) || FEM_VOCATIVE.has(target)) {
        fem += 2;
      } else if (
        MALE_NAMES.has(target) || MASC_VOCATIVE.has(noArticle) || MASC_VOCATIVE.has(target)
      ) {
        masc += 2;
      } else if ((target.endsWith("ة") || target.endsWith("تي")) && !EXCLAM.has(target)) {
        fem += 1;
      }
    }
  }
  return [fem, masc];
}

export function detectAddressee(text: string, lex: Lexicon): "f" | "m" | null {
  const rawFem = text.match(KASRA_SUFFIX)?.length ?? 0;
  const rawMasc = text.match(FATHA_SUFFIX)?.length ?? 0;
  const tokens = text.match(TOKEN) ?? [];
  const words = tokens.map((token) => PUNCTUATION_TOKEN.test(token) ? PAUSE : bare(token));
  const qmarks = new Map<number, boolean>();
  tokens.forEach((token, i) => {
    if (token.includes("؟") || token.includes("?")) qmarks.set(i, true);
  });
  qmarks.set(tokens.length, false);
  let [fem, masc] = addresseeCues(words, lex, qmarks);
  const plain = bare(text);
  for (const match of [START_VOC.exec(plain), END_VOC.exec(plain)]) {
    if (!match) continue;
    if (FEMALE_NAMES.has(match[1])) fem += 2;
    else if (MALE_NAMES.has(match[1])) masc += 2;
  }
  fem += 2 * rawFem;
  masc += 2 * rawMasc;
  if (fem >= 1 && fem >= masc) return "f";
  if (masc >= 1) return "m";
  return null;
}

export function isMascSubject(word: string): boolean {
  const forms = pythonLength(word) > 3 && "وف".includes(word[0]) ? [word, word.slice(1)] : [word];
  return forms.some((form) =>
    THIRD_M.has(form) || MASC_SUBJ.has(form) || (MALE_NAMES.has(form) && !NAME_WORDS.has(form))
  );
}

const SENSE_PREFIX = /^(?:و|ف|ب|ل)?(?:ال|لل)?/;
const HAMMAM_CLITIC = /^حمام(?:ي|ك|ه|ها|هم|نا|كم)$/;
const PARTICIPLE_H = new RegExp(`^[${ARABIC_LETTER}]ا[${ARABIC_LETTER}]{2}ه$`, "u");
const EAT_PREV: readonly string[] = ["يلا", "طب", "و", "بس"];
const PARTICIPLE_SKIP: ReadonlySet<string> = new Set([...REL, "مش", "كنت", "لسه"]);

function prefixLength(word: string, stem: string): number {
  return pythonLength(word) - pythonLength(stem);
}

function miyyaSense(
  index: number,
  seq: readonly SenseUnit[],
  word: string,
  stem: string,
  ipa: string,
  prev: string,
  next: string,
  prevIsNumber: boolean,
): string | null {
  const hundred = prevIsNumber || COUNTED.has(next) ||
    (next.startsWith("و") && NUMBER_WORDS.has(next.slice(1))) ||
    (word.startsWith("ال") && prev === "في" && index > 1 && seq[index - 2][2] === null);
  const water = WATER_BEFORE.has(prev) || WATER_AFTER.has(next) || (word !== stem && !hundred);
  if (hundred) return ipa.replace(/m[ae]jja/g, "mijja");
  if (water) return ipa.replace(/m[ie]jja/g, "majja");
  return null;
}

function participleSense(
  index: number,
  seq: readonly SenseUnit[],
  words: readonly string[],
  ipa: string,
  clause: number,
): string | null {
  let k = index - 1;
  while (k >= 0 && seq[k][3] === clause && PARTICIPLE_SKIP.has(words[k])) k -= 1;
  const masculine = k >= 0 && seq[k][3] === clause &&
    (SECOND_PRON.has(words[k]) || THIRD_M.has(words[k]) || isMascSubject(words[k]));
  return masculine ? ipa.replace(/[aɑ]$/, "u") : null;
}

function wordSense(
  index: number,
  seq: readonly SenseUnit[],
  words: readonly string[],
  ipa: string,
): string | null {
  const [word, , , clause] = seq[index];
  const inClause = (at: number) => at >= 0 && at < seq.length && seq[at][3] === clause;
  const prev = inClause(index - 1) ? words[index - 1] : "";
  const next = inClause(index + 1) ? words[index + 1] : "";
  const prevIsNumber = inClause(index - 1) && seq[index - 1][2] === null;
  const stem = word.replace(SENSE_PREFIX, "");

  if ((stem === "مية" || stem === "ميه") && prefixLength(word, stem) <= 3) {
    return miyyaSense(index, seq, word, stem, ipa, prev, next, prevIsNumber);
  }
  if (stem === "حمام" || HAMMAM_CLITIC.test(stem)) {
    if (PIGEON_CTX.has(next) || PIGEON_CTX.has(prev)) return null;
    return ipa.includes("ħamm") ? ipa : ipa.replace(/ħ([aɑ])m([aɑ])/, "ħ$1mm$2");
  }
  if (stem === "حر") {
    const heat = word !== stem || HEAT_CTX.has(prev) || HEAT_AFTER.has(next);
    return heat ? ipa.replace(/ħ[uo]rr/g, "ħarr") : null;
  }
  if (word === "كل" && EAT_AFTER.has(next) && (!prev || EAT_PREV.includes(prev))) {
    return ipa.replace(/kull$/, "kul");
  }
  if (
    word === "برد" &&
    (pronPerson(prev) === "3ms" ||
      (prev.startsWith("ال") && (index < 2 || seq[index - 2][3] !== clause)))
  ) {
    return ipa.replace(/bard$/, "birid");
  }
  if (
    stem === "ضهر" && word !== stem && prefixLength(word, stem) <= 3 &&
    (NOON_BEFORE.has(prev) || prevIsNumber || NOON_AFTER.has(next) || prev.startsWith("الساع") ||
      /صل[يى]/.test(prev))
  ) {
    return ipa.replace(/d([ɑa])hr/g, "dohr");
  }
  if ((word === "حاجة" || word === "حاجه") && prev === "يا") {
    return ipa.replace(/ħaːɡa$/, "ħaɡɡa");
  }
  if (
    (word === "بيه" || word === "وبيه") && /biːh$/.test(ipa) &&
    (prev === "يا" || prev === "باشا" || MALE_NAMES.has(prev) || prev.startsWith("ال"))
  ) {
    return ipa.replace(/biːh$/, "beːh");
  }
  if (word === "معلم" && prev === "يا") {
    return ipa.replace(/m[ou]ʕallim$/, "meʕallim");
  }
  if (PARTICIPLE_H.test(word) && /[aɑ]$/.test(ipa)) {
    return participleSense(index, seq, words, ipa, clause);
  }
  return null;
}

export function wordSenses(seq: readonly SenseUnit[]): Map<number, string> {
  const words = seq.map((unit) => unit[0]);
  const out = new Map<number, string>();
  seq.forEach(([, , ipa], index) => {
    if (!ipa) return;
    const reading = wordSense(index, seq, words, ipa);
    if (reading !== null) out.set(index, reading);
  });
  return out;
}

export type Addressee = "f" | "m";

export class Target {
  person: "3fs" | "2fs" | null = null;
  inti = false;
  form: string | null = null;
  form1 = false;
}

const BROKEN_PL = new RegExp(
  `^(?:[أا][${ARABIC_LETTER}]{2}ا[${ARABIC_LETTER}]` +
    `|[${ARABIC_LETTER}]{2}و[${ARABIC_LETTER}]` +
    `|[${ARABIC_LETTER}]وا[${ARABIC_LETTER}]ي?[${ARABIC_LETTER}]` +
    `|م[${ARABIC_LETTER}]ا[${ARABIC_LETTER}]ي?[${ARABIC_LETTER}])$`,
  "u",
);
const FEM_ENDING = /(?:[ةه]|ات)$/;
const POSS_FEM = /(?:تي|تك|تنا|ته|تها|تهم|تكم)$/;
const OBJECT_1S = /(?:تني|تلي)(?:ش)?$/;
const THIS_FEM: ReadonlySet<string> = new Set(["دي", "دى", "ديه"]);

function hasWaFa(word: string): boolean {
  return pythonLength(word) > 3 && (word.startsWith("و") || word.startsWith("ف"));
}

export function femCapable(word: string): boolean {
  const stem = word.startsWith("ال") ? word.slice(2) : word;
  if (FEM_NOUNS.has(word) || FEM_ENDING.test(stem)) return true;
  return BROKEN_PL.test(stem) && !HUMAN_PL.has(word);
}

export function isFemSubject(word: string, lex: Lexicon, strict = false, opening = false): boolean {
  if (word.includes(" ") || NOT_SUBJECT.has(word)) return false;
  for (const form of hasWaFa(word) ? [word, word.slice(1)] : [word]) {
    if (
      THIRD_F.has(form) || FEM_ANIMATE.has(form) ||
      (FEMALE_NAMES.has(form) && !NAME_WORDS.has(form))
    ) {
      return true;
    }
    if (!strict && FEM_NOUNS.has(form)) return true;
  }
  if (strict) return false;
  const stem = hasWaFa(word) && !word.startsWith("فا") && !word.startsWith("وا")
    ? word.slice(1)
    : word;
  const length = pythonLength(stem);
  if (
    stem.startsWith("ال") && length > 4 &&
    (stem.endsWith("ة") || (stem.endsWith("ه") && !stem.endsWith("اه") && !stem.endsWith("له")))
  ) {
    return true;
  }
  if (stem.startsWith("ال") && length > 5 && stem.endsWith("ات") && !HUMAN_AT.has(stem)) {
    return true;
  }
  if (
    opening &&
    ((stem.endsWith("ة") && length > 3 && !TIME_NOUNS.has(stem) && !ADVERBS.has(stem) &&
      !isFemAdj(stem, lex) && !stem.endsWith("ية")) || stem === "حاجة" || stem === "حاجه")
  ) {
    return true;
  }
  return POSS_FEM.test(stem) && length >= 5 && !lex.isAmbiguous(stem) &&
    !(lex.tag(stem) & VERB_TAGS);
}

function lemmaOf(word: string, lex: Lexicon): string | null {
  for (const form of [word, hasWaFa(word) ? word.slice(1) : null]) {
    if (!form) continue;
    for (const [, features] of lex.rows(form)) {
      for (const raw of features.split(",")) {
        const feature = pythonStrip(raw);
        if (feature.includes(":") && !feature.startsWith("voice:")) {
          return feature.slice(0, feature.indexOf(":")).split("#")[0];
        }
      }
    }
  }
  return word.endsWith("ت") ? word.slice(0, -1) : null;
}

export function plan(seq: readonly SenseUnit[], addressee: Addressee, lex: Lexicon): Target[] {
  const words = seq.map((unit) => unit[0]);
  const n = words.length;
  const out = words.map(() => new Target());
  const clauseOf = seq.map((unit) => unit[3]);
  const second: "2fs" | "2ms" = addressee === "f" ? "2fs" : "2ms";
  let topic: string | null = null;
  const secondCtx = words.some((word) => {
    const person = pronPerson(word);
    return person === "2" || person === "2fs";
  });
  const vocCtx = words.includes("يا");
  const firstCtx = words.some((word) => FIRST_PERSON.has(word));

  const sameClause = (j: number, i: number) => j >= 0 && j < n && clauseOf[j] === clauseOf[i];

  const modifiers = (j: number, i: number): number => {
    let k = j + 1;
    while (
      k < i &&
      (QUANT_PRON.has(words[k]) || DEMONSTRATIVE.has(words[k]) ||
        (words[k].startsWith("ال") && isFemAdj(words[k].slice(2), lex)))
    ) {
      k += 1;
    }
    return k === i ? i - j - 1 : -99;
  };

  const subjectBefore = (i: number): string | null => {
    let j = i - 1;
    let steps = 0;
    while (sameClause(j, i) && steps < 4) {
      const word = words[j];
      const person = pronPerson(word);
      if (person) return person;
      if (ADVERBS.has(word) || REL.has(word)) {
        if (REL.has(word) && sameClause(j - 1, i)) {
          const head = words[j - 1];
          if (isFemSubject(head, lex)) return "3fs";
          if (isMascSubject(head)) return "3ms";
          return null;
        }
        j -= 1;
        steps += 1;
        continue;
      }
      if (DEMONSTRATIVE.has(word)) {
        if (sameClause(j - 1, i) && !CLAUSE_OPEN.has(words[j - 1])) {
          j -= 1;
          steps += 1;
          continue;
        }
        return THIS_FEM.has(word) ? "3fs" : word === "دول" ? "pl" : "3ms";
      }
      const before = sameClause(j - 1, i) ? words[j - 1] : "";
      const opens = !before || CLAUSE_OPEN.has(before) || ADVERBS.has(before) ||
        (hasWaFa(before) && ADVERBS.has(before.slice(1)));
      if (
        sameClause(j - 1, i) &&
        (FEM_HEADS.has(before) ||
          (before.endsWith("ة") && !before.startsWith("ال") && pythonLength(before) > 3 &&
            !isFemAdj(before, lex) && !TIME_NOUNS.has(before)))
      ) {
        return "3fs";
      }
      if (
        sameClause(j - 1, i) && word.startsWith("ال") && !HUMAN_PL.has(before) &&
        BROKEN_PL.test(before) && j === i - 1 &&
        (j - 1 === 0 || !sameClause(j - 2, i) || CLAUSE_OPEN.has(words[j - 2]))
      ) {
        return "3fs";
      }
      if (isFemSubject(word, lex, !opens, opens)) return "3fs";
      if (
        opens && j === i - 1 && FEMALE_NAMES.has(word) && !word.startsWith("ال") &&
        !CLAUSE_OPEN.has(word) && !NAME_FUNCTION.has(word)
      ) {
        return "3fs";
      }
      if (isMascSubject(word)) return "3ms";
      if (
        opens && j === i - 1 - modifiers(j, i) && word.startsWith("ال") &&
        pythonLength(word) > 4 && words[i].endsWith("ت") && !DEF_TIME.has(word) &&
        !isFemAdj(word.slice(2), lex) && !HUMAN_PL.has(word)
      ) {
        return "3fs";
      }
      const ipa = seq[j][2];
      if (verbPerson(word, lex) || (ipa !== null && isTTarget(word, ipa, lex))) return null;
      if (CLAUSE_OPEN.has(word)) return null;
      j -= 1;
      steps += 1;
    }
    return null;
  };

  const relativeHead = (i: number): string | null => {
    let j = i - 1;
    while (sameClause(j, i) && j >= i - 8) {
      const word = words[j];
      if (pronPerson(word) || CLAUSE_OPEN.has(word)) return null;
      if (REL.has(word)) {
        if (!sameClause(j - 1, i)) return null;
        let k = j - 1;
        if (DEMONSTRATIVE.has(words[k]) && sameClause(k - 1, i)) k -= 1;
        if (words[i].endsWith("ها") && i === j + 1) return null;
        const head = words[k];
        if (isFemSubject(head, lex) || (sameClause(k - 1, i) && FEM_HEADS.has(words[k - 1]))) {
          return "3fs";
        }
        if (head.startsWith("ال") && femCapable(head) && !isMascSubject(head)) return "3fs";
        if (isMascSubject(head)) return "3ms";
        return null;
      }
      j -= 1;
    }
    return null;
  };

  const subjectAfter = (i: number): string | null => {
    const lemma = lemmaOf(words[i], lex) ?? "";
    const intransitive = INTRANSITIVE.has(lemma) || CHANGE_VERBS.has(lemma);
    let j = i + 1;
    let steps = 0;
    while (sameClause(j, i) && steps < 3) {
      const word = words[j];
      const length = pythonLength(word);
      const person = pronPerson(word);
      if (person === "3fs" || person === "1s" || person === "2fs") return person;
      if (isFemSubject(word, lex, true)) return "3fs";
      if (
        intransitive && steps === 0 && !word.startsWith("بال") && !word.startsWith("لل") &&
        !word.startsWith("وال") &&
        (isFemSubject(word, lex) ||
          (word.endsWith("ة") && !isFemAdj(word, lex) && !ADVERBS.has(word) &&
            !TIME_NOUNS.has(word) && length > 2) ||
          (word.startsWith("ال") && word.endsWith("ات")) ||
          (CHANGE_VERBS.has(lemma) && word.startsWith("ال") && length > 4 &&
            !isMascSubject(word) && !HUMAN_PL.has(word) && femCapable(word)))
      ) {
        return "3fs";
      }
      if (
        steps === 0 && NEWS_VERBS.has(lemma) && word.startsWith("ال") && length > 4 &&
        (/[ةه]$/.test(word) || word.endsWith("ات")) && !isFemAdj(word.slice(2), lex)
      ) {
        return "3fs";
      }
      const next = sameClause(j + 1, i) ? words[j + 1] : "";
      if (
        steps === 0 && CHANGE_VERBS.has(lemma) && "اتإ".includes(lemma.slice(0, 1)) &&
        !word.startsWith("ال") && length >= 3 && next.startsWith("ال") &&
        !TIME_NOUNS.has(word) && !ADVERBS.has(word) && !isMascSubject(word) &&
        !isFemAdj(word, lex) && !pronPerson(word)
      ) {
        return "3fs";
      }
      if (
        steps === 0 && (NEWS_VERBS.has(lemma) || CHANGE_VERBS.has(lemma)) &&
        !word.startsWith("ال") && (FEM_ENDING.test(word) || BROKEN_PL.test(word)) && length > 3 &&
        next.startsWith("ال") && !isFemAdj(word, lex) && !TIME_NOUNS.has(word)
      ) {
        return "3fs";
      }
      if (isMascSubject(word)) return "3ms";
      if (ADVERBS.has(word)) {
        j += 1;
        steps += 1;
        continue;
      }
      return null;
    }
    return null;
  };

  const nextVerb = (i: number): string | null => {
    for (let j = i + 1; j < n && j <= i + 10; j++) {
      const word = words[j];
      if (
        pronPerson(word) || isFemSubject(word, lex, true) || isMascSubject(word) ||
        CLAUSE_OPEN.has(word)
      ) {
        return null;
      }
      const person = verbPerson(word, lex);
      if (
        person &&
        ((sameClause(j, i) && j <= i + 4) ||
          ((word.startsWith("و") || word.startsWith("ف")) &&
            (person === "3fs" || person === "1s" || person === "2fs")))
      ) {
        return person;
      }
      const ipa = seq[j][2];
      if ((person || (ipa !== null && isTTarget(word, ipa, lex))) && !sameClause(j, i)) {
        return null;
      }
    }
    return null;
  };

  const object1s = (i: number): boolean =>
    OBJECT_1S.test(words[i]) || (sameClause(i + 1, i) && ME.has(words[i + 1]));

  for (let i = 0; i < n; i++) {
    const [word, raw, ipa] = seq[i];
    const pronoun = pronPerson(word);
    if (pronoun) {
      topic = pronoun === "2" ? second : pronoun;
      continue;
    }
    if (ipa === null) continue;
    if (
      (i === 0 || clauseOf[i - 1] !== clauseOf[i] || CLAUSE_OPEN.has(words[i - 1])) &&
      !isTTarget(word, ipa, lex) && !verbPerson(word, lex)
    ) {
      if (isFemSubject(word, lex)) {
        topic = "3fs";
        continue;
      }
      if (isMascSubject(word)) {
        topic = "3ms";
        continue;
      }
    }
    if (!isTTarget(word, ipa, lex)) {
      const verb = verbPerson(word, lex);
      if (i && GOD.has(words[i - 1])) continue;
      if (verb && verb !== "23") {
        topic = verb;
      } else if (verb === "23" && topic !== "3fs" && topic !== "2ms" && topic !== "2fs") {
        topic = secondCtx ? second : "3fs";
      }
      continue;
    }
    let person: string | null = null;
    if (raw.endsWith("تِ")) person = "2fs";
    else if (raw.endsWith("تْ")) person = "3fs";
    else if (raw.endsWith("تَ") || raw.endsWith("تُ")) person = "1s";
    if (person === null) {
      const subject = subjectBefore(i) ?? relativeHead(i);
      if (subject !== null) person = subject === "2" ? second : subject;
    }
    if (person === null) person = subjectAfter(i);
    if (person === null) {
      const verb = nextVerb(i);
      if (verb === "1s" || verb === "3fs" || verb === "2fs") {
        person = verb;
      } else if (verb === "23") {
        if (secondCtx) person = second;
        else if (topic !== "1s" && !firstCtx) person = "3fs";
      }
    }
    if (person === null && object1s(i)) {
      const asks = words.some((other, k) => sameClause(k, i) && QUESTION.has(other));
      person = secondCtx || vocCtx || asks ? second : "3fs";
    }
    if (
      person === null && (topic === "3fs" || topic === "2fs" || topic === "1s" || topic === "2ms")
    ) {
      person = topic;
    }
    if (person === null && addressee === "f" && (secondCtx || vocCtx) && !firstCtx) {
      person = "2fs";
    }
    if (person === null && !firstCtx && topic === null) {
      for (let j = i + 1; sameClause(j, i) && j <= i + 3; j++) {
        const next = words[j];
        if (
          isFemAdj(next, lex) && !FEMALE_NAMES.has(next) &&
          !(words[j - 1].startsWith("ال") || (j > i + 1 && words[j - 1].endsWith("ة")))
        ) {
          person = "3fs";
          break;
        }
        if (isMascAdj(next, lex)) break;
      }
    }
    topic = person ?? "1s";
    if (person === "3fs" || person === "2fs") out[i].person = person;
  }
  if (addressee === "f") {
    seq.forEach(([word, , ipa], i) => {
      if (ipa !== null && SECOND_PRON.has(word)) out[i].inti = true;
    });
  }
  homographs(seq, words, clauseOf, out, lex, secondCtx || vocCtx);
  formCues(seq, words, clauseOf, out, lex);
  return out;
}

export type SubjectKind = "pron" | "human" | "thing";

export function subjectLike(word: string, lex: Lexicon): SubjectKind | null {
  const person = pronPerson(word);
  if (person === "3ms" || person === "3fs" || person === "pl") return "pron";
  if (
    word.startsWith("ال") && pythonLength(word) > 3 && !DEF_TIME.has(word) && !HUMAN_PL.has(word)
  ) {
    return isFemSubject(word, lex, true) || isMascSubject(word) ? "human" : "thing";
  }
  return null;
}

const NOT_BARE_3MS_ENDINGS: readonly string[] = ["ت", "و", "وا"];
const NOT_BARE_3MS_START = "تينأابه";

function formCues(
  seq: readonly SenseUnit[],
  words: readonly string[],
  clauseOf: readonly number[],
  out: Target[],
  lex: Lexicon,
): void {
  const n = words.length;
  for (let i = 0; i < n; i++) {
    const word = words[i];
    if (
      seq[i][2] === null || !lex.isAmbiguous(word) ||
      (lex.voiceIsOther(word) && lex.adjectives.has(word))
    ) {
      continue;
    }
    const prev = i && clauseOf[i - 1] === clauseOf[i] ? words[i - 1] : "";
    const next = i + 1 < n && clauseOf[i + 1] === clauseOf[i] ? words[i + 1] : "";
    const features = lex.formRows(word).flatMap(([, rowFeatures]) => rowFeatures);
    const hasFormI = features.some((feature) => feature.lemma.endsWith("#I"));
    const hasFormII = features.some((feature) => feature.lemma.endsWith("#II"));
    let subject = subjectLike(prev, lex);
    if (
      subject && lex.voiceIsOther(word) &&
      !NOT_BARE_3MS_ENDINGS.some((ending) => word.endsWith(ending)) &&
      !NOT_BARE_3MS_START.includes(word.slice(0, 1)) &&
      (prev.endsWith("ة") || (prev.startsWith("ال") && prev.endsWith("ه"))) && femCapable(prev)
    ) {
      continue;
    }
    if (!subject && out[i].person === "3fs") {
      for (let j = i - 1; j >= 0 && j >= i - 6 && clauseOf[j] === clauseOf[i]; j--) {
        const before = words[j];
        if (CLAUSE_OPEN.has(before) || verbPerson(before, lex)) break;
        subject = subjectLike(before, lex);
        if (subject) break;
      }
    }
    const noObject = !next || NO_OBJECT_AFTER.has(next);
    if (
      hasFormI && hasFormII && subject && noObject &&
      (subject !== "human" || subjectLike(prev, lex) === "human")
    ) {
      out[i].form1 = true;
      if (!out[i].person && !out[i].form) out[i].form = "formI";
      continue;
    }
    const participles = features.filter((feature) =>
      feature.tense === "ap" || feature.tense === "pp"
    );
    if (
      participles.length >= 2 && subject === "thing" && !word.startsWith("ال") && !out[i].form
    ) {
      out[i].form = "passive";
    }
  }
}

function homographs(
  seq: readonly SenseUnit[],
  words: readonly string[],
  clauseOf: readonly number[],
  out: Target[],
  lex: Lexicon,
  addressed: boolean,
): void {
  const n = words.length;
  const kWords = words.some((word) =>
    ((word.endsWith("ك") || word.endsWith("كي")) && isKSuffix(word, lex)) || POLITE.has(word)
  );
  for (let i = 0; i < n; i++) {
    const word = words[i];
    if (
      seq[i][2] === null || !(lex.isAmbiguous(word) || lex.shaddaOnly.has(word)) || out[i].person
    ) {
      continue;
    }
    if (IMP_OPENERS.has(word)) continue;
    let kind: Kind | null = lex.defaultKind(word);
    if (kind === null) continue;
    const nounRead = kind[0] === "voice" && kind[1] === "";
    if (nounRead) {
      const first = lex.formRows(word).find(([, rowFeatures]) => rowFeatures.length)?.[1];
      if (!first) continue;
      kind = [first[0].tense, first[0].person];
    }
    const prev = i && clauseOf[i - 1] === clauseOf[i] ? words[i - 1] : "";
    const next = i + 1 < n && clauseOf[i + 1] === clauseOf[i] ? words[i + 1] : "";
    if (kind[0] === "imp") {
      if (ONE_S_BEFORE.has(prev) || FIRST_PERSON.has(prev)) out[i].form = "1s";
      continue;
    }
    if (kind[0] === "perf" && kind[1] === "3ms" && pronPerson(prev) === "3ms") {
      out[i].form = "perf";
      continue;
    }
    const opening = !prev || IMP_OPENERS.has(prev);
    if (lex.shaddaOnly.has(word) || nounRead) {
      if (opening && (addressed || kWords) && next && !pronPerson(next) && !IMPERSONAL.has(word)) {
        out[i].form = "imp";
      }
      continue;
    }
    if (!opening || pronPerson(next) || REL.has(next) || IMPERSONAL.has(word)) continue;
    if (
      (addressed || kWords) &&
      !(next.startsWith("ال") && lex.defaultKind(word) !== null && INTRANS_LEMMAS.has(word))
    ) {
      out[i].form = "imp";
    }
  }
}
