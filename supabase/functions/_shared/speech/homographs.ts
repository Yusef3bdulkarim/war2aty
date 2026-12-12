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
import { EVALUATIVE, MALE_NAMES, MASC_ADJ, NOT_IMPF, pronPerson, verbPerson } from "./gender.ts";
import {
  BE,
  COMMON_ADJ,
  DESIRE_PREV,
  DIFF_FEM_HEADS,
  ELATIVE,
  ELATIVES_NOT_IMPF,
  FIH,
  FLAG_NEXT,
  FLAG_PREV,
  FLOUR_NOT,
  HUSN_NEXT,
  LIFE,
  MINUTE_PREV,
  NOUN_NEXT_ADJ_NOT,
  NOUN_SLOT,
  NOUN_VERB,
  NUMBER,
  OMR_NEXT,
  OMR_PREV,
  POETRY_NEXT,
  POETRY_PREV,
  PRECISE_NEXT,
  PRECISE_PREV,
  PREP,
  PRESENTER_NEXT,
  PRON_ALA,
  REFEREE_NEXT,
  REFL_PREV,
  SAT_NEXT,
  SAT_PREV,
  SERIOUS_NEXT,
  STATE_NEXT,
  SUBJ_PRON,
  TAKE,
  TEAMS_NEXT_NOT,
  VERB_NEXT,
  VERB_SLOT,
  WOKE_PREV,
} from "./homographs-tables.ts";
import { HARAKAT, pattern } from "./prepare.ts";
import { pythonLength } from "./python-text.ts";

export type SenseUnit = readonly [word: string, raw: string, ipa: string | null, clause: number];

type NounVerbEntry = readonly [noun: string, verb: string, fallback: string, nextCues: boolean];

const HARAKA = pattern(`[${HARAKAT}]`, "u");
const NOMINAL = NOUN | NPOSS | ADJF | ADJM | ADJP;
const VERB_PERSONS = P1S | P3MS | P23 | PPL | P2FS | P3FS;

const BARE_IMPERFECT = /^[أاينت][ء-ي]{2,}$/;
const NOT_IMPERFECT_END = /(?:ة|ا|ية|ين|ات|يا)$/;
const VERB_SHAPE = /^(?:و|ف)?(?:م|ما)?(?:ب|ه|ح)[يتنأ][ء-ي]{2,}$/;
const NAFS = /^(?:و|ف)?نفس(ي|ك|ه|ها|نا|كم|كو|هم)$/;
const NAFS_IPA = /nafs([a-zɑː]*)$/;
const DEFINITE = /^(?:و|ف)?ال/;
const FEMININE = /^[ء-ي]{2,}(?:ة|ه|ية|يه)$/;
const TEAMS_VERB = /^(?:بت|هت|مابت)[ء-ي]{2,}$/;
const TEAMS_VERB_AFTER_REL = /^(?:بت|هت|ت)[ء-ي]{2,}$/;
const FEMININE_OR_PLURAL_END = /(?:ات|ة)$/;
const DEFINITE_FEMININE_OR_PLURAL = /^ال[ء-ي]+(?:ات|ة)$/;
const THAT = /^(?:إن|ان|أن|كإن|كأن|كان)/;
const BI_WORD = /^ب(?:ال|[ء-ي]{3,})/;

const RELATIVE = ["اللي", "الي", "اللى", "واللي"];
const WISH_OBJECTS = ["إيه", "ايه", "حاجة", "حاجه", ""];
const WISH_PAST = ["كان", "كانت", "كنت", "رب"];
const TEAMS = ["فرق", "الفرق", "للفرق", "بالفرق", "فالفرق"];
const NOT_FEMININE = ["فيه", "عليه", "منه", "ليه", "إنه", "انه"];
const TEAMS_DEFINITE_NEXT = ["دي", "دول", "كلها", "نفسها", "بتاعتنا"];
const TEAMS_DEFINITE_PREV = ["كل", "وكل", "باقي", "بقية"];
const TEAMS_NOT_FEMININE = ["حاجة", "حاجه", "مرة"];
const MINUTE = ["دقيقة", "دقيقه", "الدقيقة", "الدقيقه", "بالدقيقة"];
const FEEL_NOT_PREV = ["عنده", "عندي", "عندها", "عندك", "عندهم", "ال", "بنفس", "نفس", "صوت"];
const SECOND_PERSON = ["انت", "إنت", "انتي", "إنتي"];
const VERDICT_NEXT = ["على", "علي", "عليه", "عليها", "عليهم", "بالإعدام", "بالاعدام", "بالسجن"];
const DEMONSTRATIVE = ["ده", "دي", "دا"];

