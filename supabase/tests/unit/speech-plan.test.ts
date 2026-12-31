import { assert, assertEquals } from "jsr:@std/assert@1";

import { type Addressee, plan, subjectLike } from "../../functions/_shared/speech/gender.ts";
import type { SenseUnit } from "../../functions/_shared/speech/homographs.ts";
import { type Lexicon, loadLexicon } from "../../functions/_shared/speech/lexicon.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);

type Planned = [
  index: number,
  person: string | null,
  inti: boolean,
  form: string | null,
  form1: boolean,
][];
type Case = [seq: SenseUnit[], female: Planned, male: Planned];
type Fixture = {
  meta: { counts: Record<string, number> };
  corpus: Case[];
  sentences: Case[];
  synthetic: Case[];
  subject_like: [word: string, kind: string | null][];
};

async function gunzipJson<T>(name: string): Promise<T> {
  const file = await Deno.open(new URL(name, FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as T;
}

const fixture = gunzipJson<Fixture>("plan.json.gz");
const lexicon = loadLexicon();

function planned(seq: SenseUnit[], addressee: Addressee, lex: Lexicon): Planned {
  const out: Planned = [];
  plan(seq, addressee, lex).forEach((target, index) => {
    if (target.person || target.inti || target.form || target.form1) {
      out.push([index, target.person, target.inti, target.form, target.form1]);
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

Deno.test("the whole plan matches the reference on every seq the golden corpus passes it", async () => {
  const { corpus } = await fixture;
  assertEquals(mismatches(corpus, await lexicon).slice(0, 5), []);
});

Deno.test("the whole plan matches the reference on sentences of its homographs among cue words", async () => {
  const { sentences } = await fixture;
  assertEquals(mismatches(sentences, await lexicon).slice(0, 5), []);
});

Deno.test("the whole plan matches the reference on synthetic seqs around every branch", async () => {
  const { synthetic } = await fixture;
  assertEquals(mismatches(synthetic, await lexicon).slice(0, 5), []);
});

Deno.test("subjectLike matches the reference on every word, and reaches each kind", async () => {
  const { subject_like } = await fixture;
  const lex = await lexicon;
  const wrong = subject_like.filter(([word, kind]) => subjectLike(word, lex) !== kind);
  assertEquals(wrong.slice(0, 5), []);
  for (const kind of ["pron", "human", "thing", null]) {
    assert(subject_like.some(([, answer]) => answer === kind), String(kind));
  }
});

Deno.test("the oracle reaches every form for both addressees, and the corpus reaches some", async () => {
  const { corpus, sentences, synthetic } = await fixture;
  const all = [...corpus, ...sentences, ...synthetic];
  for (const side of [1, 2] as const) {
    for (const form of ["imp", "1s", "perf", "formI", "passive"]) {
      assert(all.some((c) => c[side].some(([, , , f]) => f === form)), `${side} ${form}`);
    }
    assert(all.some((c) => c[side].some(([, , , , form1]) => form1)), `${side} form1`);
    assert(
      all.some((c) => c[side].some(([, person, , f, form1]) => person && form1 && f === null)),
      `${side} form1 beside a person`,
    );
  }
  assert(corpus.some(([, female, male]) => [...female, ...male].some(([, , , f]) => f !== null)));
});

function unit(word: string, ipa: string | null, clause = 0): SenseUnit {
  return [word, word, ipa, clause];
}

Deno.test("a thing before an intransitive verb or a participle picks Form I or the passive", async () => {
  const lex = await lexicon;
  const formI = [unit("الأكل", "ilʔakl"), unit("خلص", "xilis")];
  assertEquals(planned(formI, "m", lex), [[1, null, false, "formI", true]]);
  const passive = [unit("الفيلم", "ilfilm"), unit("مترجم", "mitargim")];
  assertEquals(planned(passive, "m", lex), [[1, null, false, "passive", false]]);
  const object = [unit("الأكل", "ilʔakl"), unit("خلص", "xilis"), unit("الفلوس", "ilfuluːs")];
  assertEquals(planned(object, "m", lex), []);
});

Deno.test("an addressed clause opening with a verb is an order; after لازم or هو it is not", async () => {
  const lex = await lexicon;
  const order = [
    unit("فكر", "fikr"),
    unit("كويس", "kwajjis"),
    unit("يا", "ja"),
    unit("ابني", "ibni"),
  ];
  assertEquals(planned(order, "m", lex), [[0, null, false, "imp", false]]);
  assertEquals(planned(order.slice(0, 2), "m", lex), []);
  assertEquals(planned([unit("لازم", "laːzim"), unit("اكتب", "iktib")], "m", lex), [
    [1, null, false, "1s", false],
  ]);
  assertEquals(planned([unit("هو", "huwwa"), unit("فكر", "fikr")], "m", lex), [
    [1, null, false, "perf", false],
  ]);
});
