import type { Unit } from "./analyse.ts";
import { type Lexicon, P1S, P23, P3MS, PPL } from "./lexicon.ts";
import { prepareWord, stripMarkup } from "./postprocess.ts";
import { PYTHON_WHITESPACE } from "./python-text.ts";
import { bare } from "./read-numbers.ts";
import { MSA_HOSTS } from "./voice-tables.ts";

export type SayWord = (word: string) => string;
export type VoiceUnit = Pick<Unit, "text" | "fixed" | "numeric" | "ipa" | "unstressed">;

const SUFFIX_HARAKA = /(?<=[كت])[\u064E\u064F\u0650\u0652]$/;
const LETTER_NAME = /(?:^|ʔ|l)ˈ?alif$|mɑʔsˤˈuːrɑ|mamdˈuːda|mɑrbˈuːtˤ?ɑ/;
const BARE_ALEF = /^((?:و|ف|ب|ك|ل)?(?:ال|لل)?)ا/;
const HAMZATED_ALEFS = ["آ", "إ", "أ"];

const MSA_FUTURE = /^س[يتنأ][\u0621-\u064A]{2,}$/;
const IMPERFECT_TAGS = P3MS | P23 | P1S | PPL;
const IMPERFECT_PREFIX = /^([jtn])[ie]/;
const HAMZA = /[أإآؤئء]/;
const GLOTTAL_RUN = /ʔ+/g;

const ARTICLE_BEFORE_HAMZA = /^(?:و|ف|ب|ك)?(?:ال|لل)[أإآ]/;
const ARTICLE_BEFORE_VOWEL = /^(ʔ?[ie]l|(?:w[iuo]|fi|fa|bi|ka|li)l)(?=[aeiouɑ])/;

const SPACE = new RegExp(`[${PYTHON_WHITESPACE}]`, "u");
const VOICE_PHONES = /^[btdkɡqʔfvpszʃʒxɣħʕhmnlrwjaiueoɑː]+$/;
const STRESS_MARK = /[ˈˌ]/;
const UNSTRESSED_AND = new Set(["wi", "wu"]);

function isMsaFuture(word: string, lex: Lexicon): boolean {
  if (!MSA_FUTURE.test(word)) return false;
  const host = word.slice(1);
  if (MSA_HOSTS.has(host)) return true;
  return (lex.tag(host) & IMPERFECT_TAGS) !== 0 && lex.tag(word) === 0 && !lex.isAmbiguous(word);
}

function futureIpa(word: string, hostIpa: string): string {
  const host = hostIpa.replace(IMPERFECT_PREFIX, "$1a");
  const stem = host.slice(1);
  const qafs = word.split("ق").length - 1;
  const everyGlottalIsQaf = !HAMZA.test(word.slice(2)) &&
    qafs === (stem.match(GLOTTAL_RUN)?.length ?? 0);
  return "sa" + (everyGlottalIsQaf ? host[0] + stem.replaceAll("ʔ", "q") : host);
}

function respellings(word: string): string[] {
  const spellings = BARE_ALEF.test(word)
    ? HAMZATED_ALEFS.map((alef) => word.replace(BARE_ALEF, `$1${alef}`))
    : [];
  if (word.endsWith("ى")) spellings.push(word.slice(0, -1) + "ي");
  if (word.endsWith("ة")) {
    spellings.push(...[word, ...spellings].map((spelling) => spelling.slice(0, -1) + "ه"));
  }
  return spellings;
}

function readingOf(word: string, say: SayWord): string[] {
  const read = (spelling: string) => say(spelling).split(SPACE);
  const isSpelledOut = (reading: string[]) => reading.some((ipa) => LETTER_NAME.test(ipa));
  const reading = read(word);
  if (word.length === 1 || !isSpelledOut(reading)) return reading;
  for (const spelling of respellings(word)) {
    const respelled = read(spelling);
    if (!isSpelledOut(respelled)) return respelled;
  }
  return reading;
}

function readWord(unit: VoiceUnit, lex: Lexicon, say: SayWord): void {
  const word = bare(unit.text);
  const asked = SUFFIX_HARAKA.test(unit.text) ? word : unit.text;
  const isFuture = isMsaFuture(word, lex);
  const spoken = readingOf(isFuture ? asked.slice(1) : asked, say)
    .filter((ipa) => VOICE_PHONES.test(stripMarkup(ipa)));
  unit.ipa = spoken.map(prepareWord);
  unit.unstressed = new Set(spoken.flatMap((ipa, i) => STRESS_MARK.test(ipa) ? [] : [i]));
  if (unit.ipa.length !== 1) return;
  if (isFuture) unit.ipa[0] = futureIpa(word, unit.ipa[0]);
  if (word.endsWith("ي")) unit.ipa[0] = unit.ipa[0].replace(/e$/, "i");
  if (ARTICLE_BEFORE_HAMZA.test(unit.text)) {
    unit.ipa[0] = unit.ipa[0].replace(ARTICLE_BEFORE_VOWEL, "$1ʔ");
  }
}

function readSlot(unit: VoiceUnit): void {
  unit.ipa = unit.ipa.map(prepareWord);
  unit.unstressed = new Set(
    unit.ipa.flatMap((ipa, i) => unit.numeric && UNSTRESSED_AND.has(ipa) ? [i] : []),
  );
}

export function readUnits(units: Iterable<VoiceUnit>, lex: Lexicon, say: SayWord): void {
  for (const unit of units) {
    if (unit.fixed) readSlot(unit);
    else readWord(unit, lex, say);
  }
}
