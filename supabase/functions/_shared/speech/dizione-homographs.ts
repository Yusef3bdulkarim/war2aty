import { HOMOGRAPH_RULES } from "./dizione-tables.ts";
import { isPythonAlpha, isPythonDigit, isPythonUpper, pythonFloatSum } from "./python-text.ts";

export type HomographSense = {
  readonly id: string;
  readonly role: string;
  readonly phones: string;
};
export type HomographData = {
  readonly words: Readonly<Record<string, RawEntry>>;
  readonly pooled: { readonly bias: number; readonly weights: Readonly<Record<string, number>> };
  readonly plural_bases: readonly string[];
};
type RawEntry = {
  readonly senses: readonly HomographSense[];
  readonly model:
    | {
      readonly kind: "noun-verb";
      readonly bias: number;
      readonly weights: Record<string, number>;
    }
    | {
      readonly kind: "senses";
      readonly bias: readonly number[];
      readonly weights: readonly Record<string, number>[];
    };
};
type Weights = ReadonlyMap<string, number>;
type Model =
  | { readonly kind: "noun-verb"; readonly bias: number; readonly weights: Weights }
  | {
    readonly kind: "senses";
    readonly bias: readonly number[];
    readonly weights: readonly Weights[];
  };
type Entry = { readonly senses: readonly HomographSense[]; readonly model: Model };
type Condition = readonly [name: string, words: ReadonlySet<string>];
type Rule = readonly [sense: string, conditions: readonly Condition[]];

const CLASSES: readonly (readonly [string, string])[] = [
  ["TO", "to"],
  ["DET", "the a an this that these those every each no some any another such what which whose"],
  ["POSS", "my your his her its our their"],
  ["SUBJ", "i you he she it we they who"],
  ["OBJ", "me him us them"],
  [
    "MODAL",
    "will would shall should can could may might must 'll 'd won't can't cannot couldn't shouldn't wouldn't let's please",
  ],
  ["DO", "do does did don't doesn't didn't"],
  [
    "BE",
    "am is are was were be been being isn't aren't wasn't weren't i'm you're we're they're he's she's it's that's there's",
  ],
  ["HAVE", "have has had having haven't hasn't hadn't i've you've we've they've"],
  ["NEG", "not never"],
  [
    "PREP",
    "of in on at by for from with into onto over under about after before between through during without within " +
    "against among around across behind beside near upon toward towards as than like",
  ],
  [
    "CONJ",
    "and or but nor so yet if because although though while when where unless until since whether",
  ],
  [
    "ADV",
    "very too quite rather more most less least also just only even still always often sometimes usually again " +
    "now then here there soon already almost",
  ],
];
const TAG: ReadonlyMap<string, string> = new Map(
  CLASSES.flatMap(([name, words]) => words.split(" ").map((word) => [word, name] as const)),
);
const ENDINGS = [["'s", "POS"], ["ly", "LY"], ["ing", "ING"], ["ed", "ED"]] as const;
const SENTENCE_END: ReadonlySet<string> = new Set([".", "?", "!"]);
const WINDOW = 6;
const SKIP_FOR_BEFORE: ReadonlySet<string> = new Set(["ADV", "NEG", "LY"]);
const SKIP_FOR_AUX: ReadonlySet<string> = new Set([
  ...SKIP_FOR_BEFORE,
  "SUBJ",
  "OBJ",
  "DET",
  "POSS",
]);

function firstChar(text: string): string {
  return String.fromCodePoint(text.codePointAt(0)!);
}

function total(weights: Weights, names: readonly string[]): number {
  return pythonFloatSum(names.map((name) => weights.get(name) ?? 0));
}

function weights(raw: Readonly<Record<string, number>>): Weights {
  return new Map(Object.entries(raw));
}

export function tag(token: string): string {
  if (token === "<s>" || token === "</s>") return token;
  const first = firstChar(token);
  if (!isPythonAlpha(first)) return isPythonDigit(first) ? "NUM" : "PUNCT";
  const lower = token.toLowerCase();
  const tagged = TAG.get(lower);
  if (tagged !== undefined) return tagged;
  for (const [ending, name] of ENDINGS) {
    if (lower.endsWith(ending) && lower.length > ending.length + 1) return name;
  }
  if (lower.endsWith("s") && !lower.endsWith("ss") && lower.length > 3) return "S";
  return isPythonUpper(first) ? "CAP" : "W";
}

export function features(tokens: readonly string[], index: number): string[] {
  const at = (offset: number) => {
    const position = index + offset;
    if (position >= 0 && position < tokens.length) return tokens[position];
    return offset < 0 ? "<s>" : "</s>";
  };
  const [p2, p1, n1, n2] = [at(-2), at(-1), at(1), at(2)];
  const [tp2, tp1, tn1, tn2] = [tag(p2), tag(p1), tag(n1), tag(n2)];
  const out = [
    "tp1=" + tp1,
    "tp2=" + tp2,
    "tn1=" + tn1,
    "tn2=" + tn2,
    "tp2p1=" + tp2 + "+" + tp1,
    "tp1n1=" + tp1 + "+" + tn1,
    "tn1n2=" + tn1 + "+" + tn2,
  ];
  if (index === 0) out.push("first");
  else if (isPythonUpper(firstChar(tokens[index]))) out.push("cap");
  out.push(
    "p1=" + p1.toLowerCase(),
    "p2=" + p2.toLowerCase(),
    "n1=" + n1.toLowerCase(),
    "n2=" + n2.toLowerCase(),
  );
  const target = tokens[index].toLowerCase();
  const nearby = new Set(
    tokens.slice(Math.max(0, index - WINDOW), index + WINDOW + 1)
      .filter((token) => isPythonAlpha(firstChar(token)))
      .map((token) => token.toLowerCase()),
  );
  nearby.delete(target);
  out.push(...[...nearby].sort().map((word) => "w=" + word));
  return out;
}

