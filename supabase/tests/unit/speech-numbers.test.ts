import { assertEquals } from "jsr:@std/assert@1";

import {
  cardinal,
  clock,
  construct,
  decimal,
  digits,
  fraction,
  meridiem,
  withArticle,
} from "../../functions/_shared/speech/numbers.ts";

type NumbersFixture = {
  cardinal: [number, string[]][];
  construct: [number, string[] | null][];
  digits: [string, string[]][];
  with_article: [string, string, string][];
  clock: [number, number, string[]][];
  meridiem: [number, boolean, string[]][];
  fraction: [number, number, string[]][];
  decimal: [string, string, string[]][];
};

const FIXTURE = new URL("../fixtures/speech/numbers.json.gz", import.meta.url);

async function reference(): Promise<NumbersFixture> {
  const file = await Deno.open(FIXTURE);
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as NumbersFixture;
}

function mismatches<Case extends unknown[]>(
  cases: Case[],
  port: (testCase: Case) => unknown,
): Case[] {
  return cases.filter((testCase) =>
    JSON.stringify(port(testCase)) !==
      JSON.stringify(testCase[testCase.length - 1])
  );
}

const fixture = await reference();

Deno.test("cardinal reads every number like the reference", () => {
  assertEquals(fixture.cardinal.length > 23_000, true);
  assertEquals(mismatches(fixture.cardinal, ([n]) => cardinal(n)), []);
});

Deno.test("construct gives the reference's form or none for 0 to 20,000", () => {
  assertEquals(mismatches(fixture.construct, ([n]) => construct(n)), []);
});

Deno.test("digits reads digit by digit like the reference", () => {
  assertEquals(mismatches(fixture.digits, ([text]) => digits(text)), []);
});

Deno.test("withArticle assimilates the article like the reference", () => {
  assertEquals(
    mismatches(
      fixture.with_article,
      ([word, article]) => withArticle(word, article),
    ),
    [],
  );
});

Deno.test("clock reads every hour and minute like the reference", () => {
  assertEquals(fixture.clock.length, 25 * 60);
  assertEquals(mismatches(fixture.clock, ([h, m]) => clock(h, m)), []);
});

Deno.test("meridiem names the part of the day like the reference", () => {
  assertEquals(mismatches(fixture.meridiem, ([h, pm]) => meridiem(h, pm)), []);
});

Deno.test("fraction reads a over b like the reference", () => {
  assertEquals(mismatches(fixture.fraction, ([a, b]) => fraction(a, b)), []);
});

Deno.test("decimal reads the whole and fractional parts like the reference", () => {
  assertEquals(
    mismatches(fixture.decimal, ([whole, frac]) => decimal(whole, frac)),
    [],
  );
});

Deno.test("cardinal joins scales with wu and uses the construct before a round hundred", () => {
  assertEquals(cardinal(1500), ["ʔalf", "wu", "xumsumijja"]);
  assertEquals(cardinal(300_000), ["tultumiːt", "ʔalf"]);
});

Deno.test("withArticle leaves dʒ unassimilated", () => {
  assertEquals(withArticle("dʒiː"), "ʔildʒiː");
});
