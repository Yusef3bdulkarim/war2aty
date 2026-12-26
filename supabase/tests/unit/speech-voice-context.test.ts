import { assert, assertEquals } from "jsr:@std/assert@1";

import type { Addressee } from "../../functions/_shared/speech/gender.ts";
import { loadLexicon } from "../../functions/_shared/speech/lexicon.ts";
import {
  type ContextUnit,
  readInContext,
  type ReadingJob,
} from "../../functions/_shared/speech/voice-context.ts";

type Group = "corpus" | "sentences" | "focused" | "planned" | "made_up";
type UnitRow = [text: string, ipa: string[], fixed: boolean];
type Job = [
  unit: number,
  word: string,
  person: string | null,
  inti: boolean,
  form: string | null,
  form1: boolean,
  asks: ReadingJob["asks"],
  mnemonic: string | null,
  feminineK: boolean,
  kDone: boolean,
];
type Answer = [
  readings: [unit: number, ipa: string][],
  liHosts: [unit: number, host: string][],
  nouns: [unit: number, noun: string][],
  jobs: Job[],
];
type Case = [clauses: number[][], feminine: Answer, masculine: Answer];
type Fixture = { units: UnitRow[] } & Record<Group, Case[]>;

async function readFixture(): Promise<Fixture> {
  const file = await Deno.open(new URL("../fixtures/speech/context.json.gz", import.meta.url));
  return await new Response(file.readable.pipeThrough(new DecompressionStream("gzip"))).json();
}

const fixture = readFixture();
const lexicon = await loadLexicon();

function unit([text, ipa, fixed]: UnitRow): ContextUnit {
  return { text, fixed, ipa: [...ipa], liHost: "", nounOf: "" };
}

function marked(units: ContextUnit[], mark: "liHost" | "nounOf"): [number, string][] {
  return units.flatMap((u, k): [number, string][] => u[mark] ? [[k, u[mark]]] : []);
}

function answerTo(clauses: UnitRow[][], addressee: Addressee): Answer {
  const before = clauses.flat();
  const sentence = clauses.map((clause) => clause.map(unit));
  const units = sentence.flat();
  const jobs = readInContext(sentence, addressee, lexicon);
  return [
    units.flatMap((u, k): [number, string][] =>
      JSON.stringify(u.ipa) === JSON.stringify(before[k][1]) ? [] : [[k, u.ipa.join(" ")]]
    ),
    marked(units, "liHost"),
    marked(units, "nounOf"),
    jobs.map(({ unit, word, target, asks, mnemonic, feminineK, kDone }) => [
      units.indexOf(unit),
      word,
      target.person,
      target.inti,
      target.form,
      target.form1,
      asks,
      mnemonic,
      feminineK,
      kDone,
    ]),
  ];
}

async function assertReadAsRecorded(group: Group): Promise<void> {
  const { units, [group]: cases } = await fixture;
  assert(cases.length > 0);
  const mismatches = cases.flatMap(([numbers, feminine, masculine]) => {
    const clauses = numbers.map((clause) => clause.map((number) => units[number]));
    return ([["f", feminine], ["m", masculine]] as const).flatMap(([addressee, expected]) => {
      const [actual, want] = [answerTo(clauses, addressee), expected].map((a) => JSON.stringify(a));
      return actual === want
        ? []
        : [`${JSON.stringify(clauses)} for ${addressee} -> ${actual}, want ${want}`];
    });
  });
  assertEquals(
    mismatches.length,
    0,
    `${mismatches.length} mismatches:\n${mismatches.slice(0, 20).join("\n")}`,
  );
}

function read(addressee: Addressee, ...words: [text: string, ipa: string][]) {
  const units = words.map(([text, ipa]) => unit([text, [ipa], false]));
  const jobs = readInContext([units], addressee, lexicon);
  return { units, jobs };
}

Deno.test("every sentence of the golden corpus is read in its context like the reference", async () => {
  await assertReadAsRecorded("corpus");
});

Deno.test("seeded sentences are read in their context like the reference", async () => {
  await assertReadAsRecorded("sentences");
});

Deno.test("words beside the cues of each rule are read like the reference", async () => {
  await assertReadAsRecorded("focused");
});

Deno.test("words another form is asked for are read like the reference", async () => {
  await assertReadAsRecorded("planned");
});

Deno.test("made-up readings are treated like the reference", async () => {
  await assertReadAsRecorded("made_up");
});

Deno.test("مالك asks what is wrong, unless it owns the next word", () => {
  assertEquals(read("m", ["مالك", "maːlik"]).units[0].ipa, ["maːlak"]);
  assertEquals(read("m", ["مالك", "maːlik"], ["الشقة", "iʃʃaʔʔa"]).units[0].ipa, ["maːlik"]);
});

Deno.test("a verb with لي keeps its feminine reading for a feminine addressee", () => {
  const words: [string, string][] = [["ممكن", "mumkin"], ["تقولي", "tiʔuːli"]];
  assertEquals(read("m", ...words).units[1].liHost, "تقول");
  assertEquals(read("f", ...words).units[1].liHost, "");
});

Deno.test("a perfect after a preposition is asked for as a noun", () => {
  assertEquals(read("m", ["فيه", "fiːh"], ["قطع", "ʔatˤaʕ"]).units[1].nounOf, "القطع");
  assertEquals(read("m", ["هو", "huwwa"], ["قطع", "ʔatˤaʕ"]).units[1].nounOf, "");
});

Deno.test("a possessed noun is asked for before the jobs of the words ahead of it", () => {
  const { units, jobs } = read("f", ["عندك", "ʕandak"], ["لعبتك", "liʕibtak"], ["دي", "di"]);
  assertEquals(jobs.map((job) => [units.indexOf(job.unit), job.asks]), [
    [1, "lexeme"],
    [0, "person"],
  ]);
});
