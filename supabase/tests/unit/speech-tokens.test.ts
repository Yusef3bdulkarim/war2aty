import { assert, assertEquals } from "jsr:@std/assert@1";

import { loadDizione } from "../../functions/_shared/speech/dizione-phonemizer.ts";
import type { Phones } from "../../functions/_shared/speech/dizione-symbols.ts";
import { runs } from "../../functions/_shared/speech/runs.ts";
import {
  arabicText,
  phonemize,
  type Phonemized,
  type RunReaders,
  splitPhrases,
  SYMBOLS,
  tokenizeIpa,
} from "../../functions/_shared/speech/tokens.ts";

type Answer = [tokens: number[], stress: string, optional: number[]] | null;
type RecordedCase = [
  text: string,
  arabicRuns: string[],
  context: string,
  ipa: string[],
  answer: Answer,
];
type SyntheticCase = [text: string, ipa: string[], english: Phones[][], answer: Answer];
type GoldenUtterance = { text: string; tokens: number[]; stress: number[]; ipa: string[] };
type Fixture = {
  symbols: string[];
  corpus: RecordedCase[];
  sentences: RecordedCase[];
  synthetic: SyntheticCase[];
  tokenize: [ipa: string, words: Phones[]][];
  split: [text: string, phrases: [string, string][]][];
  context: [text: string, arabic: string][];
  characters: Record<
    | "phrase_alone"
    | "pauses"
    | "context_space"
    | "context_dropped"
    | "ipa_vowels"
    | "ipa_doubled"
    | "ipa_spaces"
    | "ipa_silent",
    number[]
  >;
};

async function gunzip(name: string): Promise<string> {
  const file = await Deno.open(new URL(`../fixtures/speech/${name}`, import.meta.url));
  return await new Response(file.readable.pipeThrough(new DecompressionStream("gzip"))).text();
}

const fixture = gunzip("tokens.json.gz").then((text) => JSON.parse(text) as Fixture);

function packed(spoken: Phonemized | null): Answer {
  return spoken && [
    [...spoken.tokens],
    spoken.stress.join(""),
    spoken.optional.flatMap((optional, i) => optional ? [i] : []),
  ];
}

function assertSame<Case>(
  cases: readonly Case[],
  read: (item: Case) => [name: string, actual: unknown, expected: unknown],
): void {
  assert(cases.length > 0);
  const mismatches = cases.flatMap((item) => {
    const [name, actual, expected] = read(item);
    const [got, want] = [JSON.stringify(actual), JSON.stringify(expected)];
    return got === want ? [] : [`${JSON.stringify(name)} -> ${got}, want ${want}`];
  });
  assertEquals(
    mismatches.length,
    0,
    `${mismatches.length} mismatches:\n${mismatches.slice(0, 20).join("\n")}`,
  );
}

async function assertSameAsRecorded(cases: readonly RecordedCase[]): Promise<void> {
  const dizione = await loadDizione();
  assertSame(cases, ([text, arabicRuns, context, ipa, answer]) => {
    let asked: [readonly string[], string] = [[], ""];
    const spoken = phonemize(text, {
      arabic: (runs, sentence) => {
        asked = [runs, sentence];
        return ipa;
      },
      english: (run) => dizione.english(run),
    });
    return [text, [...asked, packed(spoken)], [arabicRuns, context, answer]];
  });
}

function assertCodePoints(expected: number[], holds: (char: string) => boolean): void {
  const actual = Array.from({ length: 0x20000 }, (_, code) => code)
    .filter((code) => code < 0xd800 || code >= 0xe000)
    .filter((code) => holds(String.fromCodePoint(code)));
  assertEquals(actual, expected);
}

const silent: RunReaders = { arabic: (runs) => runs.map(() => ""), english: () => [] };

Deno.test("the symbol table is the voice's, in its order", async () => {
  assertEquals([...SYMBOLS], (await fixture).symbols);
});

