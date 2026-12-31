import { assert, assertEquals, assertThrows } from "jsr:@std/assert@1";

import { loadG2pModel, parseG2pModel } from "../../functions/_shared/speech/g2p.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);

type G2pCase = {
  input: string;
  spellable: string;
  symbols: string[];
  margin?: number;
};

type G2pFixture = {
  meta: { corpus_runs: number; corpus_model_calls: number };
  corpus: G2pCase[];
  extra: G2pCase[];
};

async function gunzipJson<T>(name: string): Promise<T> {
  const file = await Deno.open(new URL(name, FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as T;
}

type Mismatch = { input: string; margin?: number; expected: unknown; actual: unknown };

const fixture = await gunzipJson<G2pFixture>("g2p.json.gz");
const model = await loadG2pModel();

function mismatches(cases: G2pCase[]): Mismatch[] {
  return cases.flatMap((testCase) => {
    const expected = { spellable: testCase.spellable, symbols: testCase.symbols };
    const actual = {
      spellable: model.spellable(testCase.input),
      symbols: model.predict(testCase.input),
    };
    return JSON.stringify(actual) === JSON.stringify(expected)
      ? []
      : [{ input: testCase.input, margin: testCase.margin, expected, actual }];
  });
}

Deno.test("the model predicts what the reference does for every word the corpus reaches", () => {
  assert(fixture.meta.corpus_runs > 0);
  assert(fixture.corpus.length > 40);
  assertEquals(mismatches(fixture.corpus), []);
});

Deno.test("the model predicts what the reference does for the synthetic spellings", () => {
  assert(fixture.extra.length > 3000);
  assert(
    fixture.extra.some((testCase) => testCase.margin !== undefined && testCase.margin < 0.001),
  );
  assertEquals(mismatches(fixture.extra).slice(0, 5), []);
});

Deno.test("a word with no letter the model knows predicts nothing", () => {
  assertEquals(model.predict("''"), []);
  assertEquals(model.spellable("'a'"), "a");
});

Deno.test("a G2P model file cut short is refused", async () => {
  const bytes = await Deno.readFile(
    new URL("../../functions/_shared/speech/assets/dizione/g2p.bin", import.meta.url),
  );
  assertThrows(() => parseG2pModel(bytes.slice(0, bytes.length - 4)), Error, "cut short");
});

Deno.test("a file that is not a G2P model is refused", () => {
  assertThrows(
    () => parseG2pModel(new TextEncoder().encode("NOPE0000")),
    Error,
    "not a G2P model file",
  );
});
