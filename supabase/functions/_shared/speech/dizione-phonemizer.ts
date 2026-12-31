import { brotliDecompressSync } from "node:zlib";

import { Aligner, type AlignTable } from "./dizione-align.ts";
import { convert, fromText, isArpabet, settleStress } from "./dizione-convert.ts";
import { DizioneHomographs, type HomographData } from "./dizione-homographs.ts";
import { compound, derive, plural } from "./dizione-morphology.ts";
import { DizioneNormalizer, type DizioneWord } from "./dizione-normalize.ts";
import { groups, joinClause, promote, SentenceUnit, stressClause } from "./dizione-sentence.ts";
import type { Phones } from "./dizione-symbols.ts";
import { EXCEPTIONS, FUNCTION_WORDS, LETTERS, NAMES, PHRASES } from "./dizione-tables.ts";
import { type G2pModel, loadG2pModel } from "./g2p.ts";

export type WordSource = "dictionary" | "ending" | "model";
export type SpokenWord = readonly [phones: Phones, source: WordSource];
export type FunctionWord = { kind: string; form: Phones; final: Phones | null };
type Phrase = { kind: string; forms: readonly Phones[]; final: Phones | null };
export type DizioneClause =
  | { readonly kind: "punct"; readonly mark: string }
  | { readonly kind: "clause"; readonly units: SentenceUnit[] };
export type DizionePiece =
  | { readonly kind: "punct"; readonly mark: string }
  | { readonly kind: "words"; readonly words: Phones[] };

type Pronunciation =
  | { kind: "arpabet"; symbols: readonly string[] }
  | { kind: "phones"; phones: Phones };

const ASSETS = new URL("./assets/dizione/", import.meta.url);
const LEIGH = /(?<=[a-z]{2})leigh(?=s?$)/;
const VIRUS = ["viruses", "virus"];
const STRESSED_VOWEL = /[012]$/;
const HYPHEN_PREFIXES: ReadonlyMap<string, string> = new Map([
  ["re", "ɹ ˌiː"],
  ["inter", "ˌɪ n t ɚ"],
]);

let loading: Promise<DizionePhonemizer> | undefined;

export function loadDizione(): Promise<DizionePhonemizer> {
  loading ??= Promise.all([
    Deno.readFile(new URL("lexicon.tsv.br", ASSETS)),
    Deno.readTextFile(new URL("align.json", ASSETS)),
    loadG2pModel(),
    Deno.readTextFile(new URL("homographs.json", ASSETS)),
  ]).then(([lexicon, align, model, homographs]) =>
    new DizionePhonemizer(
      parseLexicon(new TextDecoder().decode(brotliDecompressSync(lexicon))),
      new Aligner(JSON.parse(align) as AlignTable),
      model,
      new DizioneHomographs(JSON.parse(homographs) as HomographData),
    )
  );
  return loading;
}

export function parseLexicon(text: string): ReadonlyMap<string, string> {
  const lexicon = new Map<string, string>();
  for (const line of text.split("\n")) {
    if (!line) continue;
    const tab = line.indexOf("\t");
    if (tab < 0) throw new RangeError("a lexicon line has no tab");
    lexicon.set(line.slice(0, tab), line.slice(tab + 1));
  }
  return lexicon;
}

function pronunciation(text: string): Pronunciation {
  const symbols = text.split(/\s+/).filter((symbol) => symbol !== "");
  return isArpabet(symbols)
    ? { kind: "arpabet", symbols }
    : { kind: "phones", phones: fromText(text) };
}

function spanKey(words: readonly string[]): string {
  return words.join("\n");
}

function longestKey(keys: Iterable<string>): number {
  return Math.max(1, ...[...keys].map((key) => key.split(" ").length));
}

function isPlain(word: DizioneWord): boolean {
  return word.phones === null && !word.spell;
}

function hasStressedVowel(symbols: readonly string[]): boolean {
  return symbols.some((symbol) => STRESSED_VOWEL.test(symbol));
}

export class DizionePhonemizer {
  readonly functions: ReadonlyMap<string, FunctionWord>;
  readonly #exceptions: ReadonlyMap<string, Pronunciation>;
  readonly #letterNames: ReadonlyMap<string, Phones>;
  readonly #phrases: ReadonlyMap<string, Phrase>;
  readonly #phraseLength: number;
  readonly #names: ReadonlyMap<string, readonly Pronunciation[]>;
  readonly #nameStarts: ReadonlySet<string>;
  readonly #nameLength: number;
  readonly #normalizer: DizioneNormalizer;
  readonly #cache = new Map<string, SpokenWord>();