function stripWa(word: string): string {
  return pythonLength(word) > 3 && (word[0] === "و" || word[0] === "ف") ? word.slice(1) : word;
}

function bareImperfect(word: string, lex: Lexicon): boolean {
  if (BE.has(word)) return true;
  if (
    !BARE_IMPERFECT.test(word) || ELATIVES_NOT_IMPF.has(word) ||
    (NOT_IMPERFECT_END.test(word) && !word.endsWith("وا"))
  ) return false;
  if (NOT_IMPF.has(word)) return false;
  if (lex.isAmbiguous(word)) return lex.defaultKind(word)?.[0] === "impf";
  const mask = lex.tag(word);
  if (mask & NOMINAL) return false;
  if (word[0] === "ا") return Boolean(mask & P1S) && !(mask & P3MS);
  if (mask & (P1S | P23 | PPL | P2FS) || (mask & P3MS && word[0] === "ي")) return true;
  if (mask) return false;
  return "ينتأ".includes(word[0]);
}

function isVerb(word: string, lex: Lexicon): boolean {
  if (!word || PREP.has(word) || SUBJ_PRON.has(word)) return false;
  if (REFL_PREV.has(word) || REFL_PREV.has(stripWa(word))) return true;
  if (verbPerson(word, lex)) return true;
  if (lex.isAmbiguous(word)) {
    const tense = lex.defaultKind(word)?.[0];
    if (tense === "perf" || tense === "impf" || tense === "imp") return true;
  }
  const mask = lex.tag(word);
  if (mask & VERB_PERSONS && !(mask & (NOUN | NPOSS))) return true;
  if (
    word.startsWith("ال") || word.startsWith("وال") || NOT_IMPF.has(word) ||
    ELATIVES_NOT_IMPF.has(word)
  ) return false;
  if (
    (word.endsWith("يت") && pythonLength(word) >= 4) || bareImperfect(word, lex) ||
    bareImperfect(stripWa(word), lex)
  ) return true;
  return VERB_SHAPE.test(word);
}

function sub(ipa: string, reading: string, other: string): string | null {
  return ipa.endsWith(reading) ? ipa.slice(0, ipa.length - reading.length) + other : null;
}

function adjectiveAfter(next: string, lex: Lexicon): boolean {
  if (
    !next || NOUN_NEXT_ADJ_NOT.has(next) || next.startsWith("ال") || next.startsWith("ب") ||
    next.startsWith("ل")
  ) return false;
  if (MASC_ADJ.has(next) || EVALUATIVE.has(next) || COMMON_ADJ.has(next)) return true;
  return Boolean(lex.tag(next) & (ADJF | ADJM | ADJP)) && !isVerb(next, lex);
}

function verbCue(
  key: string,
  prev: string,
  next: string,
  nextCues: boolean,
): boolean {
  if (VERB_SLOT.has(prev) || pronPerson(prev) === "3ms" || MALE_NAMES.has(prev)) return true;
  if ((key === "تعب" || key === "زعل") && STATE_NEXT.has(next)) return true;
  return nextCues && VERB_NEXT.has(next);
}

function nounVerb(
  key: string,
  [noun, verb, fallback, nextCues]: NounVerbEntry,
  ipa: string,
  prev: string,
  next: string,
  lex: Lexicon,
): string | null {
  const adjective = adjectiveAfter(next, lex) || DEMONSTRATIVE.includes(next);
  let nounCue: boolean;
  let verbCued: boolean;
  if (NOUN_SLOT.has(prev) || (fallback !== "v" && adjective)) {
    nounCue = true;
    verbCued = false;
  } else {
    verbCued = verbCue(key, prev, next, nextCues);
    nounCue = !verbCued && adjective;
  }
  if (key === "حب" && !nounCue && bareImperfect(next, lex) && !next.startsWith("أ")) {
    verbCued = true;
  }
  if (nounCue || (!verbCued && fallback === "N")) return sub(ipa, verb, noun);
  if (verbCued) return sub(ipa, noun, verb);
  return null;
}

