import { cleanText } from "./clean-text.ts";
import { CONSONANT_PHONES, type Phones, VOWEL_PHONES } from "./dizione-symbols.ts";
import { PYTHON_WHITESPACE, pythonStrip } from "./python-text.ts";
import { articlePhones, type Run, runs } from "./runs.ts";

export type Phrase = readonly [text: string, closingMark: string];
export type SpokenPhone = readonly [phone: string, stress: number, optional: boolean];
export type RunReaders = {
  arabic(runs: readonly string[], context: string): readonly string[];
  english(run: string): readonly Phones[];
};
export type Phonemized = {
  readonly tokens: readonly number[];
  readonly stress: readonly number[];
  readonly optional: readonly boolean[];
};

const BOS = "<bos>";
const EOS = "<eos>";
const WORD_GAP = "<sp>";
const UNKNOWN = "<unk>";
const SPECIALS = ["<pad>", BOS, EOS, WORD_GAP, UNKNOWN];
const PUNCTUATION = [",", ".", "?", "!", ";", ":", "…"];
const ARABIC_CONSONANTS = [..."btdkɡqʔfvpszʃʒxɣħʕhmnlrwj"];
const ARABIC_VOWELS = ["a", "aː", "i", "iː", "u", "uː", "e", "eː", "o", "oː", "ɑ", "ɑː"];
const PHONES: ReadonlySet<string> = new Set([
  ...ARABIC_CONSONANTS,
  ...CONSONANT_PHONES,
  ...ARABIC_VOWELS,
  ...VOWEL_PHONES,
]);
export const SYMBOLS: readonly string[] = [...SPECIALS, ...PUNCTUATION, ...PHONES];
const TOKEN_OF: ReadonlyMap<string, number> = new Map(
  SYMBOLS.map((symbol, token) => [symbol, token]),
);

