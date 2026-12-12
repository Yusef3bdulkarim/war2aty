import { assert, assertEquals } from "jsr:@std/assert@1";

import {
  addresseeCues,
  detectAddressee,
  impFsLike,
  is2fsForm,
  isFemAdj,
  isMascAdj,
  isState,
  isVerbK,
} from "../../functions/_shared/speech/gender.ts";
import { type Lexicon, loadLexicon } from "../../functions/_shared/speech/lexicon.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);

type Value = string | number | boolean | null | Value[];
type Call = Value[];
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

const fixture = gunzipJson<Fixture>("addressee.json.gz");
const lexicon = loadLexicon();

type Helper = (args: Call, lex: Lexicon) => Value;

const HELPERS: Record<string, Helper> = {
  detect_addressee: ([text], lex) => detectAddressee(text as string, lex),
  addressee_cues: ([words, qmarks], lex) =>
    addresseeCues(words as string[], lex, new Map(qmarks as [number, boolean][])),
  _is_fem_adj: ([word], lex) => isFemAdj(word as string, lex),
  _is_masc_adj: ([word], lex) => isMascAdj(word as string, lex),
  _is_state: ([word, g, loose], lex) =>
    isState(word as string, lex, g as "f" | "m", loose as boolean),
  _imp_fs_like: ([word], lex) => impFsLike(word as string, lex),
  _is_2fs_form: ([word], lex) => is2fsForm(word as string, lex),
  _is_verb_k: ([word]) => isVerbK(word as string),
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
      const expected = JSON.stringify(call[call.length - 1]);
      const actual = JSON.stringify(helper(args, lex));
      if (actual !== expected) {
        out.push(`${name}${JSON.stringify(args)} -> ${actual}, want ${expected}`);
      }
    }
  }
  return out;
}

function assertNoMismatch(out: string[]): void {
  assertEquals(out.length, 0, `${out.length} mismatches:\n${out.slice(0, 20).join("\n")}`);
}

function answers(name: string, sections: Section[]): string[] {
  return [
    ...new Set(
      sections.flatMap((section) => section[name].map((call) => JSON.stringify(call.at(-1)))),
    ),
  ];
}

Deno.test("addressee detection matches the reference on every call the golden corpus makes", async () => {
  assertNoMismatch(mismatches((await fixture).corpus, await lexicon));
});

Deno.test("addressee detection matches the reference on the seeded texts around every cue", async () => {
  assertNoMismatch(mismatches((await fixture).sentences, await lexicon));
});

Deno.test("addressee helpers match the reference on direct synthetic calls", async () => {
  assertNoMismatch(mismatches((await fixture).synthetic, await lexicon));
});

Deno.test("the oracle reaches every answer of the addressee and its helpers", async () => {
  const { corpus, sentences, synthetic } = await fixture;
  const all = [corpus, sentences, synthetic];
  assertEquals(answers("detect_addressee", all).sort(), ['"f"', '"m"', "null"]);
  assertEquals(answers("_is_2fs_form", all).sort(), ["0", "0.5", "1"]);
  for (const name of ["_is_fem_adj", "_is_masc_adj", "_is_state", "_imp_fs_like", "_is_verb_k"]) {
    assertEquals(answers(name, all).sort(), ["false", "true"], name);
  }
  const scores = new Set(
    all.flatMap((section) =>
      section.addressee_cues.flatMap((call) => (call.at(-1) as number[]).map(String))
    ),
  );
  for (const score of ["0", "0.5", "1", "1.5", "2"]) assert(scores.has(score), `no score ${score}`);
});

Deno.test("the golden corpus reaches the addressee detection with both genders", async () => {
  const { corpus } = await fixture;
  assertEquals(answers("detect_addressee", [corpus]).sort(), ['"f"', '"m"', "null"]);
});

Deno.test("a name before a comma or a kasra on the suffix addresses a woman", async () => {
  const lex = await lexicon;
  assertEquals(detectAddressee("مريم، تعالي هنا", lex), "f");
  assertEquals(detectAddressee("إزيك يا أحمد", lex), "m");
  assertEquals(detectAddressee("بحبكِ", lex), "f");
  assertEquals(detectAddressee("الجو حلو النهارده", lex), null);
});

Deno.test("a participle before a first-person verb is the speaker's, not the addressee's", async () => {
  const lex = await lexicon;
  assertEquals(addresseeCues(["مش", "عارفة", "أقول"], lex, new Map()), [0, 0]);
});
