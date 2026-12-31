import { assert, assertEquals } from "jsr:@std/assert@1";

import {
  caireneStress,
  finishWord,
  prepareWord,
  shortenUnstressed,
  stripMarkup,
} from "../../functions/_shared/speech/postprocess.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);

type Call = (string | boolean)[];
type Section = Record<string, Call[]>;
type Fixture = { corpus: Section; sentences: Section; synthetic: Section };

async function gunzipJson<T>(name: string): Promise<T> {
  const file = await Deno.open(new URL(name, FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as T;
}

const fixture = gunzipJson<Fixture>("postprocess.json.gz");

const STEPS: Record<string, (args: Call) => string> = {
  strip_markup: ([ipa]) => stripMarkup(ipa as string),
  prepare_word: ([word]) => prepareWord(word as string),
  finish_word: ([word, repairClusters, keepLong]) =>
    finishWord(word as string, repairClusters as boolean, keepLong as boolean),
  shorten_unstressed: ([word]) => shortenUnstressed(word as string),
  cairene_stress: ([word]) => caireneStress(word as string),
};

function assertNoMismatch(section: Section): void {
  const out: string[] = [];
  for (const [name, step] of Object.entries(STEPS)) {
    for (const call of section[name]) {
      const args = call.slice(0, -1);
      const expected = call[call.length - 1];
      const actual = step(args);
      if (actual !== expected) {
        out.push(`${name}${JSON.stringify(args)} -> ${actual}, want ${expected}`);
      }
    }
  }
  assertEquals(out.length, 0, `${out.length} mismatches:\n${out.slice(0, 20).join("\n")}`);
}

Deno.test("post-processing matches the reference on every call the golden corpus makes", async () => {
  assertNoMismatch((await fixture).corpus);
});

Deno.test("post-processing matches the reference on the seeded lexicon sentences' calls", async () => {
  assertNoMismatch((await fixture).sentences);
});

Deno.test("post-processing matches the reference on synthetic phonemes", async () => {
  assertNoMismatch((await fixture).synthetic);
});

Deno.test("the golden corpus reaches every step and makes each one rewrite something", async () => {
  const { corpus } = await fixture;
  for (const name of Object.keys(STEPS)) {
    const rewrites = corpus[name].filter((call) => call[call.length - 1] !== call[0]);
    assert(rewrites.length > 0, `${name} never rewrites`);
  }
});

Deno.test("a word keeps one long vowel, and none before a cluster", () => {
  assertEquals(finishWord("ħaːɡaːt", true, false), "ħaɡaːt");
  assertEquals(finishWord("bitaːʕhum", true, false), "bitaʕhum");
  assertEquals(finishWord("xɑːss", true, false), "xɑːs");
  assertEquals(finishWord("keːsha", true, false), "keːsha");
  assertEquals(finishWord("biːtza", false, true), "biːtza");
});

Deno.test("a triple cluster takes the vowel its suffix asks for, unless the word is hand-written", () => {
  assertEquals(finishWord("nafskum", true, false), "nafsukum");
  assertEquals(finishWord("ʔultʃ", true, false), "ʔultiʃ");
  assertEquals(finishWord("ʔinstaɡraːm", false, false), "ʔinstaɡraːm");
});

Deno.test("Cairene stress falls on a final superheavy, a heavy penult, or by the count", () => {
  assertEquals(caireneStress("kitaːb"), "kitˈaːb");
  assertEquals(caireneStress("madrasa"), "madrˈasa");
  assertEquals(caireneStress("katabit"), "kˈatabit");
  assertEquals(caireneStress("katabitu"), "katabˈitu");
});
