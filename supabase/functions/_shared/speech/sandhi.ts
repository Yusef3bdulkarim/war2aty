import type { Unit } from "./analyse.ts";
import { EVALUATIVE, MALE_NAMES, MASC_ADJ, pronPerson, VERB_TAGS, verbPerson } from "./gender.ts";
import { NAME_WORDS } from "./gender-tables.ts";
import { ADJF, ADJM, ADJP, type Lexicon, NOUN, NPOSS, P3MS } from "./lexicon.ts";
import { FEMALE_NAMES } from "./names.ts";
import { CONSTRUCT } from "./numbers.ts";
import { PYTHON_WHITESPACE, pythonLength } from "./python-text.ts";
import { bare } from "./read-numbers.ts";
import {
  ADJ_HEADS,
  ADJ_PARTNERS,
  COLLOCATIONS,
  DAY_NAMES,
  DEF_ADVERBS,
  ELATIVES,
  FUNCTION,
  HUNDRED_WORDS,
  IDIOMS,
  KIN,
  NEG,
  NOT_NOUN,
  NOT_PARTNER,
  NUMBER_HEADS,
  NUMERAL,
  ORDINAL_ADJ,
  PARTNERS,
  PLACES,
  PREDICATE_BEFORE,
  QUANT_BEFORE,
  T_NOUNS,
  TYPE_HEADS,
  VERBISH,
  WALA_NEXT,
} from "./sandhi-tables.ts";

export { PARTNERS };

export type SandhiUnit = Pick<Unit, "text" | "fixed" | "ipa" | "prefix" | "numeric">;

const NOT_SPACE = `[^${PYTHON_WHITESPACE}]`;
const ADJECTIVE = ADJF | ADJM | ADJP;
const NOUN_OR_POSSESSED = NOUN | NPOSS;
const PERSON_BUT_3MS = VERB_TAGS & ~P3MS;

const LEADING_WA_FA = /^[وف]/;
const ADJECTIVE_SHAPE = new RegExp(
  `^(?:${NOT_SPACE}{2,}ان[ةه]|م${NOT_SPACE}{2,}[ةه]|${NOT_SPACE}{2,}ين)$`,
  "u",
);
const FEMININE_END = /[ةه]$/;
const DEFINITE = /^[وف]?[بكل]?(?:ال|لل)/;
const VERB_PREFIX = /^[وف]?(?:ي|هي|بي|هت|بت|هن|بن|حي|حت|م)/;
const ELATIVE_SHAPE = new RegExp(`^[وف]?[أا]${NOT_SPACE}{3}$`, "u");
const NOT_TYPE_PARTNER_START = /^[وفبل]/;
const NOT_TYPE_PARTNER_END = /(?:ية|يه|ين)$/;

const SHORT_A_END = /[aɑ]$/;
const LONG_A_H_END = /[aɑ]ːh$/;
const PHARYNGEAL_A_END = /[ħʕ][aɑ]$/;
const EMPHATIC_FEMININE_END = /[صضطظ][ةه]$/;

const CONJUNCTION = /^w[iuo]/;
const VOWEL_END = /[aeiouɑ]ː?$/;
const GLOTTAL_ARTICLE = /^ʔ[ie]/;
const ARTICLE = /^ʔ?[ie](?:l|([^aeiouɑː])\1)(.+)$/u;
const VOWEL_START = /^[aeiouɑ]/;
const WASL_START = /^[ie][^aeiouɑːˈˌʔ][^aeiouɑːˈˌ]/u;

const OR_NOT_OR_WHAT: readonly string[] = ["لأ", "لا", "لاء", "إيه", "ايه", "أيه"];
const A_LITTLE: readonly string[] = ["شوية", "شويه"];
const THE_HOUR: readonly string[] = ["الساعة", "الساعه"];
const PARTS_OF_DAY: readonly string[] = ["يوم", "ليلة", "ليله", "صباح"];
const NEAR_DAYS: readonly string[] = ["بكرة", "بكره", "امبارح", "إمبارح"];
const FINITE_TENSES: readonly string[] = ["perf", "impf", "imp"];

function singleSpokenWord(unit: SandhiUnit | undefined): string | null {
  return unit && !unit.fixed && unit.ipa.length === 1 ? bare(unit.text) : null;
}

function hundreds(word: string, ipa: string): string | null {
  const alone = HUNDRED_WORDS.get(word);
  if (alone) return alone;
  const joined = word.startsWith("و") ? HUNDRED_WORDS.get(word.slice(1)) : undefined;
  return joined ? (CONJUNCTION.exec(ipa)?.[0] ?? "") + joined : null;
}