function shared(names: readonly string[]): string[] {
  return names.filter((name) => name[0] === "t" || name === "first" || name === "cap");
}

export function sentenceOf(
  tokens: readonly string[],
  index: number,
): readonly [readonly string[], number] {
  let start = index;
  while (start > 0 && !SENTENCE_END.has(tokens[start - 1])) start--;
  let end = index;
  while (end < tokens.length && !SENTENCE_END.has(tokens[end])) end++;
  return [tokens.slice(start, end + 1), index - start];
}

function left(tokens: readonly string[], index: number, skip: ReadonlySet<string>): string {
  for (let position = index - 1; position > Math.max(index - 6, -1); position--) {
    const token = tokens[position];
    if (skip.has(tag(token))) continue;
    const lower = token.toLowerCase();
    if (lower.endsWith("'ll")) return "will";
    return lower.endsWith("'ve") ? "have" : lower;
  }
  return "<s>";
}

function holds(
  [condition, words]: Condition,
  tokens: readonly string[],
  index: number,
  joined: boolean,
): boolean {
  switch (condition) {
    case "first":
      return index === 0;
    case "joined":
      return joined && index > 0 && words.has(tokens[index - 1].toLowerCase());
    case "aux":
      return words.has(left(tokens, index, SKIP_FOR_AUX));
    case "before":
      return words.has(left(tokens, index, SKIP_FOR_BEFORE));
    case "next":
      return words.has(index + 1 < tokens.length ? tokens[index + 1].toLowerCase() : "</s>");
    default:
      return tokens.slice(Math.max(0, index - WINDOW), index + WINDOW + 1)
        .some((token) => words.has(token.toLowerCase()));
  }
}

function entryOf(raw: RawEntry): Entry {
  const model: Model = raw.model.kind === "noun-verb"
    ? { kind: "noun-verb", bias: raw.model.bias, weights: weights(raw.model.weights) }
    : { kind: "senses", bias: raw.model.bias, weights: raw.model.weights.map(weights) };
  return { senses: raw.senses, model };
}

export class DizioneHomographs {
  readonly #words: ReadonlyMap<string, Entry>;
  readonly #pooledBias: number;
  readonly #pooledWeights: Weights;
  readonly #pluralBases: ReadonlySet<string>;
  readonly #rules: ReadonlyMap<string, readonly Rule[]>;

  constructor(data: HomographData) {
    this.#words = new Map(Object.entries(data.words).map(([word, raw]) => [word, entryOf(raw)]));
    this.#pooledBias = data.pooled.bias;
    this.#pooledWeights = weights(data.pooled.weights);
    this.#pluralBases = new Set(data.plural_bases);
    this.#rules = new Map(
      [...HOMOGRAPH_RULES].map(([word, wordRules]) => [
        word,
        wordRules.map(([sense, conditions]) =>
          [sense, conditions.map(([name, words]) => [name, new Set(words)] as const)] as const
        ),
      ]),
    );
    for (const [word, wordRules] of this.#rules) {
      const known = new Set(this.#words.get(word)?.senses.map((sense) => sense.id));
      for (const [sense] of wordRules) {
        if (!known.has(sense)) {
          throw new RangeError(`homograph rule for ${word} names the unknown sense ${sense}`);
        }
      }
    }
  }

  covers(word: string): boolean {
    return this.#words.has(word) ||
      (word.endsWith("s") && this.#pluralBases.has(word.slice(0, -1)));
  }

  pronounce(
    word: string,
    tokens: readonly string[],
    index: number,
    joined = false,
  ): readonly [phones: string, ending: boolean] {
    if (this.#words.has(word)) return [this.choose(word, tokens, index, joined).phones, false];
    const base = word.slice(0, -1);
    const senses = this.#words.get(base)!.senses;
    const adjective = senses.find((sense) => sense.role === "n");
    if (adjective?.id === "adj") return [senses.find((sense) => sense.role === "v")!.phones, true];
    return [this.choose(base, tokens, index, joined).phones, true];
  }

  scores(word: string, tokens: readonly string[], index: number): number[] {
    const { senses, model } = this.#words.get(word)!;
    const names = features(...sentenceOf(tokens, index));
    if (model.kind === "noun-verb") {
      let verb = this.#pooledBias + total(this.#pooledWeights, shared(names));
      verb += model.bias + total(model.weights, names);
      return senses.map((sense) => sense.role === "v" ? verb : -verb);
    }
    return model.bias.map((bias, sense) => bias + total(model.weights[sense], names));
  }

  choose(word: string, tokens: readonly string[], index: number, joined = false): HomographSense {
    const { senses } = this.#words.get(word)!;
    const [sentence, position] = sentenceOf(tokens, index);
    for (const [sense, conditions] of this.#rules.get(word) ?? []) {
      if (conditions.every((condition) => holds(condition, sentence, position, joined))) {
        return senses.find((candidate) => candidate.id === sense)!;
      }
    }
    const scores = this.scores(word, tokens, index);
    let best = 0;
    scores.forEach((score, sense) => {
      if (score > scores[best]) best = sense;
    });
    return senses[best];
  }
}
