import { assert, assertEquals } from "jsr:@std/assert@1";

import { loadLexicon } from "../../functions/_shared/speech/lexicon.ts";
import { loadPhonemizer } from "../../functions/_shared/speech/phonemizer.ts";
import {
  readUnits,
  type SayWord,
  type VoiceUnit,
} from "../../functions/_shared/speech/voice-reading.ts";

type Answer = [ipa: string[], unstressed: number[]];
type WordCase = [text: string, ...Answer];
type MadeUpCase = [text: string, readings: Record<string, string>, ...Answer];
type SlotCase = [numeric: boolean, before: string[], ...Answer];
type Fixture = {
  voice: Record<string, string>;
  corpus: WordCase[];
  sentences: WordCase[];
  words: WordCase[];
  made_up: MadeUpCase[];
  slots: SlotCase[];
  characters: Record<
    | "phones"
    | "unstressed"
    | "final_ya"
    | "suffix_haraka"
    | "article_host"
    | "article_prefix",
    number[]
  >;
};

const NEWLINE = 0x0a;

async function readFixture(): Promise<Fixture> {
  const file = await Deno.open(
    new URL("../fixtures/speech/voice_reading.json.gz", import.meta.url),
  );
  return await new Response(file.readable.pipeThrough(new DecompressionStream("gzip"))).json();
}

const fixture = readFixture();
const lexicon = await loadLexicon();

function read(text: string, say: SayWord, slot: Partial<VoiceUnit> = {}): Answer {
  const unit: VoiceUnit = {
    text,
    fixed: false,
    numeric: false,
    ipa: [],
    unstressed: new Set(),
    ...slot,
  };
  readUnits([unit], lexicon, say);
  return [unit.ipa, [...unit.unstressed]];
}

function recordedIn(readings: Record<string, string>): SayWord {
  return (word) => {
    if (!Object.hasOwn(readings, word)) throw new Error(`the reference never asks for ${word}`);
    return readings[word];
  };
}

function assertSame<Case>(
  cases: readonly Case[],
  answer: (item: Case) => [name: unknown, actual: unknown, expected: unknown],
): void {
  assert(cases.length > 0);
  const mismatches = cases.flatMap((item) => {
    const [name, actual, expected] = answer(item).map((part) => JSON.stringify(part));
    return actual === expected ? [] : [`${name} -> ${actual}, want ${expected}`];
  });
  assertEquals(
    mismatches.length,
    0,
    `${mismatches.length} mismatches:\n${mismatches.slice(0, 20).join("\n")}`,
  );
}

async function assertReadAsRecorded(group: "corpus" | "sentences" | "words"): Promise<void> {
  const { voice, [group]: cases } = await fixture;
  const say = recordedIn(voice);
  assertSame(cases, ([text, ...answer]) => [text, read(text, say), answer]);
}

Deno.test("the phonemizer says every word the reference asked the voice for alike", async () => {
  const phonemizer = await loadPhonemizer();
  assertSame(Object.entries((await fixture).voice), ([word, reading]) => [
    word,
    phonemizer.phonemizeWord(word),
    reading,
  ]);
});

Deno.test("every word of the golden corpus gets the reference's phonemes", async () => {
  await assertReadAsRecorded("corpus");
});

Deno.test("every word of the seeded sentences gets the reference's phonemes", async () => {
  await assertReadAsRecorded("sentences");
});

Deno.test("lexicon words, futures, articles and letters get the reference's phonemes", async () => {
  await assertReadAsRecorded("words");
});

Deno.test("words get the reference's phonemes from made-up readings", async () => {
  assertSame((await fixture).made_up, ([text, readings, ...answer]) => [
    [text, readings],
    read(text, recordedIn(readings)),
    answer,
  ]);
});

Deno.test("numbers and foreign words keep their phonemes as in the reference", async () => {
  assertSame((await fixture).slots, ([numeric, before, ...answer]) => [
    [numeric, before],
    read("فيالأ", recordedIn({}), { fixed: true, numeric, ipa: before }),
    answer,
  ]);
});

Deno.test("every character changes a reading exactly as in the reference", async () => {
  const { characters } = await fixture;
  const ipa = (text: string, reading: string) => read(text, () => reading)[0].join(" ");
  const asks = (text: string) => {
    const asked: string[] = [];
    read(text, (word) => {
      asked.push(word);
      return "bak";
    });
    return asked.join(" ");
  };
  const shapes: Record<keyof Fixture["characters"], (char: string) => boolean> = {
    phones: (char) => read("كل", () => `b${char}a`)[0].length > 0,
    unstressed: (char) => read("كل", () => `b${char}a`)[1].join() === "0",
    final_ya: (char) => ipa(`في${char}`, "fˈe") === "fi",
    suffix_haraka: (char) => asks(`بَك${char}`) === "بك",
    article_host: (char) => ipa(`ال${char}ل`, "ilal") === "ilʔal",
    article_prefix: (char) => ipa(`${char}الأ`, "ilal") === "ilʔal",
  };
  const codes = Array.from({ length: 0x20000 }, (_, code) => code)
    .filter((code) => code !== NEWLINE && (code < 0xd800 || code >= 0xe000));
  for (const [name, holds] of Object.entries(shapes)) {
    assertEquals(
      codes.filter((code) => holds(String.fromCodePoint(code))),
      characters[name as keyof Fixture["characters"]],
      name,
    );
  }
});

Deno.test("a word the voice spells out is read again with its hamza", () => {
  const readings = { "الا": "ʔilˈalif", "الآ": "ʔilʔˈalif", "الإ": "ʔˈilla" };
  assertEquals(read("الا", recordedIn(readings)), [["ʔilla"], []]);
});

Deno.test("a formal future is sa and the verb, with its ق kept", () => {
  assertEquals(read("سيقوم", recordedIn({ "يقوم": "jiʔˈuːm" })), [["sajaquːm"], []]);
});

Deno.test("a word with a symbol the voice has no phone for is dropped", () => {
  assertEquals(read("كلمة", () => "lˈetə kˈilma wi"), [["kilma", "wi"], [1]]);
});