Deno.test("every golden utterance gets its tokens and stress from its recorded IPA", async () => {
  const dizione = await loadDizione();
  const records = (await gunzip("golden.jsonl.gz")).trim().split("\n").slice(1)
    .map((line) => JSON.parse(line) as { utterances?: GoldenUtterance[] });
  assertSame(records.flatMap(({ utterances }) => utterances ?? []), (utterance) => {
    const kinds = splitPhrases(utterance.text).flatMap(([phrase]) => runs(phrase));
    const spoken = phonemize(utterance.text, {
      arabic: () => utterance.ipa.filter((_, i) => kinds[i].kind === "ar"),
      english: (run) => dizione.english(run),
    });
    return [
      utterance.text,
      [spoken?.tokens, spoken?.stress],
      [utterance.tokens, utterance.stress],
    ];
  });
});

Deno.test("tokens match the reference on every sentence of the golden corpus", async () => {
  await assertSameAsRecorded((await fixture).corpus);
});

Deno.test("tokens match the reference on seeded Arabic and English sentences", async () => {
  await assertSameAsRecorded((await fixture).sentences);
});

Deno.test("tokens match the reference on made-up readings", async () => {
  assertSame((await fixture).synthetic, ([text, ipa, english, answer]) => {
    const waiting = [...english];
    const spoken = phonemize(text, { arabic: () => ipa, english: () => waiting.shift()! });
    return [text, packed(spoken), answer];
  });
});

Deno.test("IPA is cut into phones exactly as in the reference", async () => {
  assertSame((await fixture).tokenize, ([ipa, words]) => [
    ipa,
    tokenizeIpa(ipa).map((word) => word.map(([phone, stress]) => [phone, stress])),
    words,
  ]);
});

Deno.test("phrases are split exactly as in the reference", async () => {
  assertSame((await fixture).split, ([text, phrases]) => [text, splitPhrases(text), phrases]);
});

Deno.test("the Arabic context of a sentence is the reference's", async () => {
  assertSame((await fixture).context, ([text, arabic]) => [text, arabicText(text), arabic]);
});

Deno.test("every character is read exactly as in the reference", async () => {
  const { characters } = await fixture;
  const shape = (ipa: string) => JSON.stringify(tokenizeIpa(ipa));
  assertCodePoints(characters.phrase_alone, (char) => splitPhrases(char).length > 0);
  assertCodePoints(characters.pauses, (char) => splitPhrases(`س${char}س`).length === 2);
  assertCodePoints(characters.context_space, (char) => arabicText(`س${char}س`) === "س س");
  assertCodePoints(characters.context_dropped, (char) => arabicText(`س a${char}س`) === "س س");
  assertCodePoints(
    characters.ipa_vowels,
    (char) => shape(`${char}ː`) === JSON.stringify([[[`${char}ː`, 0, false]]]),
  );
  assertCodePoints(
    characters.ipa_doubled,
    (char) => shape(`${char}ː`) === JSON.stringify([[[char, 0, false], [char, 0, false]]]),
  );
  assertCodePoints(characters.ipa_spaces, (char) => tokenizeIpa(`b${char}b`).length === 2);
  assertCodePoints(characters.ipa_silent, (char) => tokenizeIpa(`${char}ː`).length === 0);
});

Deno.test("a sentence with nothing to pronounce has no tokens", () => {
  assertEquals(phonemize("", silent), null);
  assertEquals(phonemize("؟!", silent), null);
  assertEquals(phonemize("كتاب", silent), null);
});

Deno.test("و before an English word is said wi, whatever the voice reads", () => {
  const spoken = phonemize("و email", {
    arabic: () => ["waːw"],
    english: () => [[["iː", 1], ["m", 0]]],
  });
  assertEquals(
    spoken?.tokens.map((token) => SYMBOLS[token]),
    ["<bos>", "w", "i", "<sp>", "iː", "m", "<eos>"],
  );
  assertEquals(spoken?.stress, [0, 0, 0, 0, 1, 0, 0]);
});

Deno.test("a hamzat al-wasl is optional inside a phrase and always said at its start", () => {
  const readers: RunReaders = {
    arabic: (runs) => runs.map(() => "ʔiktib"),
    english: () => [[["ə", 0]]],
  };
  assertEquals(phonemize("اكتب", readers)?.optional.filter(Boolean).length, 0);
  assertEquals(
    phonemize("a اكتب", readers)?.optional,
    [false, false, false, true, true, false, false, false, false, false],
  );
});
