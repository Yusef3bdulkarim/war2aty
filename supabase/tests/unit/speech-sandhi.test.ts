import { assert, assertEquals } from "jsr:@std/assert@1";

import { type Lexicon, loadLexicon } from "../../functions/_shared/speech/lexicon.ts";
import {
  constructState,
  isAdjective,
  type SandhiUnit,
} from "../../functions/_shared/speech/sandhi.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);

type PackedUnit = [
  text: string,
  ipa: string[],
  fixed?: 1,
  prefix?: string,
  numeric?: 0 | 1,
];
type Case = [units: PackedUnit[], changes: [index: number, ipa: string[]][]];
type Fixture = {
  corpus: Case[];
  sentences: Case[];
  synthetic: Case[];
  adjectives: { yes: string[]; no: string[] };
};

async function gunzipJson<T>(name: string): Promise<T> {
  const file = await Deno.open(new URL(name, FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as T;
}

const fixture = gunzipJson<Fixture>("construct_state.json.gz");
const lexicon = loadLexicon();

function unpack([text, ipa, fixed, prefix, numeric]: PackedUnit): SandhiUnit {
  return {
    text,
    ipa: [...ipa],
    fixed: fixed === 1,
    prefix: prefix ?? "",
    numeric: numeric === 1,
  };
}

function assertNoMismatch(cases: Case[], lex: Lexicon): void {
  const out: string[] = [];
  for (const [packed, changes] of cases) {
    const units = packed.map(unpack);
    const expected = packed.map(unpack);
    for (const [index, ipa] of changes) expected[index].ipa = ipa;
    constructState(units, lex);
    const actual = JSON.stringify(units);
    if (actual !== JSON.stringify(expected)) {
      out.push(
        `${JSON.stringify(packed)} -> ${actual}, want ${JSON.stringify(changes)}`,
      );
    }
  }
  assertEquals(
    out.length,
    0,
    `${out.length} mismatches:\n${out.slice(0, 20).join("\n")}`,
  );
}

async function spoken(
  ...words: [text: string, ipa: string][]
): Promise<string> {
  const units = words.map(([text, ipa]) => unpack([text, [ipa]]));
  constructState(units, await lexicon);
  return units.map((unit) => unit.ipa.join(" ")).join(" ");
}

Deno.test("the construct state matches the reference on every clause of the golden corpus", async () => {
  assertNoMismatch((await fixture).corpus, await lexicon);
});

Deno.test("the construct state matches the reference on the seeded lexicon sentences' clauses", async () => {
  assertNoMismatch((await fixture).sentences, await lexicon);
});

Deno.test("the construct state matches the reference on synthetic clauses", async () => {
  assertNoMismatch((await fixture).synthetic, await lexicon);
});

Deno.test("a word is an adjective exactly when the reference says so", async () => {
  const { adjectives } = await fixture;
  const lex = await lexicon;
  assertEquals(adjectives.yes.filter((word) => !isAdjective(word, lex)), []);
  assertEquals(adjectives.no.filter((word) => isAdjective(word, lex)), []);
});

Deno.test("the golden corpus puts some nouns in the construct state and leaves others", async () => {
  const { corpus } = await fixture;
  const changed = corpus.filter(([, changes]) => changes.length > 0);
  assert(changed.length > 0);
  assert(changed.length < corpus.length);
});

Deno.test("a ة-noun before its genitive ends in -it, -et after a pharyngeal, -aːt after a long a", async () => {
  assertEquals(
    await spoken(["خدمة", "xidma"], ["العملاء", "ʔilʕumalaːʔ"]),
    "xidmit ʔilʕumalaːʔ",
  );
  assertEquals(
    await spoken(["جامعة", "ɡamʕa"], ["القاهرة", "ʔilqaːhira"]),
    "ɡamʕet ʔilqaːhira",
  );
  assertEquals(
    await spoken(["حياة", "ħajaːh"], ["الناس", "ʔinnaːs"]),
    "ħajaːt ʔinnaːs",
  );
});

Deno.test("a ة-word before its adjective or after a pronoun keeps its ending", async () => {
  assertEquals(
    await spoken(["كمية", "kimmijja"], ["كبيرة", "kibiːra"]),
    "kimmijja kibiːra",
  );
  assertEquals(
    await spoken(["هي", "hijja"], ["خدمة", "xidma"], ["العملاء", "ʔilʕumalaːʔ"]),
    "hijja xidma ʔilʕumalaːʔ",
  );
});
