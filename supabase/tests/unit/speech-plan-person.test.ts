import { assert, assertEquals } from "jsr:@std/assert@1";

import {
  type Addressee,
  femCapable,
  isFemSubject,
  plan,
} from "../../functions/_shared/speech/gender.ts";
import type { SenseUnit } from "../../functions/_shared/speech/homographs.ts";
import { type Lexicon, loadLexicon } from "../../functions/_shared/speech/lexicon.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);

type Planned = [index: number, person: string | null, inti: boolean][];
type Case = [seq: SenseUnit[], female: Planned, male: Planned];
type Fixture = {
  meta: { counts: Record<string, number> };
  corpus: Case[];
  sentences: Case[];
  synthetic: Case[];
  fem_subject: [word: string, answers: boolean[]][];
  fem_capable: [word: string, capable: boolean][];
};

async function gunzipJson<T>(name: string): Promise<T> {
  const file = await Deno.open(new URL(name, FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as T;
}

const fixture = gunzipJson<Fixture>("plan_person.json.gz");
const lexicon = loadLexicon();

function planned(seq: SenseUnit[], addressee: Addressee, lex: Lexicon): Planned {
  const out: Planned = [];
  plan(seq, addressee, lex).forEach((target, index) => {
    if (target.person || target.inti || target.form || target.form1) {
      out.push([index, target.person, target.inti]);
    }
  });
  return out;
}

function mismatches(cases: Case[], lex: Lexicon): string[] {
  const out: string[] = [];
  for (const [seq, female, male] of cases) {
    for (const [addressee, expected] of [["f", female], ["m", male]] as const) {
      const actual = planned(seq, addressee, lex);
      if (JSON.stringify(actual) !== JSON.stringify(expected)) {
        out.push(
          `${addressee} ${JSON.stringify(seq)} -> ${JSON.stringify(actual)}, want ${
            JSON.stringify(expected)
          }`,
        );
      }
    }
  }
  return out;
}

Deno.test("plan matches the reference on every seq the golden corpus passes it", async () => {
  const { corpus } = await fixture;
  assertEquals(mismatches(corpus, await lexicon).slice(0, 5), []);
});

Deno.test("plan matches the reference on sentences of ت-perfects among cue words", async () => {
  const { sentences } = await fixture;
  assertEquals(mismatches(sentences, await lexicon).slice(0, 5), []);
});

Deno.test("plan matches the reference on synthetic seqs around every branch", async () => {
  const { synthetic } = await fixture;
  assertEquals(mismatches(synthetic, await lexicon).slice(0, 5), []);
});

Deno.test("isFemSubject and femCapable match the reference on every word", async () => {
  const { fem_subject, fem_capable } = await fixture;
  const lex = await lexicon;
  const wrongSubject = fem_subject.filter(([word, answers]) =>
    JSON.stringify([
      isFemSubject(word, lex, false, false),
      isFemSubject(word, lex, false, true),
      isFemSubject(word, lex, true, false),
      isFemSubject(word, lex, true, true),
    ]) !== JSON.stringify(answers)
  );
  assertEquals(wrongSubject.slice(0, 5), []);
  const wrongCapable = fem_capable.filter(([word, capable]) => femCapable(word) !== capable);
  assertEquals(wrongCapable.slice(0, 5), []);
  for (let flag = 0; flag < 4; flag++) {
    assert(fem_subject.some(([, answers]) => answers[flag]));
    assert(fem_subject.some(([, answers]) => !answers[flag]));
  }
});

Deno.test("the oracle reaches 3fs and 2fs for both addressees, and ʔinti only for her", async () => {
  const { corpus, sentences, synthetic } = await fixture;
  const all = [...corpus, ...sentences, ...synthetic];
  for (const side of [1, 2] as const) {
    for (const person of ["3fs", "2fs"]) {
      assert(all.some((c) => c[side].some(([, p]) => p === person)), `${side} ${person}`);
    }
  }
  assert(all.some(([, female]) => female.some(([, , inti]) => inti)));
  assert(all.every(([, , male]) => male.every(([, , inti]) => !inti)));
  assert(corpus.some(([, female, male]) => female.length > 0 || male.length > 0));
});

function unit(word: string, ipa: string | null, clause = 0): SenseUnit {
  return [word, word, ipa, clause];
}

Deno.test("a feminine subject before the verb, or the noun before اللي, makes it 3fs", async () => {
  const lex = await lexicon;
  const before = [unit("البنت", "ʔilbint"), unit("طلعتني", "tɑllɑʕtini")];
  assertEquals(planned(before, "m", lex), [[1, "3fs", false]]);
  const relative = [unit("جارتي", "ɡaːrti"), unit("اللي", "illi"), unit("طلبتلي", "tɑlɑbtili")];
  assertEquals(planned(relative, "m", lex), [[2, "3fs", false]]);
});

Deno.test("يا and إنت speak to her only when the addressee is a woman", async () => {
  const lex = await lexicon;
  const vocative = [unit("يا", "ja"), unit("نظمته", "nɑzzɑmtu")];
  assertEquals(planned(vocative, "f", lex), [[1, "2fs", false]]);
  assertEquals(planned(vocative, "m", lex), []);
  const you = [unit("إنت", "inta"), unit("فين", "feːn")];
  assertEquals(planned(you, "f", lex), [[0, null, true]]);
  assertEquals(planned(you, "m", lex), []);
  assertEquals(planned([unit("إنت", null), unit("فين", "feːn")], "f", lex), []);
});
