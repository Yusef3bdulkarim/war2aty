import { Buffer } from "node:buffer";

import { assert, assertEquals, assertThrows } from "jsr:@std/assert@1";

import {
  Feature,
  type Lexicon,
  loadLexicon,
  parseLexicon,
  spread,
} from "../../functions/_shared/speech/lexicon.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);

type Call = [name: string, args: (string | string[] | null)[], answer: unknown];
type FeatureCase = [
  raw: string,
  lemma: string,
  tense: string,
  person: string,
  clitics: string[],
  wa: boolean,
  neg: boolean,
  withPerson: string[],
];
type Fixture = {
  meta: { counts: Record<string, number> };
  sets: Record<string, string[]>;
  corpus: Call[];
  synthetic: Call[];
  spread: [string, string][];
  features: FeatureCase[];
};

const WITH_PERSON: [string | null, string | null][] = [
  ["3fs", null],
  ["2fs", "f"],
  [null, "f"],
  [null, "m"],
  ["3fs", "m"],
  ["1s", null],
];

async function gunzipJson<T>(name: string): Promise<T> {
  const file = await Deno.open(new URL(name, FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as T;
}

const fixture = gunzipJson<Fixture>("lexicon.json.gz");
const lexicon = loadLexicon();

function ask(lex: Lexicon, name: string, args: Call[1]): unknown {
  const spelling = args[0] as string;
  const text = (i: number) => args[i] as string | null;
  switch (name) {
    case "tag":
      return lex.tag(spelling);
    case "rows":
      return lex.rows(spelling).map((row) => [...row]);
    case "is_ambiguous":
      return lex.isAmbiguous(spelling);
    case "form_rows":
      return lex.formRows(spelling).map(([mnemonic, fl]) => [mnemonic, fl.map((f) => f.raw)]);
    case "default_kind": {
      const kind = lex.defaultKind(spelling);
      return kind && [...kind];
    }
    case "voice_is_other":
      return lex.voiceIsOther(spelling);
    case "alternative_form":
      return lex.alternativeForm(spelling, text(1), args[2] as string[], text(3));
    case "class_alternative":
      return lex.classAlternative(spelling, text(1)!);
    case "class_base":
      return lex.classBase(spelling, text(1)!);
    case "bases":
      return lex.bases(spelling);
    case "alternative":
      return lex.alternative(spelling, text(1), text(2), text(3));
  }
  throw new Error(`unknown query ${name}`);
}

function mismatches(lex: Lexicon, calls: Call[]): string[] {
  const out: string[] = [];
  for (const [name, args, expected] of calls) {
    const actual = ask(lex, name, args);
    if (JSON.stringify(actual) !== JSON.stringify(expected)) {
      out.push(
        `${name}(${JSON.stringify(args)}): ${JSON.stringify(actual)} != ${
          JSON.stringify(expected)
        }`,
      );
    }
  }
  return out;
}

Deno.test("every Lexicon query the golden corpus makes matches the reference", async () => {
  const { corpus, meta } = await fixture;
  assertEquals(corpus.length, meta.counts.corpus);
  assert(corpus.length > 1_000);
  assertEquals(mismatches(await lexicon, corpus).slice(0, 10), []);
});

Deno.test("seeded synthetic Lexicon queries match the reference", async () => {
  const { synthetic, meta } = await fixture;
  assertEquals(synthetic.length, meta.counts.synthetic);
  assertEquals(mismatches(await lexicon, synthetic).slice(0, 10), []);
});

Deno.test("the oracle reaches every query with an answer that is not empty", async () => {
  const { corpus, synthetic } = await fixture;
  const answered = new Set(
    [...corpus, ...synthetic]
      .filter(([, , answer]) => answer !== null && answer !== false && answer !== 0)
      .filter(([, , answer]) => !Array.isArray(answer) || answer.length)
      .map(([name]) => name),
  );
  assertEquals([...answered].sort(), [
    "alternative",
    "alternative_form",
    "bases",
    "class_alternative",
    "class_base",
    "default_kind",
    "form_rows",
    "is_ambiguous",
    "rows",
    "tag",
    "voice_is_other",
  ]);
});

Deno.test("the word sets, adjectives, verbs and shadda-only keys equal the reference", async () => {
  const { sets } = await fixture;
  const lex = await lexicon;
  assertEquals([...lex.adjectives].sort(), sets.adjectives);
  assertEquals([...lex.verbs].sort(), sets.verbs);
  assertEquals([...lex.shaddaOnly].sort(), sets.shadda_only);
  assertEquals(lex.wordSets, [sets.k_stem, sets.t_noun, sets.t_verb]);
});

Deno.test("spread backs the vowels of an emphatic word like the voice", async () => {
  const cases = (await fixture).spread;
  assert(cases.some(([mnemonic, spreadOut]) => mnemonic !== spreadOut));
  assertEquals(
    cases.filter(([mnemonic, expected]) => spread(mnemonic) !== expected).slice(0, 10),
    [],
  );
  assertEquals(spread("s[abi"), "s[a.bi");
  assertEquals(spread("bi|s["), "bi.|s[");
  assertEquals(spread("katab"), "katab");
});

Deno.test("a feature string parses and changes person like the reference", async () => {
  const cases = (await fixture).features;
  const wrong = cases.filter(([raw, lemma, tense, person, clitics, wa, neg, withPerson]) => {
    const f = new Feature(raw);
    const actual = [
      f.lemma,
      f.tense,
      f.person,
      f.clitics,
      f.wa,
      f.neg,
      WITH_PERSON.map(([p, a]) => f.withPerson(p, a)),
    ];
    return JSON.stringify(actual) !==
      JSON.stringify([lemma, tense, person, clitics, wa, neg, withPerson]);
  });
  assertEquals(wrong.slice(0, 10), []);
});

const HEADER = "\x00adjectives\t\n\x00verbs\t\n\x00k_stem\t\n\x00t_noun\t\n\x00t_verb\t\n";

function parseText(text: string): Lexicon {
  return parseLexicon(new TextEncoder().encode(text));
}

Deno.test("a damaged lexicon file is refused", () => {
  assertEquals(parseText(HEADER + "كتب\t4\ta\t\n").tag("كتب"), 4);
  assertThrows(() => parseText(HEADER + "كتب\t4\ta\t"), Error, "cut short");
  assertThrows(() => parseText(HEADER + "كتب\t4\n"), Error, "malformed line");
  assertThrows(() => parseText(HEADER + "كتب\t4\ta\t\t\n"), Error, "malformed line");
  assertThrows(() => parseText(HEADER + "\t4\ta\t\n"), Error, "malformed line");
  assertThrows(() => parseText(HEADER + "كتب\t4x\ta\t\n"), Error, "malformed line");
  assertThrows(() => parseText(HEADER.replace("verbs", "nouns")), Error, "expected verbs");
  assertThrows(() => parseText("\x00adjectives\t\n"), Error, "expected verbs");
});

Deno.test("a lexicon file whose spellings are not in code-point order is refused", () => {
  assertThrows(() => parseText(HEADER + "كتب\t1\t\t\nكب\t2\t\t\n"), Error, "out of order");
  assertThrows(() => parseText(HEADER + "كتب\t1\t\t\nكتب\t2\t\t\n"), Error, "out of order");
  assertThrows(() => parseText(HEADER + "كتبت\t1\t\t\nكتب\t2\t\t\n"), Error, "out of order");
});

Deno.test("a spelling is found only when the whole key matches", () => {
  const lex = parseText(
    HEADER + "a\t1\t\t\nكت\t2\t\t\nكتب\t4\ta\tkatab\x1fkatab:perf.3ms\nكتبت\t8\ts\t\nي\t16\t\t\n",
  );
  assertEquals(["a", "كت", "كتب", "كتبت", "ي"].map((s) => lex.tag(s)), [1, 2, 4, 8, 16]);
  assertEquals(["", "0", "ك", "كتا", "كتبتم", "ىى", "يي"].map((s) => lex.tag(s)), [
    0,
    0,
    0,
    0,
    0,
    0,
    0,
  ]);
  assertEquals(lex.rows("كتب"), [["katab", "katab:perf.3ms"]]);
  assertEquals(lex.rows("كتبت"), []);
  assertEquals([lex.isAmbiguous("كتب"), lex.isAmbiguous("كتبت")], [true, false]);
  assertEquals([...lex.shaddaOnly], ["كتبت"]);
});

Deno.test("the lexicon is never searched through a Node Buffer, which is slow on the server", () => {
  const unpacked = Buffer.from(HEADER + "كتب\t4\ta\tkatab\x1fkatab:perf.3ms\n");
  unpacked.indexOf = () => {
    throw new Error("searched through a Node Buffer");
  };
  assertEquals(parseLexicon(unpacked).rows("كتب"), [["katab", "katab:perf.3ms"]]);
});
