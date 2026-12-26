import { assert, assertEquals, assertThrows } from "jsr:@std/assert@1";

import { loadDizione } from "../../functions/_shared/speech/dizione-phonemizer.ts";
import { loadLexicon } from "../../functions/_shared/speech/lexicon.ts";
import { loadPhonemizer } from "../../functions/_shared/speech/phonemizer.ts";
import {
  readPassage,
  UTTERANCE_LIMIT,
  WordTooLongError,
} from "../../functions/_shared/speech/read-passage.ts";
import { shorter } from "../../functions/_shared/speech/sentences.ts";

type Spoken = [tokens: number[], stress: number[]][] | null;
type GoldenRecord = { text: string; utterances: { tokens: number[]; stress: number[] }[] };
type Fixture = {
  passages: [text: string, spoken: Spoken][];
  shorter: [text: string, pieces: string[]][];
};

async function unzipped(name: string): Promise<string> {
  const file = await Deno.open(new URL(`../fixtures/speech/${name}`, import.meta.url));
  return await new Response(file.readable.pipeThrough(new DecompressionStream("gzip"))).text();
}

const fixture: Promise<Fixture> = unzipped("passages.json.gz").then(JSON.parse);
const lexicon = await loadLexicon();
const phonemizer = await loadPhonemizer();
const dizione = await loadDizione();
const readings = new Map<string, string>();

function say(word: string): string {
  const reading = readings.get(word) ?? phonemizer.phonemizeWord(word);
  readings.set(word, reading);
  return reading;
}

function read(text: string): [readonly number[], readonly number[]][] {
  return readPassage(text, { lexicon, say, english: (run) => dizione.english(run) })
    .map(({ tokens, stress }) => [tokens, stress]);
}

function readOrNullWhenAWordIsTooLong(text: string): ReturnType<typeof read> | null {
  try {
    return read(text);
  } catch (error) {
    if (error instanceof WordTooLongError) return null;
    throw error;
  }
}

function mismatch(text: string, got: unknown, want: unknown): string[] {
  const [actual, expected] = [got, want].map((answer) => JSON.stringify(answer));
  return actual === expected ? [] : [`${JSON.stringify(text)} -> ${actual}, want ${expected}`];
}

function assertNoMismatch(mismatches: string[]): void {
  assertEquals(
    mismatches.length,
    0,
    `${mismatches.length} mismatches:\n${mismatches.slice(0, 5).join("\n")}`,
  );
}

Deno.test("every golden text gets the reference's tokens and stress", async () => {
  const records = (await unzipped("golden.jsonl.gz")).trimEnd().split("\n").slice(1)
    .map((line): GoldenRecord => JSON.parse(line));
  assertEquals(records.length, 2132);
  assertNoMismatch(
    records.flatMap(({ text, utterances }) =>
      mismatch(text, read(text), utterances.map(({ tokens, stress }) => [tokens, stress]))
    ),
  );
});

Deno.test("every passage gets the reference's tokens and stress", async () => {
  const { passages } = await fixture;
  assert(passages.length > 0);
  assertNoMismatch(
    passages.flatMap(([text, want]) => mismatch(text, readOrNullWhenAWordIsTooLong(text), want)),
  );
});

Deno.test("every text is cut like the reference", async () => {
  const { shorter: cases } = await fixture;
  assert(cases.length > 0);
  assertNoMismatch(cases.flatMap(([text, want]) => mismatch(text, shorter(text), want)));
});

Deno.test("a sentence without a cue is read to the addressee of its passage", () => {
  const [, toMaryam] = read("يا مريم. كتابك فين؟");
  const [, toAhmed] = read("يا أحمد. كتابك فين؟");
  assert(JSON.stringify(toMaryam) !== JSON.stringify(toAhmed));
});

Deno.test("a private-use character separates words like a space", () => {
  const PRIVATE_USE_BLOCKS = [[0xe000, 0xf8ff], [0xf0000, 0xf0010], [0x10fff0, 0x10fffd]];
  const sentenceWith = (char: string) =>
    `كتاب${char}كبير ${char}5${char}5 جنيه، دفعت 15 جنيه${char} و email${char}جديد${char}`;
  const expected = JSON.stringify(read(sentenceWith(" ")));
  for (const [first, last] of PRIVATE_USE_BLOCKS) {
    for (let code = first; code <= last; code++) {
      const text = sentenceWith(String.fromCodePoint(code));
      assertEquals(JSON.stringify(read(text)), expected, `U+${code.toString(16)}`);
    }
  }
});

Deno.test("a word too long for an utterance is refused without naming it", () => {
  const word = Array(UTTERANCE_LIMIT).fill("team").join("-");
  const error = assertThrows(() => read(`كتاب ${word}`), WordTooLongError);
  assert(!error.message.includes("team"));
});
