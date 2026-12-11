import { assert, assertEquals, assertThrows } from "jsr:@std/assert@1";

import {
  analyse,
  type Analysis,
  PHRASES,
  type Unit,
} from "../../functions/_shared/speech/analyse.ts";
import { VARIANTS } from "../../functions/_shared/speech/variants.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);

type UnitEntry = [
  string,
  boolean,
  string[],
  string,
  boolean,
  boolean,
  string,
  string,
  boolean,
  string,
  string,
  boolean,
  number[],
];

type ReferenceStats = {
  latin_dropped: number;
  script_stripped: number;
  latin_transliterated: number;
  symbols_stripped: number;
};

type AnalyseCase = {
  input: string;
  clauses?: UnitEntry[][];
  display?: string;
  stats?: ReferenceStats;
  raises?: string;
};

type AnalyseFixture = {
  meta: { unit_fields: string[] };
  variants: Record<string, string>;
  phrases: string[][];
  corpus: AnalyseCase[];
  extra: AnalyseCase[];
};

async function gunzipJson<T>(name: string): Promise<T> {
  const file = await Deno.open(new URL(name, FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as T;
}

function unitEntry(unit: Unit): UnitEntry {
  return [
    unit.text,
    unit.fixed,
    unit.ipa,
    unit.prefix,
    unit.hand,
    unit.numeric,
    unit.display,
    unit.raw,
    unit.future,
    unit.liHost,
    unit.nounOf,
    unit.loan,
    [...unit.unstressed].sort((a, b) => a - b),
  ];
}

function analysisEntry(analysis: Analysis) {
  return {
    clauses: analysis.clauses.map((clause) => clause.map(unitEntry)),
    display: analysis.display,
    stats: analysis.stats,
  };
}

function expectedEntry(testCase: AnalyseCase) {
  const stats = testCase.stats!;
  return {
    clauses: testCase.clauses,
    display: testCase.display,
    stats: {
      scriptStripped: stats.script_stripped,
      latinTransliterated: stats.latin_transliterated,
      symbolsStripped: stats.symbols_stripped,
    },
  };
}

type Mismatch = { input: string; expected: unknown; actual: unknown };

function mismatches(cases: AnalyseCase[]): Mismatch[] {
  return cases.filter((testCase) => testCase.raises === undefined).flatMap((testCase) => {
    const expected = expectedEntry(testCase);
    const actual = analysisEntry(analyse(testCase.input));
    return JSON.stringify(actual) === JSON.stringify(expected)
      ? []
      : [{ input: testCase.input, expected, actual }];
  });
}

const fixture = await gunzipJson<AnalyseFixture>("analyse.json.gz");

Deno.test("the fixture's unit fields are the ones the port compares", () => {
  assertEquals(fixture.meta.unit_fields, [
    "text",
    "fixed",
    "ipa",
    "prefix",
    "hand",
    "numeric",
    "display",
    "raw",
    "future",
    "li_host",
    "noun_of",
    "loan",
    "unstressed",
  ]);
});

Deno.test("the variants and phrases equal the reference's", () => {
  assertEquals(Object.fromEntries(VARIANTS), fixture.variants);
  assertEquals(PHRASES, fixture.phrases);
});

Deno.test("analyse matches the reference on every text the corpus hands it", () => {
  assert(fixture.corpus.length > 8000);
  assert(fixture.corpus.every((testCase) => testCase.stats?.latin_dropped === 0));
  assertEquals(mismatches(fixture.corpus).slice(0, 5), []);
});

Deno.test("analyse matches the reference on the synthetic texts", () => {
  assert(fixture.extra.length > 30000);
  assertEquals(mismatches(fixture.extra).slice(0, 5), []);
});

Deno.test("analyse throws wherever the reference raises", () => {
  const raising = fixture.extra.filter((testCase) => testCase.raises !== undefined);
  assert(raising.length > 0);
  for (const testCase of raising) assertThrows(() => analyse(testCase.input));
});