function isCountedAfterFive(word: string): boolean {
  return pythonLength(word) >= 3 && !word.startsWith("ال") && !FUNCTION.has(word);
}

export function numerals(units: readonly SandhiUnit[]): void {
  for (const [i, unit] of units.entries()) {
    const word = singleSpokenWord(unit);
    if (word === null) continue;
    const hundred = hundreds(word, unit.ipa[0]);
    if (hundred) {
      unit.ipa = [hundred];
      continue;
    }
    const count = NUMERAL.get(word);
    const counted = singleSpokenWord(units[i + 1]);
    if (count === undefined || counted === null) continue;
    const linkedNoun = T_NOUNS.get(counted);
    if (linkedNoun) units[i + 1].ipa = [linkedNoun];
    if (linkedNoun || (word === "خمس" && isCountedAfterFive(counted))) {
      unit.ipa = [CONSTRUCT[count]];
    }
  }
}

function isNegation(word: string): boolean {
  if (NEG.has(word)) return true;
  if (!word.startsWith("م") || !word.endsWith("ش")) return false;
  return pythonLength(word) >= (word.endsWith("يش") ? 5 : 4);
}

export function walla(units: readonly SandhiUnit[]): void {
  const words = units.map((unit) => bare(unit.text));
  for (const [i, unit] of units.entries()) {
    if (singleSpokenWord(unit) !== "ولا") continue;
    const next = words[i + 1] ?? "";
    const negates = !OR_NOT_OR_WHAT.includes(next) &&
      (WALA_NEXT.has(next) || words.slice(0, i).some(isNegation));
    unit.ipa = [negates ? "wala" : "walla"];
  }
}

function withoutArticleVowel(ipa: string): string {
  const article = ARTICLE.exec(ipa);
  if (!article) return ipa;
  const [, doubled, host] = article;
  if (doubled) return doubled + doubled + host;
  return VOWEL_START.test(host) && !WASL_START.test(host) ? `lʔ${host}` : `l${host}`;
}

export function elideArticle(units: readonly SandhiUnit[]): void {
  for (let i = 1; i < units.length; i++) {
    const unit = units[i];
    const previous = units[i - 1].ipa.at(-1);
    if (!unit.ipa.length || previous === undefined) continue;
    if (!bare(unit.text).startsWith("ال") && !(unit.fixed && unit.prefix === "ال")) continue;
    unit.ipa[0] = VOWEL_END.test(previous)
      ? withoutArticleVowel(unit.ipa[0])
      : unit.ipa[0].replace(GLOTTAL_ARTICLE, (start) => start.slice(1));
  }
}

export function isAdjective(word: string, lex: Lexicon): boolean {
  const host = pythonLength(word) > 4 ? word.replace(LEADING_WA_FA, "") : word;
  if (EVALUATIVE.has(host) || MASC_ADJ.has(host) || ORDINAL_ADJ.has(host)) return true;
  const tag = lex.tag(host);
  if (tag & ADJECTIVE || lex.adjectives.has(host)) return true;
  return ADJECTIVE_SHAPE.test(host) && !(tag & NOUN_OR_POSSESSED);
}

function isNoVerbOr3ms(word: string, lex: Lexicon): boolean {
  const person = verbPerson(word, lex);
  return person === null || person === "3ms";
}

function isBadPartner(word: string, lex: Lexicon): boolean {
  if (NOT_PARTNER.has(word) || ELATIVES.has(word)) return true;
  if (FEMININE_END.test(word)) return false;
  if (lex.isAmbiguous(word) && lex.voiceIsOther(word)) return false;
  if (lex.tag(word) & PERSON_BUT_3MS) return true;
  return !isNoVerbOr3ms(word, lex);
}

function isLongAh(word: string, ipa: string): boolean {
  return LONG_A_H_END.test(ipa) && word.endsWith("ة");
}

function isConstructHead(word: string, ipa: string, next: string): boolean {
  if (!FEMININE_END.test(word) || pythonLength(word) < 3) return false;
  if (DEFINITE.test(word) || word.includes(" ")) return false;
  if (NOT_NOUN.has(word) && !(ADJ_HEADS.has(word) && ADJ_PARTNERS.has(next))) return false;
  if (!SHORT_A_END.test(ipa) && !isLongAh(word, ipa)) return false;
  return !(word.endsWith("ه") && (pythonLength(word) <= 3 || VERB_PREFIX.test(word)));
}

function opensPredicate(previous: string, word: string, lex: Lexicon): boolean {
  return previous === "يا" || PREDICATE_BEFORE.has(previous) || QUANT_BEFORE.has(previous) ||
    IDIOMS.has(`${previous} ${word}`) ||
    (ELATIVE_SHAPE.test(previous) && !lex.isAmbiguous(previous) && !lex.tag(previous));
}

