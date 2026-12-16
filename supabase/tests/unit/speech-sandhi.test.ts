import { assert, assertEquals } from "jsr:@std/assert@1";

import { type Lexicon, loadLexicon } from "../../functions/_shared/speech/lexicon.ts";
import {
  constructState,
  elideArticle,
  isAdjective,
  numerals,
  type SandhiUnit,
  walla,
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
type Sections = { corpus: Case[]; sentences: Case[]; synthetic: Case[] };
type Fixture = Sections & { adjectives: { yes: string[]; no: string[] } };
type ClauseRules = { numerals: Sections; walla: Sections; elide_article: Sections };
type Rule = (units: SandhiUnit[]) => void;

async function gunzipJson<T>(name: string): Promise<T> {
  const file = await Deno.open(new URL(name, FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as T;
}

const fixture = gunzipJson<Fixture>("construct_state.json.gz");
const clauseRules = gunzipJson<ClauseRules>("clause_rules.json.gz");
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

function constructStateWith(lex: Lexicon): Rule {
  return (units) => constructState(units, lex);
}

function assertNoMismatch(cases: Case[], rule: Rule): void {
  const out: string[] = [];
  for (const [packed, changes] of cases) {
    const units = packed.map(unpack);
    const expected = packed.map(unpack);
    for (const [index, ipa] of changes) expected[index].ipa = ipa;
    rule(units);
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

function assertChangesSome(cases: Case[]): void {
  const changed = cases.filter(([, changes]) => changes.length > 0);
  assert(changed.length > 0);
  assert(changed.length < cases.length);
}

function spokenAfter(rule: Rule, ...words: [text: string, ipa: string][]): string {
  const units = words.map(([text, ipa]) => unpack([text, [ipa]]));
  rule(units);
  return units.map((unit) => unit.ipa.join(" ")).join(" ");
}

async function spoken(...words: [text: string, ipa: string][]): Promise<string> {
  return spokenAfter(constructStateWith(await lexicon), ...words);
}

Deno.test("the construct state matches the reference on every clause of the golden corpus", async () => {
  assertNoMismatch((await fixture).corpus, constructStateWith(await lexicon));
});

Deno.test("the construct state matches the reference on the seeded lexicon sentences' clauses", async () => {
  assertNoMismatch((await fixture).sentences, constructStateWith(await lexicon));
});

Deno.test("the construct state matches the reference on synthetic clauses", async () => {
  assertNoMismatch((await fixture).synthetic, constructStateWith(await lexicon));
});

Deno.test("a word is an adjective exactly when the reference says so", async () => {
  const { adjectives } = await fixture;
  const lex = await lexicon;
  assertEquals(adjectives.yes.filter((word) => !isAdjective(word, lex)), []);
  assertEquals(adjectives.no.filter((word) => isAdjective(word, lex)), []);
});

Deno.test("the golden corpus puts some nouns in the construct state and leaves others", async () => {
  assertChangesSome((await fixture).corpus);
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

const CLAUSE_RULES: [name: string, key: keyof ClauseRules, rule: Rule][] = [
  ["the numeral rule", "numerals", numerals],
  ["the ولا rule", "walla", walla],
  ["the article rule", "elide_article", elideArticle],
];

for (const [name, key, rule] of CLAUSE_RULES) {
  Deno.test(`${name} matches the reference on every clause of the golden corpus`, async () => {
    assertNoMismatch((await clauseRules)[key].corpus, rule);
  });

  Deno.test(`${name} matches the reference on the seeded lexicon sentences' clauses`, async () => {
    assertNoMismatch((await clauseRules)[key].sentences, rule);
  });

  Deno.test(`${name} matches the reference on synthetic clauses`, async () => {
    assertNoMismatch((await clauseRules)[key].synthetic, rule);
  });

  Deno.test(`${name} changes some clauses of the golden corpus and leaves others`, async () => {
    assertChangesSome((await clauseRules)[key].corpus);
  });
}

Deno.test("a numeral before a counted noun takes its short form and links its t- to the noun", () => {
  assertEquals(
    spokenAfter(numerals, ["تلاتة", "talaːta"], ["أيام", "ʔajjaːm"]),
    "talat tijjaːm",
  );
  assertEquals(spokenAfter(numerals, ["خمس", "xums"], ["جنيه", "ɡineːh"]), "xamas ɡineːh");
  assertEquals(spokenAfter(numerals, ["وخمسمية", "wixamsamijja"]), "wixumsumijja");
});

Deno.test("ولا is walla for a choice and wala after a negation", () => {
  assertEquals(
    spokenAfter(walla, ["شاي", "ʃaːj"], ["ولا", "wala"], ["قهوة", "ʔahwa"]),
    "ʃaːj walla ʔahwa",
  );
  assertEquals(
    spokenAfter(walla, ["مش", "miʃ"], ["ده", "da"], ["ولا", "walla"], ["ده", "da"]),
    "miʃ da wala da",
  );
});

Deno.test("the article loses its vowel after a vowel and only its glottal after a consonant", () => {
  assertEquals(spokenAfter(elideArticle, ["في", "fi"], ["البيت", "ʔilbeːt"]), "fi lbeːt");
  assertEquals(
    spokenAfter(elideArticle, ["في", "fi"], ["الشارع", "ʔiʃʃaːriʕ"]),
    "fi ʃʃaːriʕ",
  );
  assertEquals(spokenAfter(elideArticle, ["من", "min"], ["البيت", "ʔilbeːt"]), "min ilbeːt");
});