function nafsSense(
  ipa: string,
  prev: string,
  next: string,
  nextButOne: string,
  lex: Lexicon,
): string | null {
  if (
    PREP.has(prev) || (isVerb(prev, lex) && !DESIRE_PREV.has(prev)) ||
    (DEFINITE.test(prev) && !RELATIVE.includes(prev))
  ) return null;
  const desire = bareImperfect(next, lex) ||
    (FIH.has(next) && !nextButOne.startsWith("ال")) ||
    (next === "في" && (!prev || DESIRE_PREV.has(prev)) && WISH_OBJECTS.includes(nextButOne)) ||
    (next === "في" && WISH_PAST.includes(prev));
  return desire && NAFS_IPA.test(ipa) ? ipa.replace(NAFS_IPA, "nifs$1") : null;
}

function teamsSense(
  word: string,
  ipa: string,
  prev: string,
  next: string,
  nextButOne: string,
  prevIsNumber: boolean,
): string | null {
  if (TEAMS_NEXT_NOT.has(next) || nextButOne === "بين" || nextButOne === "بينهم") return null;
  const feminine = FEMININE.test(next) && !NOT_FEMININE.includes(next);
  const teams = word !== "فرق"
    ? (next.startsWith("ال") && feminine && !DIFF_FEM_HEADS.has(next)) ||
      TEAMS_DEFINITE_NEXT.includes(next) || TEAMS_VERB.test(next) ||
      (next === "اللي" && TEAMS_VERB_AFTER_REL.test(nextButOne)) || ELATIVE.has(prev) ||
      TEAMS_DEFINITE_PREV.includes(prev)
    : (feminine && !next.startsWith("ال") && !TEAMS_NOT_FEMININE.includes(next)) ||
      NUMBER.has(prev) || prevIsNumber || ELATIVE.has(prev) || prev === "ضد" || prev === "قدام";
  return teams ? sub(ipa, "farʔ", "firaʔ") : null;
}

function minuteSense(
  word: string,
  ipa: string,
  prev: string,
  next: string,
  prevIsNumber: boolean,
): string | null {
  const precise = PRECISE_NEXT.has(next) || (PRECISE_PREV.has(prev) && prev !== "دقيقة") ||
    (!word.startsWith("ال") && !word.startsWith("بال") && FEMININE_OR_PLURAL_END.test(prev) &&
      !MINUTE_PREV.has(prev) && !prevIsNumber && !prev.startsWith("ال")) ||
    (word.startsWith("ال") && DEFINITE_FEMININE_OR_PLURAL.test(prev));
  return precise ? null : sub(ipa, "daʔiːʔa", "diʔiːʔa");
}

function feelSense(ipa: string, prev: string, next: string, lex: Lexicon): string | null {
  const felt = (THAT.test(next) && !SECOND_PERSON.includes(next)) ||
    (BI_WORD.test(next) && !isVerb(next, lex)) ||
    (VERB_SLOT.has(prev) && !next.startsWith("ال"));
  return felt ? sub(ipa, "ħess", "ħass") : null;
}

