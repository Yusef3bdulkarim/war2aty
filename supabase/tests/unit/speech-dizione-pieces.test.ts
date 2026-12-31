import { assert, assertEquals } from "jsr:@std/assert@1";

import {
  type DizionePhonemizer,
  loadDizione,
} from "../../functions/_shared/speech/dizione-phonemizer.ts";
import {
  groups,
  joinClause,
  SentenceUnit,
  stressClause,
} from "../../functions/_shared/speech/dizione-sentence.ts";
import type { Phones } from "../../functions/_shared/speech/dizione-symbols.ts";
import { fromText } from "../../functions/_shared/speech/dizione-convert.ts";
import { PHRASES } from "../../functions/_shared/speech/dizione-tables.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);
const MARKS = ["", "ˈ", "ˌ"];

type Piece = [true, string] | [false, string[]];
type UnitRow = [word: string, source: string, kind: string, attach: boolean];
type PiecesCase = { input: string; pieces: Piece[]; units: (UnitRow[] | null)[] };
type Fixture = {
  meta: { sources: Record<string, number> };
  phrases: Record<string, [string, string[], string | null]>;
  names: Record<string, string[]>;
  corpus: PiecesCase[];
  extra: PiecesCase[];
};

async function gunzipJson<T>(name: string): Promise<T> {
  const file = await Deno.open(new URL(name, FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as T;
}

function toText(phones: Phones): string {
  return phones.map(([phone, stress]) => MARKS[stress] + phone).join(" ");
}

function piecesOf(dizione: DizionePhonemizer, run: string): Piece[] {
  return dizione.pieces(run).map((piece) =>
    piece.kind === "punct" ? [true, piece.mark] : [false, piece.words.map(toText)]
  );
}

function unitsOf(dizione: DizionePhonemizer, run: string): (UnitRow[] | null)[] {
  return dizione.analyse(run).map((clause) =>
    clause.kind === "punct"
      ? null
      : clause.units.map((unit) => [unit.word, unit.source, unit.kind, unit.attach])
  );
}

function mismatches(dizione: DizionePhonemizer, cases: PiecesCase[]) {
  return cases.flatMap((expected) => {
    const actual = {
      input: expected.input,
      pieces: piecesOf(dizione, expected.input),
      units: unitsOf(dizione, expected.input),
    };
    return JSON.stringify(actual) === JSON.stringify(expected) ? [] : [{ expected, actual }];
  });
}

function unit(word: string, phones: string, kind = "c", attach = false): SentenceUnit {
  return new SentenceUnit(word, fromText(phones), kind, null, attach, "dictionary");
}

const fixture = await gunzipJson<Fixture>("dizione_pieces.json.gz");
const dizione = await loadDizione();

Deno.test("every English run the corpus sends dizione gets the reference's pieces and units", () => {
  assert(fixture.corpus.length > 0);
  assertEquals(mismatches(dizione, fixture.corpus), []);
});

Deno.test("seeded English runs get the reference's pieces and units", () => {
  assert(fixture.extra.length > 0);
  assertEquals(mismatches(dizione, fixture.extra), []);
});

Deno.test("the oracle reaches every way a unit can be read", () => {
  for (const source of ["letters", "name", "phrase", "prefix", "homograph", "function"]) {
    assert((fixture.meta.sources[source] ?? 0) > 0, source);
  }
});

Deno.test("the phrase table equals the reference's", () => {
  assertEquals(Object.fromEntries(PHRASES), fixture.phrases);
});

Deno.test("a multi-word name is read word by word with the stress the table writes", () => {
  for (const [name, words] of Object.entries(fixture.names)) {
    assertEquals(piecesOf(dizione, name), [[false, words]]);
  }
});

Deno.test("english flattens the words of every clause and drops the marks", () => {
  const run = fixture.extra.find((testCase) => testCase.pieces.some(([isPunct]) => isPunct))!;
  const words = run.pieces.flatMap(([isPunct, value]) => isPunct ? [] : value as string[]);
  assertEquals(dizione.english(run.input).map(toText), words);
});

Deno.test("a function word keeps its stress only when it closes the clause", () => {
  const units = [unit("to", "t ə", "uf"), unit("go", "ɡ ˈoʊ")];
  stressClause(units);
  assertEquals(units.map((u) => toText(u.phones)), ["t ə", "ɡ ˈoʊ"]);
  const alone = [unit("to", "t ə", "uf")];
  stressClause(alone);
  assertEquals(toText(alone[0].phones), "t ˈə");
});

Deno.test("the before a vowel becomes ðɪ and an r links into the next vowel", () => {
  const units = [unit("the", "ð ə"), unit("car", "k ˈɑːɹ"), unit("is", "ˈɪ z")];
  joinClause(units);
  assertEquals(units.map((u) => toText(u.phones)), ["ð ə", "k ˈɑː ɹ", "ˈɪ z"]);
  const before = [unit("the", "ð ə"), unit("apple", "ˈæ p ə l")];
  joinClause(before);
  assertEquals(toText(before[0].phones), "ð ɪ");
});

Deno.test("an attached unit continues the spoken word before it", () => {
  const units = [unit("re", "ɹ ˌiː"), unit("run", "ɹ ˈʌ n", "c", true), unit("it", "ɪ t")];
  assertEquals(groups(units).map(toText), ["ɹ ˌiː ɹ ˈʌ n", "ɪ t"]);
});
