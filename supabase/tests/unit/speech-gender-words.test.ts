import { assert, assertEquals } from "jsr:@std/assert@1";

import {
  dativeLiHost,
  femInta,
  femK,
  femT,
  isKSuffix,
  isTTarget,
  kGenderWritten,
  thirdF,
  tPerfect,
} from "../../functions/_shared/speech/gender.ts";
import { type Lexicon, loadLexicon } from "../../functions/_shared/speech/lexicon.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);

type Call = (string | boolean)[];
type Section = Record<string, Call[]>;
type Fixture = {
  meta: { counts: Record<string, Record<string, number>> };
  corpus: Section;
  sentences: Section;
  synthetic: Section;
};

async function gunzipJson<T>(name: string): Promise<T> {
  const file = await Deno.open(new URL(name, FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as T;
}

const fixture = gunzipJson<Fixture>("gender_words.json.gz");
const lexicon = loadLexicon();

type Helper = (args: Call, lex: Lexicon) => string | boolean;

const HELPERS: Record<string, Helper> = {
  is_k_suffix: ([word], lex) => isKSuffix(word as string, lex),
  k_gender_written: ([word], lex) => kGenderWritten(word as string, lex),
  dative_li_host: ([word], lex) => dativeLiHost(word as string, lex),
  t_perfect: ([word, ipa, third], lex) =>
    tPerfect(word as string, ipa as string, lex, third as boolean),
  is_t_target: ([word, ipa], lex) => isTTarget(word as string, ipa as string, lex),
  fem_k: ([ipa, lowered]) => femK(ipa as string, lowered as boolean),
  fem_t: ([ipa]) => femT(ipa as string),
  third_f: ([ipa]) => thirdF(ipa as string),
  fem_inta: ([ipa]) => femInta(ipa as string),
};

function mismatches(section: Section, lex: Lexicon): string[] {
  const out: string[] = [];
  for (const [name, calls] of Object.entries(section)) {
    const helper = HELPERS[name];
    if (!helper) {
      out.push(`no port for ${name}`);
      continue;
    }
    for (const call of calls) {
      const args = call.slice(0, -1);
      const expected = call[call.length - 1];
      const actual = helper(args, lex);
      if (actual !== expected) {
        out.push(`${name}${JSON.stringify(args)} -> ${JSON.stringify(actual)}, want ${expected}`);
      }
    }
  }
  return out;
}

function assertNoMismatch(out: string[]): void {
  assertEquals(out.length, 0, `${out.length} mismatches:\n${out.slice(0, 20).join("\n")}`);
}

Deno.test("gender word helpers match the reference on every call the golden corpus makes", async () => {
  assertNoMismatch(mismatches((await fixture).corpus, await lexicon));
});

Deno.test("gender word helpers match the reference on the seeded sentences' calls", async () => {
  assertNoMismatch(mismatches((await fixture).sentences, await lexicon));
});

Deno.test("gender word helpers match the reference on direct synthetic calls", async () => {
  assertNoMismatch(mismatches((await fixture).synthetic, await lexicon));
});

Deno.test("the oracle reaches both answers of every word helper and a rewrite of every IPA one", async () => {
  const { corpus, sentences, synthetic } = await fixture;
  for (const name of Object.keys(HELPERS)) {
    const calls = [...corpus[name], ...sentences[name], ...synthetic[name]];
    const answers = calls.map((call) => call[call.length - 1]);
    if (typeof answers[0] === "boolean") {
      assert(answers.includes(true) && answers.includes(false), `${name} gives one answer only`);
    } else {
      const rewrites = calls.filter((call) => call[call.length - 1] !== call[0]);
      assert(rewrites.length > 0, `${name} never rewrites`);
    }
  }
});

Deno.test("the golden corpus reaches every pipeline-facing gender word helper", async () => {
  const { corpus } = await fixture;
  for (const name of ["is_k_suffix", "k_gender_written", "is_t_target", "dative_li_host"]) {
    assert(corpus[name].length > 0, `the corpus never calls ${name}`);
  }
});

Deno.test("a ك after the article is not the pronoun unless the stem is too short", async () => {
  const lex = await lexicon;
  assertEquals(isKSuffix("لك", lex), true);
  assertEquals(isKSuffix("بالك", lex), true);
  assertEquals(isKSuffix("البنك", lex), false);
});

Deno.test("the clitic perfect keeps the reference's longest-first clitic order", () => {
  assertEquals(thirdF("katabtilhum"), "katabitluhum");
  assertEquals(thirdF("ʔaʕadtilha"), "ʔaʕaditlaha");
  assertEquals(thirdF("fihimt"), "fihmit");
});
