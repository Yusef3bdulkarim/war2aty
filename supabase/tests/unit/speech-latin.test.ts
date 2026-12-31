import { assertEquals, assertThrows } from "jsr:@std/assert@1";

import {
  ARABIC_LOANS,
  englishToIpa,
  latinToIpa,
  LOANS,
  spell,
} from "../../functions/_shared/speech/latin.ts";
import { cardinal } from "../../functions/_shared/speech/numbers.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);

type LatinFixture = {
  meta: { golden_sha256: string };
  loans: [string, string][];
  arabic_loans: [string, string][];
  latin_to_ipa_corpus: [string, string[]][];
  latin_to_ipa_extra: [string, string[]][];
  latin_to_ipa_raising: [string, string][];
  english_to_ipa: [string, string][];
  spell: [string, string[]][];
};

async function reference(): Promise<LatinFixture> {
  const file = await Deno.open(new URL("latin.json.gz", FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as LatinFixture;
}

async function sha256Hex(name: string): Promise<string> {
  const bytes = await Deno.readFile(new URL(name, FIXTURES));
  const digest = await crypto.subtle.digest("SHA-256", bytes);
  return [...new Uint8Array(digest)]
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("");
}

function mismatches<Input, Output>(
  cases: [Input, Output][],
  port: (input: Input) => Output,
): [Input, Output, Output][] {
  return cases
    .map((
      [input, expected],
    ): [Input, Output, Output] => [input, expected, port(input)])
    .filter(([, expected, actual]) => JSON.stringify(actual) !== JSON.stringify(expected));
}

const fixture = await reference();

Deno.test("the latin fixture was made from the committed golden corpus", async () => {
  assertEquals(fixture.meta.golden_sha256, await sha256Hex("golden.jsonl.gz"));
});

Deno.test("LOANS holds the reference's keys and readings in its order", () => {
  assertEquals([...LOANS], fixture.loans);
});

Deno.test("ARABIC_LOANS holds the reference's keys and readings in its order", () => {
  assertEquals([...ARABIC_LOANS], fixture.arabic_loans);
});

Deno.test("latinToIpa matches the reference on every token the golden corpus gives it", () => {
  assertEquals(fixture.latin_to_ipa_corpus.length > 0, true);
  assertEquals(mismatches(fixture.latin_to_ipa_corpus, latinToIpa), []);
});

Deno.test("latinToIpa matches the reference on table keys, lexicon words and generated tokens", () => {
  assertEquals(fixture.latin_to_ipa_extra.length > 30_000, true);
  assertEquals(mismatches(fixture.latin_to_ipa_extra, latinToIpa), []);
});

Deno.test("latinToIpa throws wherever the reference raises", () => {
  assertEquals(fixture.latin_to_ipa_raising.length > 0, true);
  for (const [token] of fixture.latin_to_ipa_raising) {
    assertThrows(() => latinToIpa(token), RangeError);
  }
});

Deno.test("englishToIpa matches the reference on lexicon words and spelling rules", () => {
  assertEquals(fixture.english_to_ipa.length > 20_000, true);
  assertEquals(mismatches(fixture.english_to_ipa, englishToIpa), []);
});

Deno.test("spell matches the reference letter by letter", () => {
  assertEquals(mismatches(fixture.spell, spell), []);
});

Deno.test("latinToIpa reads the number after a hyphen in Arabic", () => {
  assertEquals(latinToIpa("COVID-19"), ["koːfid", ...cardinal(19)]);
});

Deno.test("latinToIpa folds a stretched word to the form the table knows", () => {
  assertEquals(latinToIpa("OKKK"), ["ʔokeː"]);
  assertEquals(latinToIpa("WWW"), ["dabliju", "dabliju", "dabliju"]);
});