function isAdverbialALittle(
  previous: string,
  word: string,
  next: SandhiUnit,
  lex: Lexicon,
): boolean {
  if (!A_LITTLE.includes(word)) return false;
  if (!verbPerson(previous, lex) && !VERBISH.has(previous)) return false;
  const partner = bare(next.text);
  return next.fixed || partner.startsWith("ال") ||
    isAdjective(partner, lex) || verbPerson(partner, lex) !== null || lex.isAmbiguous(partner);
}

function neverStartsPartner(word: string): boolean {
  return pronPerson(word) !== null || FUNCTION.has(word) ||
    (word.startsWith("و") && pythonLength(word) > 2);
}

function isTimeAdverbial(word: string, after: SandhiUnit | undefined): boolean {
  const next = after ? bare(after.text) : "";
  if (THE_HOUR.includes(word)) return after?.numeric === true || DEF_ADVERBS.has(next);
  if (NEAR_DAYS.includes(word)) return true;
  return PARTS_OF_DAY.includes(word) &&
    (!next || DEF_ADVERBS.has(next) || DAY_NAMES.has(next));
}

function isPersonName(word: string): boolean {
  return (FEMALE_NAMES.has(word) || MALE_NAMES.has(word)) && !NAME_WORDS.has(word);
}

function isMeasured(word: string, lex: Lexicon): boolean {
  return pythonLength(word) >= 2 && !LEADING_WA_FA.test(word) && !isAdjective(word, lex) &&
    !isBadPartner(word, lex);
}

function namesKind(word: string, lex: Lexicon): boolean {
  if (pythonLength(word) < 2 || NOT_TYPE_PARTNER_START.test(word)) return false;
  if (NOT_TYPE_PARTNER_END.test(word) || DEF_ADVERBS.has(word)) return false;
  if (isAdjective(word, lex) && !word.endsWith("ي")) return false;
  if (!isNoVerbOr3ms(word, lex) || isBadPartner(word, lex)) return false;
  return !(lex.isAmbiguous(word) && FINITE_TENSES.includes(lex.defaultKind(word)?.[0] ?? ""));
}

function takesPartner(
  head: string,
  next: SandhiUnit,
  after: SandhiUnit | undefined,
  lex: Lexicon,
): boolean {
  if (next.fixed) {
    return next.numeric
      ? !next.prefix && NUMBER_HEADS.has(head)
      : PARTNERS.has(head) || next.prefix === "ال";
  }
  const partner = bare(next.text);
  if (isTimeAdverbial(partner, after)) return false;
  if (partner.startsWith("ال") && !DEF_ADVERBS.has(partner)) {
    return !NOT_NOUN.has(head) || (ADJ_HEADS.has(head) && ADJ_PARTNERS.has(partner));
  }
  if (PLACES.has(partner) || isPersonName(partner) || KIN.has(partner)) return true;
  if (COLLOCATIONS.get(head)?.has(partner)) return true;
  if (lex.tag(partner) & NPOSS && !isAdjective(partner, lex)) return true;
  if (PARTNERS.has(head)) return isMeasured(partner, lex);
  return TYPE_HEADS.has(head) && namesKind(partner, lex);
}

function inConstruct(word: string, ipa: string): string {
  const stem = ipa.slice(0, -1);
  if (isLongAh(word, ipa)) return stem + "t";
  const lowered = PHARYNGEAL_A_END.test(ipa) || EMPHATIC_FEMININE_END.test(word);
  return stem + (lowered ? "et" : "it");
}

export function constructState(units: readonly SandhiUnit[], lex: Lexicon): void {
  for (let i = 0; i + 1 < units.length; i++) {
    const unit = units[i];
    const next = units[i + 1];
    if (unit.fixed || !unit.ipa.length || !next.ipa.length) continue;
    const word = bare(unit.text);
    const partner = bare(next.text);
    const last = unit.ipa.length - 1;
    if (!isConstructHead(word, unit.ipa[last], partner)) continue;
    const previous = i ? bare(units[i - 1].text) : "";
    if (opensPredicate(previous, word, lex)) continue;
    if (isAdverbialALittle(previous, word, next, lex) || neverStartsPartner(partner)) continue;
    const head = pythonLength(word) > 4 ? word.replace(LEADING_WA_FA, "") : word;
    if (!takesPartner(head, next, units[i + 2], lex)) continue;
    unit.ipa[last] = inConstruct(word, unit.ipa[last]);
  }
}
