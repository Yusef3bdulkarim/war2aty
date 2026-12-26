import { assert, assertEquals, assertThrows } from "jsr:@std/assert@1";

import type { Addressee } from "../../functions/_shared/speech/gender.ts";
import { loadLexicon } from "../../functions/_shared/speech/lexicon.ts";
import { loadPhonemizer } from "../../functions/_shared/speech/phonemizer.ts";
import { readPhrases } from "../../functions/_shared/speech/read-phrases.ts";
import {
  finishPhrase,
  type FinishUnit,
  UnspeakablePhonesError,
} from "../../functions/_shared/speech/voice-finish.ts";
import type { SayWord } from "../../functions/_shared/speech/voice-reading.ts";

type Group = "corpus" | "sentences" | "focused" | "characters";
type Lines = string[] | null;
type Call = [
  phrases: string[],
  context: string,
  own: Lines,
  feminine: Lines | 0,
  masculine: Lines | 0,
];
type UnitRow = [text: string, ipa: string[], flags: string, prefix: string, unstressed: number[]];
type Fixture = Record<Group, Call[]> & { finish: [clauses: UnitRow[][], line: string | null][] };

async function readFixture(): Promise<Fixture> {
  const file = await Deno.open(new URL("../fixtures/speech/phrases.json.gz", import.meta.url));
  return await new Response(file.readable.pipeThrough(new DecompressionStream("gzip"))).json();
}

const fixture = readFixture();
const lexicon = await loadLexicon();
const phonemizer = await loadPhonemizer();
const readings = new Map<string, string>();
const say: SayWord = (word) => {
  const reading = readings.get(word) ?? phonemizer.phonemizeWord(word);
  readings.set(word, reading);
  return reading;
};

function assertNoMismatch(mismatches: string[]): void {
  assertEquals(
    mismatches.length,
    0,
    `${mismatches.length} mismatches:\n${mismatches.slice(0, 20).join("\n")}`,
  );
}

function nullWhenUnspeakable<Line>(read: () => Line): Line | null {
  try {
    return read();
  } catch (error) {
    if (error instanceof UnspeakablePhonesError) return null;
    throw error;
  }
}

async function assertReadAsRecorded(group: Group): Promise<void> {
  const { [group]: calls } = await fixture;
  assert(calls.length > 0);
  assertNoMismatch(calls.flatMap(([phrases, context, own, feminine, masculine]) => {
    const expected: [Addressee | null, Lines][] = [
      [null, own],
      ["f", feminine === 0 ? own : feminine],
      ["m", masculine === 0 ? own : masculine],
    ];
    return expected.flatMap(([addressee, lines]) => {
      const actual = nullWhenUnspeakable(() =>
        readPhrases({ phrases, context, addressee }, lexicon, say)
      );
      const [got, want] = [actual, lines].map((answer) => JSON.stringify(answer));
      return got === want
        ? []
        : [`${JSON.stringify([phrases, context, addressee])} -> ${got}, want ${want}`];
    });
  }));
}

function unit([text, ipa, flags, prefix, unstressed]: UnitRow): FinishUnit {
  return {
    text,
    ipa: [...ipa],
    prefix,
    fixed: flags.includes("f"),
    hand: flags.includes("h"),
    loan: flags.includes("l"),
    numeric: flags.includes("n"),
    unstressed: new Set(unstressed),
  };
}

function finish(...clauses: UnitRow[][]): string {
  return finishPhrase(clauses.map((clause) => clause.map(unit)), lexicon);
}

function read(addressee: Addressee | null, context: string, ...phrases: string[]): string[] {
  return readPhrases({ phrases, context, addressee }, lexicon, say);
}

Deno.test("every sentence of the golden corpus gets the reference's IPA", async () => {
  await assertReadAsRecorded("corpus");
});

Deno.test("seeded sentences get the reference's IPA", async () => {
  await assertReadAsRecorded("sentences");
});

Deno.test("phrases that mix every kind of word get the reference's IPA", async () => {
  await assertReadAsRecorded("focused");
});

Deno.test("every character gets the reference's IPA", async () => {
  await assertReadAsRecorded("characters");
});

Deno.test("every clause is finished like the reference", async () => {
  const { finish: cases } = await fixture;
  assert(cases.length > 0);
  assertNoMismatch(cases.flatMap(([clauses, want]) => {
    const got = nullWhenUnspeakable(() => finish(...clauses));
    return got === want ? [] : [`${JSON.stringify(clauses)} -> ${got}, want ${want}`];
  }));
});

Deno.test("the phrases of a sentence share its addressee", () => {
  const [, withCue] = read(null, "يا مريم، كتابك فين؟", "يا مريم", "كتابك فين");
  assertEquals(withCue, read("f", "كتابك فين", "كتابك فين")[0]);
  assert(withCue !== read("m", "كتابك فين", "كتابك فين")[0]);
});

Deno.test("a sentence without a cue is read to a man", () => {
  assertEquals(read(null, "كتابك فين", "كتابك فين"), read("m", "كتابك فين", "كتابك فين"));
});

Deno.test("an article is not joined to the word before a pause", () => {
  const word: UnitRow = ["في", ["fi"], "", "", [0]];
  const house: UnitRow = ["البيت", ["ʔilbeːt"], "", "", []];
  assertEquals(finish([word, house]), "fi lbˈeːt");
  assertEquals(finish([word], [house]), "fi ʔilbˈeːt");
});

Deno.test("a phone the voice has no token for is refused without naming it", () => {
  const error = assertThrows(
    () => finish([["كلمة", ["θa"], "", "", []]]),
    UnspeakablePhonesError,
  );
  assert(!error.message.includes("θ") && !error.message.includes("كلمة"));
});
