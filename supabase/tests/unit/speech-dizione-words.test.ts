import { assert, assertEquals, assertThrows } from "jsr:@std/assert@1";

import { Aligner } from "../../functions/_shared/speech/dizione-align.ts";
import { convert, fromText } from "../../functions/_shared/speech/dizione-convert.ts";
import { loadDizione, parseLexicon } from "../../functions/_shared/speech/dizione-phonemizer.ts";
import type { Phones } from "../../functions/_shared/speech/dizione-symbols.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);
const MARKS = ["", "ˈ", "ˌ"];

type WordCase = {
  input: string;
  phones?: string;
  source?: string;
  error?: string;
};
type ConvertCase = {
  word: string;
  arpabet: string;
  runs: string[] | null;
  phones?: string;
  error?: string;
};

type Fixture = {
  meta: { lexicon_words: number };
  corpus: WordCase[];
  extra: WordCase[];
  convert: ConvertCase[];
  spell: { input: string; phones: string }[];
  is_word: { input: string; value: boolean }[];
};

async function gunzipJson<T>(name: string): Promise<T> {
  const file = await Deno.open(new URL(name, FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as T;
}

function toText(phones: Phones): string {
  return phones.map(([phone, stress]) => MARKS[stress] + phone).join(" ");
}

function outcome<T>(run: () => T): { value: T } | { error: true } {
  try {
    return { value: run() };
  } catch {
    return { error: true };
  }
}

const fixture = await gunzipJson<Fixture>("dizione_words.json.gz");
const dizione = await loadDizione();

function wordMismatches(cases: WordCase[]) {
  return cases.flatMap((testCase) => {
    const result = outcome(() => dizione.word(testCase.input));
    const actual = "error" in result
      ? { error: true }
      : { phones: toText(result.value[0]), source: result.value[1] };
    const expected = testCase.error !== undefined
      ? { error: true }
      : { phones: testCase.phones, source: testCase.source };
    return JSON.stringify(actual) === JSON.stringify(expected)
      ? []
      : [{ input: testCase.input, expected, actual }];
  });
}

Deno.test("the lexicon holds every word of the reference's dictionary", () => {
  assertEquals(dizione.lexicon.size, fixture.meta.lexicon_words);
});

Deno.test("every word the corpus reaches is read like the reference reads it", () => {
  assert(fixture.corpus.length > 30);
  assertEquals(wordMismatches(fixture.corpus), []);
});

Deno.test("synthetic words with endings, prefixes, compounds and new spellings are read like the reference", () => {
  assert(fixture.extra.some((testCase) => testCase.source === "ending"));
  assert(fixture.extra.some((testCase) => testCase.source === "model"));
  assertEquals(wordMismatches(fixture.extra).slice(0, 5), []);
});

Deno.test("aligning and converting a pronunciation matches the reference", () => {
  assert(fixture.convert.some((testCase) => testCase.runs === null));
  const mismatches = fixture.convert.flatMap((testCase) => {
    const symbols = testCase.arpabet.split(" ");
    const runs = dizione.aligner.align(testCase.word, symbols);
    const result = outcome(() => toText(convert(testCase.word, symbols, runs)));
    const actual = {
      runs,
      phones: "error" in result ? undefined : result.value,
    };
    const expected = { runs: testCase.runs, phones: testCase.phones };
    return JSON.stringify(actual) === JSON.stringify(expected)
      ? []
      : [{ word: testCase.word, arpabet: testCase.arpabet, expected, actual }];
  });
  assertEquals(mismatches.slice(0, 5), []);
});

Deno.test("spelling letters out matches the reference", () => {
  const mismatches = fixture.spell.flatMap((testCase) => {
    const actual = toText(dizione.spell(testCase.input));
    return actual === testCase.phones
      ? []
      : [{ input: testCase.input, expected: testCase.phones, actual }];
  });
  assertEquals(mismatches, []);
});

Deno.test("the words the tables or the dictionary know match the reference", () => {
  const mismatches = fixture.is_word.flatMap((testCase) =>
    dizione.isWord(testCase.input) === testCase.value ? [] : [testCase.input]
  );
  assertEquals(mismatches, []);
});

Deno.test("a phone outside the inventory is refused", () => {
  assertThrows(
    () => fromText("h ə l ˈq"),
    RangeError,
    "not a phone of the inventory",
  );
});

Deno.test("a stress mark on a consonant is refused", () => {
  assertThrows(
    () => fromText("ˈh ə"),
    RangeError,
    "stress mark on the consonant",
  );
});

Deno.test("a symbol outside ARPABET is refused", () => {
  assertThrows(
    () => convert("ab", ["AA1", "QQ"], null),
    RangeError,
    "not an ARPABET symbol",
  );
});

Deno.test("a word too long for its pronunciation has no alignment", () => {
  assertEquals(new Aligner({}).align("abcdefghi", ["AA1", "B"]), null);
});

Deno.test("a lexicon line without a tab is refused", () => {
  assertThrows(() => parseLexicon("hello\nworld\th ə"), RangeError, "no tab");
});

Deno.test("a word is read the same way the second time", () => {
  const first = dizione.word("sandpipers");
  assertEquals(dizione.word("sandpipers"), first);
});
