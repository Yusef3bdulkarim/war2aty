import { assert, assertEquals } from "jsr:@std/assert@1";

import { isMascSubject, wordSenses } from "../../functions/_shared/speech/gender.ts";
import type { SenseUnit } from "../../functions/_shared/speech/homographs.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);

type Case = [seq: SenseUnit[], out: [index: number, ipa: string][]];
type Fixture = {
  meta: { counts: Record<string, number> };
  corpus: Case[];
  sentences: Case[];
  synthetic: Case[];
  masc_subject: [word: string, masculine: boolean][];
};

async function gunzipJson<T>(name: string): Promise<T> {
  const file = await Deno.open(new URL(name, FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as T;
}

const fixture = gunzipJson<Fixture>("word_senses.json.gz");

function mismatches(cases: Case[]): string[] {
  const out: string[] = [];
  for (const [seq, expected] of cases) {
    const actual = [...wordSenses(seq)];
    if (JSON.stringify(actual) !== JSON.stringify(expected)) {
      out.push(
        `${JSON.stringify(seq)} -> ${JSON.stringify(actual)}, want ${JSON.stringify(expected)}`,
      );
    }
  }
  return out;
}

function unit(word: string, ipa: string | null = "x", clause = 0): SenseUnit {
  return [word, word, ipa, clause];
}

Deno.test("wordSenses matches the reference on every call the golden corpus makes", async () => {
  const { corpus } = await fixture;
  assertEquals(mismatches(corpus).slice(0, 5), []);
});

Deno.test("wordSenses matches the reference on sentences around every rule's cue words", async () => {
  const { sentences } = await fixture;
  assertEquals(mismatches(sentences).slice(0, 5), []);
});

Deno.test("wordSenses matches the reference on synthetic sequences around every rule", async () => {
  const { synthetic } = await fixture;
  assertEquals(mismatches(synthetic).slice(0, 5), []);
});

Deno.test("isMascSubject matches the reference on every word", async () => {
  const { masc_subject } = await fixture;
  const wrong = masc_subject.filter(([word, masculine]) => isMascSubject(word) !== masculine);
  assertEquals(wrong.slice(0, 5), []);
  assert(masc_subject.some(([, masculine]) => masculine));
  assert(masc_subject.some(([, masculine]) => !masculine));
});

Deno.test("the oracle reaches every rule's rewrite", async () => {
  const { corpus, sentences, synthetic } = await fixture;
  const written = new Set<string>();
  for (const [, out] of [...corpus, ...sentences, ...synthetic]) {
    for (const [, ipa] of out) written.add(ipa);
  }
  const readings = [
    "mijja",
    "majja",
    "ħamm",
    "ħarr",
    "kul",
    "birid",
    "dohr",
    "ħaɡɡa",
    "beːh",
    "meʕallim",
  ];
  for (const reading of readings) {
    assert([...written].some((ipa) => ipa.includes(reading)), reading);
  }
  assert([...written].some((ipa) => /[^l]u$/.test(ipa)), "participle + ه");
});

Deno.test("a hundred after a number, the water after a glass or with the article", () => {
  assertEquals([...wordSenses([unit("3", null), unit("مية", "majja")])], [[1, "mijja"]]);
  assertEquals([...wordSenses([unit("كوباية"), unit("مية", "mijja")])], [[1, "majja"]]);
  assertEquals([...wordSenses([unit("المية", "lmijja")])], [[0, "lmajja"]]);
  assertEquals([...wordSenses([unit("3", null, 0), unit("مية", "majja", 1)])], []);
});

Deno.test("a participle + ه after a masculine subject reads the object, not the feminine", () => {
  const seq = [unit("إنت"), unit("اللي"), unit("كاتبه", "katba")];
  assertEquals([...wordSenses(seq)], [[2, "katbu"]]);
  assertEquals([...wordSenses([unit("هي"), unit("اللي"), unit("كاتبه", "katba")])], []);
});