  constructor(
    readonly lexicon: ReadonlyMap<string, string>,
    readonly aligner: Aligner,
    readonly model: G2pModel,
    readonly homographs: DizioneHomographs,
  ) {
    this.#exceptions = new Map(
      [...EXCEPTIONS].map(([word, text]) => [word, pronunciation(text)]),
    );
    this.#letterNames = new Map([...LETTERS].map(([letter, text]) => [letter, fromText(text)]));
    this.functions = new Map(
      [...FUNCTION_WORDS].map(([word, [kind, form, final]]) => [
        word,
        { kind, form: fromText(form), final: final === null ? null : fromText(final) },
      ]),
    );
    this.#phrases = new Map(
      [...PHRASES].map(([words, [kind, forms, final]]) => [
        spanKey(words.split(" ")),
        { kind, forms: forms.map(fromText), final: final === null ? null : fromText(final) },
      ]),
    );
    this.#phraseLength = longestKey(PHRASES.keys());
    this.#names = new Map(
      [...NAMES].map(([words, parts]) => [spanKey(words.split(" ")), parts.map(pronunciation)]),
    );
    this.#nameStarts = new Set([...NAMES.keys()].map((words) => words.split(" ")[0]));
    this.#nameLength = longestKey(NAMES.keys());
    this.#normalizer = new DizioneNormalizer((word) => this.isWord(word));
  }

  forgetWords(): void {
    this.#cache.clear();
  }

  #entry(word: string, entry: Pronunciation): Phones {
    if (entry.kind === "phones") return entry.phones;
    return convert(word, entry.symbols, this.aligner.align(word, entry.symbols));
  }

  known(word: string): Phones | null {
    const exception = this.#exceptions.get(word);
    if (exception !== undefined) return this.#entry(word, exception);
    const text = this.lexicon.get(word);
    return text !== undefined ? fromText(text) : null;
  }

  ordinary(word: string): Phones | null {
    if (
      word.length < 3 ||
      !["s", "es", "ed", "ing"].some((ending) => this.lexicon.has(word + ending))
    ) {
      return null;
    }
    return this.known(word);
  }

  guess(word: string): Phones {
    const spelling = this.model.spellable(word);
    const symbols = this.model.predict(spelling);
    symbols.forEach((symbol, k) => {
      const nearVowel = [k - 1, k + 1].some((j) =>
        j >= 0 && j < symbols.length && STRESSED_VOWEL.test(symbols[j])
      );
      if (symbol === "R" && !nearVowel) symbols[k] = "ER0";
    });
    if (!hasStressedVowel(symbols)) return this.spell(word);
    return promote(convert(spelling, symbols, this.aligner.align(spelling, symbols)));
  }

  spell(letters: string): Phones {
    const possessive = letters.toLowerCase().endsWith("'s");
    const spelled = (possessive ? letters.slice(0, -2) : letters).toLowerCase();
    const names = [...spelled].flatMap((letter) => {
      const name = this.#letterNames.get(letter);
      return name === undefined ? [] : [name];
    });
    const out = names.flatMap((name, index) =>
      name.map(([phone, stress]) =>
        [phone, stress && index < names.length - 1 ? 2 : stress] as const
      )
    );
    return possessive && out.length ? plural(out) : out;
  }

  isWord(word: string): boolean {
    return this.lexicon.has(word) || this.functions.has(word) || this.#exceptions.has(word);
  }

  fromParts(word: string): SpokenWord | null {
    if (word.endsWith("'s") && word.length > 3) {
      const found = this.fromParts(word.slice(0, -2));
      return found && [plural(found[0]), found[1]];
    }
    if (LEIGH.test(word)) return this.word(word.replace(LEIGH, "ley"));
    for (const tail of VIRUS) {
      const second = word.endsWith(tail) && word.length - tail.length > 2 ? this.known(tail) : null;
      if (second !== null) {
        const [first, source] = this.word(word.slice(0, -tail.length));
        const phones = promote(settleStress(compound(first, second)));
        return [phones, source === "model" ? "model" : "ending"];
      }
    }
    return null;
  }

  word(word: string): SpokenWord {
    const cached = this.#cache.get(word);
    if (cached !== undefined) return cached;
    let spoken: SpokenWord | null = null;
    const known = this.known(word);
    if (known !== null) spoken = [known, "dictionary"];
    if (spoken === null) {
      const derived = derive(word, (w) => this.known(w), (w) => this.ordinary(w));
      if (derived !== null) spoken = [settleStress(derived), "ending"];
    }
    spoken ??= this.fromParts(word);
    if (spoken === null && word.endsWith("'s") && word.length > 3) {
      spoken = [plural(this.guess(word.slice(0, -2))), "model"];
    }
    spoken ??= [this.guess(word), "model"];
    this.#cache.set(word, spoken);
    return spoken;
  }

  #units(words: readonly DizioneWord[], places: readonly number[], written: readonly string[]) {
    const units: SentenceUnit[] = [];
    let index = 0;
    while (index < words.length) {
      const token = words[index];
      if (token.phones !== null) {
        units.push(new SentenceUnit(token.text, token.phones, "p", null, token.attach, "inline"));
      } else if (token.spell) {
        units.push(
          new SentenceUnit(token.text, this.spell(token.text), "p", null, token.attach, "letters"),
        );
      } else {
        const nameSize = this.#nameStarts.has(token.text) ? this.#name(words, index) : 0;
        if (nameSize) {
          const key = words.slice(index, index + nameSize).map((word) => word.text);
          const entries = this.#names.get(spanKey(key))!;
          key.forEach((text, position) =>
            units.push(
              new SentenceUnit(
                text,
                this.#entry(text, entries[position]),
                "p",
                null,
                token.attach && position === 0,
                "name",
              ),
            )
          );
          index += nameSize;
          continue;
        }
        const phraseSize = this.#phrase(words, index);
        if (phraseSize) {
          const key = words.slice(index, index + phraseSize).map((word) => word.text);
          const { kind, forms, final } = this.#phrases.get(spanKey(key))!;
          if (forms.length === 1) {
            units.push(
              new SentenceUnit(key.join(" "), forms[0], kind, final, token.attach, "phrase"),
            );
          } else {
            key.forEach((text, position) =>
              units.push(
                new SentenceUnit(
                  text,
                  forms[position],
                  kind,
                  null,
                  token.attach && position === 0,
                  "phrase",
                ),
              )
            );
          }
          index += phraseSize;
          continue;
        }
        units.push(this.#unit(words, index, places, written));
      }
      index += 1;
    }
    return units;
  }

  #unit(
    words: readonly DizioneWord[],
    index: number,
    places: readonly number[],
    written: readonly string[],
  ): SentenceUnit {
    const token = words[index];
    const prefix = HYPHEN_PREFIXES.get(token.text);
    const next = words[index + 1];
    if (prefix !== undefined && next !== undefined && next.attach && isPlain(next)) {
      return new SentenceUnit(token.text, fromText(prefix), "c", null, token.attach, "prefix");
    }
    if (
      written.length && this.homographs.covers(token.text) && !this.#exceptions.has(token.text)
    ) {
      const [text, ending] = this.homographs.pronounce(
        token.text,
        written,
        places[index],
        token.attach,
      );
      const phones = ending ? plural(fromText(text)) : fromText(text);
      return new SentenceUnit(token.text, phones, "c", null, token.attach, "homograph");
    }
    const functionWord = this.functions.get(token.text);
    if (functionWord !== undefined) {
      const { kind, form, final } = functionWord;
      return new SentenceUnit(token.text, form, kind, final, token.attach, "function");
    }
    const [phones, source] = this.word(token.text);
    return new SentenceUnit(token.text, phones, "c", null, token.attach, source);
  }

  #name(words: readonly DizioneWord[], index: number): number {
    for (let size = Math.min(this.#nameLength, words.length - index); size > 1; size--) {
      const span = words.slice(index, index + size);
      if (
        this.#names.has(spanKey(span.map((word) => word.text))) && span.every(isPlain) &&
        !span.slice(1).some((word) => word.attach)
      ) {
        return size;
      }
    }
    return 0;
  }

  #phrase(words: readonly DizioneWord[], index: number): number {
    for (let size = Math.min(this.#phraseLength, words.length - index); size > 1; size--) {
      const span = words.slice(index, index + size);
      if (
        span.slice(1).every((word) => isPlain(word) && !word.attach) && isPlain(span[0]) &&
        this.#phrases.has(spanKey(span.map((word) => word.text)))
      ) {
        return size;
      }
    }
    return 0;
  }

  analyse(text: string): DizioneClause[] {
    const stream = this.#normalizer.tokens(text);
    const written = stream.map((token) =>
      token.kind === "punct" ? token.mark : (token.raw || token.text || "x")
    );
    const out: DizioneClause[] = [];
    let words: DizioneWord[] = [];
    let places: number[] = [];
    const flush = () => {
      if (!words.length) return;
      const units = this.#units(words, places, written);
      stressClause(units);
      joinClause(units);
      out.push({ kind: "clause", units });
      words = [];
      places = [];
    };
    stream.forEach((token, place) => {
      if (token.kind === "punct") {
        flush();
        out.push({ kind: "punct", mark: token.mark });
      } else {
        words.push(token);
        places.push(place);
      }
    });
    flush();
    return out;
  }

  pieces(text: string): DizionePiece[] {
    return this.analyse(text).map((clause) =>
      clause.kind === "punct" ? clause : { kind: "words", words: groups(clause.units) }
    );
  }

  english(run: string): Phones[] {
    return this.pieces(run).flatMap((piece) => piece.kind === "words" ? piece.words : []);
  }
}
