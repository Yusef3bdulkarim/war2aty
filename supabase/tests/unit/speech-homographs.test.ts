import { assert, assertEquals } from "jsr:@std/assert@1";

import { pronPerson, verbPerson } from "../../functions/_shared/speech/gender.ts";
import { senses, type SenseUnit } from "../../functions/_shared/speech/homographs.ts";
import { type Lexicon, loadLexicon } from "../../functions/_shared/speech/lexicon.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);

type Case = [seq: SenseUnit[], out: [index: number, ipa: string][]];
type Fixture = {
  meta: { counts: Record<string, number> };
  corpus: Case[];
  sentences: Case[];
  synthetic: Case[];
  verb_person: [word: string, person: string | null][];
  pron_person: [word: string, person: string | null][];
};

async function gunzipJson<T>(name: string): Promise<T> {
  const file = await Deno.open(new URL(name, FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as T;
}

const fixture = gunzipJson<Fixture>("homographs.json.gz");
const lexicon = loadLexicon();

function mismatches(cases: Case[], lex: Lexicon): string[] {
  const out: string[] = [];
  for (const [seq, expected] of cases) {
    const actual = [...senses(seq, lex)];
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

Deno.test("senses matches the reference on every call the golden corpus makes", async () => {
  const { corpus } = await fixture;
  assertEquals(mismatches(corpus, await lexicon).slice(0, 5), []);
});

Deno.test("senses matches the reference on sentences around every rule's cue words", async () => {
  const { sentences } = await fixture;
  assertEquals(mismatches(sentences, await lexicon).slice(0, 5), []);
});

Deno.test("senses matches the reference on synthetic sequences around every rule", async () => {
  const { synthetic } = await fixture;
  assertEquals(mismatches(synthetic, await lexicon).slice(0, 5), []);
});

Deno.test("the oracle reaches a rewrite for every rule's reading", async () => {
  const { corpus, sentences, synthetic } = await fixture;
  const written = new Set<string>();
  for (const [seq, out] of [...corpus, ...sentences, ...synthetic]) {
    for (const [index, ipa] of out) written.add(`${seq[index][2]} -> ${ipa}`);
  }
  const readings = [
    "nifs",
    "nafas",
    "ʕomar",
    "firaʔ",
    "diʔiːʔa",
    "diʔiːʔ",
    "ɡadd",
    "ħass",
    "ʔaddar",
    "ʕalam",
    "ʕiːʃ",
    "muʔaddim",
    "munɑzzim",
    "ħosn",
    "ħokm",
    "ħakam",
    "ʃeʕr",
    "seħi",
    "sabt",
    "muna",
    "bɑss",
    "ʔalab",
    "kutub",
    "katab",
    "dars",
  ];
  const missing = readings.filter((reading) =>
    ![...written].some((pair) => pair.split(" -> ")[1].includes(reading))
  );
  assertEquals(missing, []);
});

Deno.test("verbPerson and pronPerson match the reference", async () => {
  const { verb_person, pron_person } = await fixture;
  const lex = await lexicon;
  const wrongVerbs = verb_person.filter(([word, person]) => verbPerson(word, lex) !== person);
  const wrongPronouns = pron_person.filter(([word, person]) => pronPerson(word) !== person);
  assertEquals(wrongVerbs.slice(0, 5), []);
  assertEquals(wrongPronouns.slice(0, 5), []);
  for (const person of ["3fs", "2fs", "1s", "3ms", "23", "pl"]) {
    assert(verb_person.some(([, answer]) => answer === person), person);
  }
  for (const person of ["2fs", "2", "1s", "3fs", "3ms", "pl"]) {
    assert(pron_person.some(([, answer]) => answer === person), person);
  }
});

Deno.test("a word with harakat keeps the reading its writer chose", async () => {
  const lex = await lexicon;
  assertEquals([...senses([unit("هو"), unit("كتب", "kutub")], lex)], [[1, "katab"]]);
  assertEquals(
    [...senses([unit("هو"), ["كتب", "كَتب", "kutub", 0]], lex)],
    [],
  );
});

Deno.test("a cue in another clause does not count", async () => {
  const lex = await lexicon;
  assertEquals([...senses([unit("يا"), unit("مني", "minni")], lex)], [[1, "muna"]]);
  assertEquals([...senses([unit("يا"), unit("مني", "minni", 1)], lex)], []);
});

Deno.test("a rule that does not find the voice's reading leaves the word alone", async () => {
  const lex = await lexicon;
  assertEquals([...senses([unit("يا"), unit("مني", "mini")], lex)], []);
  assertEquals([...senses([unit("يا"), unit("مني", null)], lex)], []);
});
