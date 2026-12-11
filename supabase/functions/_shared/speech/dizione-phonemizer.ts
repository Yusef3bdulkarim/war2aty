import { brotliDecompressSync } from "node:zlib";

import { Aligner, type AlignTable } from "./dizione-align.ts";
import { convert, fromText, isArpabet, settleStress } from "./dizione-convert.ts";
import { DizioneHomographs, type HomographData } from "./dizione-homographs.ts";
import { compound, derive, plural } from "./dizione-morphology.ts";
import { promote } from "./dizione-sentence.ts";
import type { Phones } from "./dizione-symbols.ts";
import { EXCEPTIONS, FUNCTION_WORDS, LETTERS } from "./dizione-tables.ts";
import { type G2pModel, loadG2pModel } from "./g2p.ts";

export type WordSource = "dictionary" | "ending" | "model";
export type SpokenWord = readonly [phones: Phones, source: WordSource];
export type FunctionWord = { kind: string; form: Phones; final: Phones | null };

type Pronunciation =
  | { kind: "arpabet"; symbols: readonly string[] }
  | { kind: "phones"; phones: Phones };

const ASSETS = new URL("./assets/dizione/", import.meta.url);
const LEIGH = /(?<=[a-z]{2})leigh(?=s?$)/;
const VIRUS = ["viruses", "virus"];
const STRESSED_VOWEL = /[012]$/;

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

function hasStressedVowel(symbols: readonly string[]): boolean {
  return symbols.some((symbol) => STRESSED_VOWEL.test(symbol));
}

export class DizionePhonemizer {
  readonly functions: ReadonlyMap<string, FunctionWord>;
  readonly #exceptions: ReadonlyMap<string, Pronunciation>;
  readonly #letterNames: ReadonlyMap<string, Phones>;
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
}
