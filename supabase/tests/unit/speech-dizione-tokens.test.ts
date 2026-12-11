import { assert, assertEquals } from "jsr:@std/assert@1";

import {
  DizioneNormalizer,
  type DizioneToken,
} from "../../functions/_shared/speech/dizione-normalize.ts";
import { loadDizione } from "../../functions/_shared/speech/dizione-phonemizer.ts";
import { ABBREVIATIONS, REPLIES } from "../../functions/_shared/speech/dizione-tables.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);

type WireToken =
  | ["w", string, boolean, string, boolean, [string, number][] | null]
  | ["p", string];
type TokensCase = { input: string; output: WireToken[] };
type Fixture = {
  abbreviations: Record<string, [string, string]>;
  replies: string[];
  corpus: TokensCase[];
  extra: TokensCase[];
};

async function gunzipJson<T>(name: string): Promise<T> {
  const file = await Deno.open(new URL(name, FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as T;
}

function wire(token: DizioneToken): WireToken {
  if (token.kind === "punct") return ["p", token.mark];
  const phones = token.phones === null
    ? null
    : token.phones.map(([phone, stress]) => [phone, stress] as [string, number]);
  return ["w", token.text, token.attach, token.raw, token.spell, phones];
}

const fixture = await gunzipJson<Fixture>("dizione_tokens.json.gz");
const dizione = await loadDizione();
const normalizer = new DizioneNormalizer((word) => dizione.isWord(word));

function mismatches(cases: TokensCase[]) {
  return cases.flatMap(({ input, output }) => {
    const actual = normalizer.tokens(input).map(wire);
    return JSON.stringify(actual) === JSON.stringify(output)
      ? []
      : [{ input, expected: output, actual }];
  });
}

Deno.test("every English run the corpus sends dizione becomes the reference's words and marks", () => {
  assert(fixture.corpus.length > 0);
  assertEquals(mismatches(fixture.corpus), []);
});

Deno.test("seeded runs over the English-run alphabet become the reference's words and marks", () => {
  assert(fixture.extra.length > 0);
  assertEquals(mismatches(fixture.extra), []);
});

Deno.test("the abbreviation and reply tables equal the reference's", () => {
  assertEquals(Object.fromEntries(ABBREVIATIONS), fixture.abbreviations);
  assertEquals([...REPLIES].sort(), fixture.replies);
});

Deno.test("a reply spelling is okay alone and the letter beside a word", () => {
  const texts = (text: string) =>
    normalizer.tokens(text).flatMap((token) => token.kind === "word" ? [token.text] : []);
  assertEquals(texts("k"), ["okay"]);
  assertEquals(texts("the value of k"), ["the", "value", "of", "k"]);
});

Deno.test("a stretched word is cut back to the word the dictionary knows", () => {
  const [token] = normalizer.tokens("soooo");
  assertEquals(token.kind === "word" && token.text, "so");
});
