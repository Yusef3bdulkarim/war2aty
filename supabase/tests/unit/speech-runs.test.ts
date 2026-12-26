import { assert, assertEquals } from "jsr:@std/assert@1";

import { articlePhones, type Run, runs } from "../../functions/_shared/speech/runs.ts";

type Article = [prefix: string, article: "" | "ال" | "لل"];
type PackedRun = [kind: "ar" | "en", text: string, article?: Article];
type RunsCase = [phrase: string, runs: PackedRun[]];
type ArticleCase = [
  ...article: Article,
  firstPhone: string,
  phraseInitial: 0 | 1,
  phones: string[],
  optional: (0 | 1)[],
];
type Sections<Case> = { corpus: Case[]; sentences: Case[]; synthetic: Case[] };
type CodePointsByKind = { ar: number[]; en: number[] };
type Fixture = {
  runs: Sections<RunsCase>;
  article: Sections<ArticleCase>;
  characters: { alone: CodePointsByKind; beside: CodePointsByKind; spaces: number[] };
};

async function gunzipJson<T>(name: string): Promise<T> {
  const file = await Deno.open(new URL(`../fixtures/speech/${name}`, import.meta.url));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as T;
}

const fixture = gunzipJson<Fixture>("runs.json.gz");

function unpack([kind, text, article]: PackedRun): Run {
  if (kind === "ar") return { kind, text };
  return { kind, text, article: article ? { prefix: article[0], article: article[1] } : null };
}

function assertNone(mismatches: string[]): void {
  assertEquals(
    mismatches.length,
    0,
    `${mismatches.length} mismatches:\n${mismatches.slice(0, 20).join("\n")}`,
  );
}

function assertSameRuns(cases: RunsCase[]): void {
  assert(cases.length > 0);
  assertNone(cases.flatMap(([phrase, packed]) => {
    const actual = JSON.stringify(runs(phrase));
    const expected = JSON.stringify(packed.map(unpack));
    return actual === expected ? [] : [`${JSON.stringify(phrase)} -> ${actual}, want ${expected}`];
  }));
}

function assertSameArticlePhones(cases: ArticleCase[]): void {
  assertNone(cases.flatMap(([prefix, article, firstPhone, phraseInitial, phones, optional]) => {
    const actual = JSON.stringify(
      articlePhones({ prefix, article }, firstPhone, phraseInitial === 1),
    );
    const expected = JSON.stringify(phones.map((phone, i) => [phone, optional[i] === 1]));
    return actual === expected
      ? []
      : [`${prefix}${article}ـ ${firstPhone} ${phraseInitial} -> ${actual}, want ${expected}`];
  }));
}

function codePointsReadAs(kind: Run["kind"], before: string): number[] {
  return everyCodePoint().filter((code) => {
    const found = runs(before + String.fromCodePoint(code));
    return found[0]?.kind === kind && JSON.stringify(found) !== '[{"kind":"ar","text":"5"}]';
  });
}

function everyCodePoint(): number[] {
  return Array.from({ length: 0x20000 }, (_, code) => code)
    .filter((code) => code < 0xd800 || code >= 0xe000);
}

Deno.test("runs match the reference on every phrase of the golden corpus", async () => {
  assertSameRuns((await fixture).runs.corpus);
});

Deno.test("runs match the reference on seeded Arabic and English sentences", async () => {
  assertSameRuns((await fixture).runs.sentences);
});

Deno.test("runs match the reference on synthetic phrases", async () => {
  assertSameRuns((await fixture).runs.synthetic);
});

Deno.test("a character alone is Arabic, English or nothing exactly as in the reference", async () => {
  const { alone } = (await fixture).characters;
  assertEquals(codePointsReadAs("ar", ""), alone.ar);
  assertEquals(codePointsReadAs("en", ""), alone.en);
});

Deno.test("a character beside a digit is Arabic, English or nothing exactly as in the reference", async () => {
  const { beside } = (await fixture).characters;
  assertEquals(codePointsReadAs("ar", "5"), beside.ar);
  assertEquals(codePointsReadAs("en", "5"), beside.en);
});

Deno.test("the characters that split words are the reference's", async () => {
  const { spaces } = (await fixture).characters;
  const splitting = everyCodePoint().filter((code) =>
    runs(`x${String.fromCodePoint(code)}x`)[0]?.text === "x x"
  );
  assertEquals(splitting, spaces);
});

Deno.test("the article's phones match the reference on every call of the golden corpus", async () => {
  const { corpus } = (await fixture).article;
  assert(corpus.length > 0);
  assertSameArticlePhones(corpus);
});

Deno.test("the article's phones match the reference for every spelling and first phone", async () => {
  const { sentences, synthetic } = (await fixture).article;
  assertSameArticlePhones([...sentences, ...synthetic]);
});

Deno.test("a number is English only right after an English word", () => {
  assertEquals(runs("iPhone 15 ب 1500 جنيه"), [
    { kind: "en", text: "iPhone 15", article: null },
    { kind: "ar", text: "ب 1500 جنيه" },
  ]);
});

Deno.test("الـ belongs to the English word after it and glues back on to an Arabic one", () => {
  assertEquals(runs("ابعت بالـ email"), [
    { kind: "ar", text: "ابعت" },
    { kind: "en", text: "email", article: { prefix: "ب", article: "ال" } },
  ]);
  assertEquals(runs("الـ كتاب"), [{ kind: "ar", text: "الكتاب" }]);
});

Deno.test("الـ assimilates to an English t and its vowel is optional inside a phrase", () => {
  const al = { prefix: "", article: "ال" } as const;
  assertEquals(articlePhones(al, "t", true), [["ʔ", true], ["i", false], ["t", false]]);
  assertEquals(articlePhones(al, "iː", false), [["i", true], ["l", false]]);
});
