import { assert, assertEquals } from "jsr:@std/assert@1";

import { DizioneFigures } from "../../functions/_shared/speech/dizione-figures.ts";
import {
  cardinal,
  duration,
  numberWords,
  ordinal,
  pairs,
  year,
} from "../../functions/_shared/speech/dizione-number-words.ts";
import { loadDizione } from "../../functions/_shared/speech/dizione-phonemizer.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);

type FiguresCase = { input: string; output: string };
type Fixture = { corpus: FiguresCase[]; extra: FiguresCase[] };

async function gunzipJson<T>(name: string): Promise<T> {
  const file = await Deno.open(new URL(name, FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as T;
}

const fixture = await gunzipJson<Fixture>("dizione_figures.json.gz");
const dizione = await loadDizione();
const figures = new DizioneFigures((word) => dizione.isWord(word));

function mismatches(cases: FiguresCase[]) {
  return cases.flatMap(({ input, output }) => {
    const actual = figures.figures(input);
    return actual === output ? [] : [{ input, expected: output, actual }];
  });
}

Deno.test("every digit run the corpus sends dizione is written out like the reference", () => {
  assert(fixture.corpus.length > 0);
  assertEquals(mismatches(fixture.corpus), []);
});

Deno.test("synthetic runs with money, times, dates, phones, groups, units and glued figures match the reference", () => {
  assert(fixture.extra.length > 5_000);
  assert(fixture.extra.filter(({ input, output }) => input !== output).length > 4_000);
  assertEquals(mismatches(fixture.extra).slice(0, 5), []);
});

Deno.test("cardinal reads past the float range and falls back to digits beyond the quintillions", () => {
  assertEquals(cardinal(999_999_999_999_999_999n).split(" ").slice(0, 3), [
    "nine",
    "hundred",
    "ninety",
  ]);
  assertEquals(cardinal(1000n ** 7n), "one " + Array(21).fill("zero").join(" "));
  assertEquals(cardinal(-12), "minus twelve");
});

Deno.test("ordinals, years, pairs, number words and durations read like English", () => {
  assertEquals(ordinal(12), "twelfth");
  assertEquals(ordinal(40), "fortieth");
  assertEquals(year(1905), "nineteen oh five");
  assertEquals(year(2005), "two thousand five");
  assertEquals(year(1900), "nineteen hundred");
  assertEquals(pairs(4070), "forty seventy");
  assertEquals(numberWords("007"), "zero zero seven");
  assertEquals(numberWords("1,234"), "one thousand two hundred thirty four");
  assertEquals(duration(2, 3, 45), "two hours, three minutes and forty five seconds");
  assertEquals(duration(0, 0, 0), "zero seconds");
});