function sense(
  index: number,
  seq: readonly SenseUnit[],
  words: readonly string[],
  ipa: string,
  lex: Lexicon,
): string | null {
  const [word, raw, , clause] = seq[index];
  if (HARAKA.test(raw)) return null;
  const inClause = (at: number) => at >= 0 && at < seq.length && seq[at][3] === clause;
  const prev = inClause(index - 1) ? words[index - 1] : "";
  const next = inClause(index + 1) ? words[index + 1] : "";
  const nextButOne = inClause(index + 2) ? words[index + 2] : "";
  const prevIsNumber = inClause(index - 1) && seq[index - 1][2] === null;
  const nextIsNumber = inClause(index + 1) && seq[index + 1][2] === null;
  const stem = stripWa(word);

  if (NAFS.test(word)) return nafsSense(ipa, prev, next, nextButOne, lex);
  if (stem === "نفس" && TAKE.has(prev) && !next.startsWith("ال") && !nextIsNumber) {
    return sub(ipa, "nafs", "nafas");
  }
  if (stem === "عمر") {
    if (OMR_NEXT.has(next) || OMR_PREV.has(prev) || nextIsNumber) return null;
    return sub(ipa, "ʕomr", "ʕomar");
  }
  if (TEAMS.includes(stem)) return teamsSense(stem, ipa, prev, next, nextButOne, prevIsNumber);
  if (MINUTE.includes(stem)) return minuteSense(stem, ipa, prev, next, prevIsNumber);
  if (stem === "دقيق" || stem === "الدقيق") {
    if (
      FLOUR_NOT.has(prev) || PRECISE_NEXT.has(next) || (stem === "دقيق" && prev.startsWith("ال"))
    ) return null;
    return sub(ipa, "daʔiːʔ", "diʔiːʔ");
  }
  if (word === "جد" && (!next || SERIOUS_NEXT.has(next)) && prev !== "يا") {
    return sub(ipa, "ɡidd", "ɡadd");
  }
  if (stem === "حس" && !FEEL_NOT_PREV.includes(prev)) return feelSense(ipa, prev, next, lex);
  if (stem === "قدر" && next === "الله") return sub(ipa, "ʔidir", "ʔaddar");
  if (stem === "علم" && (FLAG_NEXT.has(next) || FLAG_PREV.has(prev))) {
    return sub(ipa, "ʕelm", "ʕalam");
  }
  if (stem === "عيش" && LIFE.has(next)) return sub(ipa, "ʕeːʃ", "ʕiːʃ");
  if (stem === "مقدم" && (next.startsWith("ال") || PRESENTER_NEXT.has(next))) {
    return sub(ipa, "muʔaddam", "muʔaddim");
  }
  if (stem === "منظم" && next.startsWith("ال")) return sub(ipa, "munɑzzɑm", "munɑzzim");
  if (stem === "حسن" && HUSN_NEXT.has(next)) return sub(ipa, "ħasan", "ħosn");
  if (stem === "الحكم" && (VERDICT_NEXT.includes(next) || prev === "نظام" || prev === "صدر")) {
    return sub(ipa, "ħakam", "ħokm");
  }
  if (stem === "حكم" && REFEREE_NEXT.has(next)) return sub(ipa, "ħokm", "ħakam");
  if ((stem === "شعر" || stem === "الشعر") && (POETRY_PREV.has(prev) || POETRY_NEXT.has(next))) {
    return sub(ipa, "ʃaʕr", "ʃeʕr");
  }
  if (
    stem === "صحي" &&
    ((WOKE_PREV.has(prev) && !PRECISE_NEXT.has(next) && !adjectiveAfter(next, lex)) ||
      (next === "من" && nextButOne === "النوم"))
  ) return sub(ipa, "seħħi", "seħi");
  if (stem === "سبت" && (SAT_PREV.has(prev) || SAT_NEXT.has(next))) {
    return sub(ipa, "sibt", "sabt");
  }
  if (word === "مني" && prev === "يا") return sub(ipa, "minni", "muna");
  if (
    stem === "بص" &&
    ((VERB_SLOT.has(prev) && prev !== "ما") || prev === "وبعدين" || prev === "فـ")
  ) return sub(ipa, "boss", "bɑss");
  if (stem === "قلب" && PRON_ALA.has(next)) return sub(ipa, "ʔalb", "ʔalab");
  const key = NOUN_VERB.has(stem) ? stem : word;
  const entry = NOUN_VERB.get(key);
  return entry ? nounVerb(key, entry, ipa, prev, next, lex) : null;
}

export function senses(seq: readonly SenseUnit[], lex: Lexicon): Map<number, string> {
  const words = seq.map(([word]) => word);
  const out = new Map<number, string>();
  seq.forEach(([, , ipa], index) => {
    if (!ipa) return;
    const reading = sense(index, seq, words, ipa, lex);
    if (reading && reading !== ipa) out.set(index, reading);
  });
  return out;
}