const LATIN_WORD_OR_TATWEEL = /[A-Za-z][A-Za-z0-9'.]*|ـ/g;
const SPACE_RUN = new RegExp(`[${PYTHON_WHITESPACE}]+`, "gu");
const PAUSE = /([،,.؟?!:;؛…])/;
const READABLE = /[ء-يٱA-Za-z0-9]/;
const WRITTEN_MARK: ReadonlyMap<string, string> = new Map([["،", ","], ["؟", "?"], ["؛", ";"]]);
const STRESS_MARK: ReadonlyMap<string, number> = new Map([["ˈ", 1], ["ˌ", 2]]);
const IPA_PART = /([ˈˌ])|ː|(.)(ː?)/gu;
const ARABIC_VOWEL_LETTERS = new Set("aiueoɑ");
const DOUBLED_WHEN_LONG = new Set(ARABIC_CONSONANTS);
const STANDALONE_CONJUNCTION: ReadonlyMap<string, readonly string[]> = new Map([
  ["و", ["w", "i"]],
  ["ف", ["f", "a"]],
]);
const NOT_BEFORE_A_GAP_OR_MARK = new Set([BOS, ...PUNCTUATION]);

export function arabicText(text: string): string {
  return pythonStrip(text.replace(LATIN_WORD_OR_TATWEEL, " ").replace(SPACE_RUN, " "));
}

export function splitPhrases(text: string): Phrase[] {
  const parts = cleanText(text).split(PAUSE);
  const phrases: Phrase[] = [];
  for (let i = 0; i < parts.length; i += 2) {
    const phrase = pythonStrip(parts[i]);
    if (READABLE.test(phrase)) phrases.push([phrase, parts[i + 1] ?? ""]);
  }
  return phrases;
}

export function tokenizeIpa(ipa: string): SpokenPhone[][] {
  return ipa.split(SPACE_RUN).map(wordPhones).filter((word) => word.length > 0);
}

export function phonemize(text: string, readers: RunReaders): Phonemized | null {
  const phrases = splitPhrases(text).map(([phrase, mark]) => ({ phraseRuns: runs(phrase), mark }));
  const arabicRuns = phrases.flatMap(({ phraseRuns }) => phraseRuns)
    .flatMap((run) => run.kind === "ar" ? [run.text] : []);
  const arabicIpa = arabicRuns.length ? readers.arabic(arabicRuns, arabicText(text)) : [];
  const line = new TokenLine();
  let arabicRead = 0;
  for (const { phraseRuns, mark } of phrases) {
    let phraseInitial = true;
    for (const run of phraseRuns) {
      const words = run.kind === "ar"
        ? arabicWords(run.text, arabicIpa[arabicRead++], phraseInitial)
        : englishWords(run, readers.english(run.text), phraseInitial);
      for (const word of words) line.addWord(word);
      if (words.length > 0) phraseInitial = false;
    }
    if (mark) line.addMark(WRITTEN_MARK.get(mark) ?? mark);
  }
  return line.close();
}

class TokenLine {
  readonly #symbols: string[] = [];
  readonly #stress: number[] = [];
  readonly #optional: boolean[] = [];

  constructor() {
    this.#add(BOS);
  }

  addWord(word: readonly SpokenPhone[]): void {
    if (this.#isOpen()) this.#add(WORD_GAP);
    for (const [phone, stress, optional] of word) {
      if (PHONES.has(phone)) this.#add(phone, stress, optional);
      else this.#add(UNKNOWN);
    }
  }

  addMark(mark: string): void {
    if (this.#isOpen()) this.#add(mark);
  }

  close(): Phonemized | null {
    if (!this.#symbols.some((symbol) => PHONES.has(symbol))) return null;
    this.#add(EOS);
    return {
      tokens: this.#symbols.map((symbol) => TOKEN_OF.get(symbol)!),
      stress: this.#stress,
      optional: this.#optional,
    };
  }

  #isOpen(): boolean {
    return !NOT_BEFORE_A_GAP_OR_MARK.has(this.#symbols.at(-1)!);
  }

  #add(symbol: string, stress = 0, optional = false): void {
    this.#symbols.push(symbol);
    this.#stress.push(stress);
    this.#optional.push(optional);
  }
}

function wordPhones(word: string): SpokenPhone[] {
  const phones: SpokenPhone[] = [];
  let stress = 0;
  for (const [, mark, letter, long] of word.matchAll(IPA_PART)) {
    if (mark) {
      stress = STRESS_MARK.get(mark)!;
    } else if (ARABIC_VOWEL_LETTERS.has(letter)) {
      phones.push([letter + long, stress, false]);
      stress = 0;
    } else if (letter) {
      phones.push([letter, 0, false]);
      if (long && DOUBLED_WHEN_LONG.has(letter)) phones.push([letter, 0, false]);
    }
  }
  return phones;
}

function arabicWords(run: string, ipa: string, phraseInitial: boolean): SpokenPhone[][] {
  const [first, ...rest] = tokenizeIpa(ipa);
  if (!first) return [];
  const conjunction = STANDALONE_CONJUNCTION.get(run.split(SPACE_RUN)[0]);
  if (conjunction) return [conjunction.map((phone): SpokenPhone => [phone, 0, false]), ...rest];
  const startsWithWasl = !phraseInitial && run.startsWith("ا") && first.length > 1 &&
    first[0][0] === "ʔ";
  return [startsWithWasl ? withOptionalStart(first) : first, ...rest];
}

function withOptionalStart(word: readonly SpokenPhone[]): SpokenPhone[] {
  return word.map(([phone, stress], i) => [phone, stress, i < 2]);
}

function englishWords(
  { article }: Extract<Run, { kind: "en" }>,
  spoken: readonly Phones[],
  phraseInitial: boolean,
): SpokenPhone[][] {
  const words = spoken.map((word) =>
    word.map(([phone, stress]): SpokenPhone => [phone, stress, false])
  );
  if (article && words[0]?.length) {
    const said = articlePhones(article, words[0][0][0], phraseInitial);
    words[0] = [
      ...said.map(([phone, optional]): SpokenPhone => [phone, 0, optional]),
      ...words[0],
    ];
  }
  return words.filter((word) => word.length > 0);
}
