import { assert, assertEquals } from "jsr:@std/assert@1";

import { type Addressee, Target } from "../../functions/_shared/speech/gender.ts";
import { loadLexicon } from "../../functions/_shared/speech/lexicon.ts";
import { loadPhonemizer } from "../../functions/_shared/speech/phonemizer.ts";
import { similarity } from "../../functions/_shared/speech/similarity.ts";
import {
  type ContextUnit,
  readInContext,
  type ReadingJob,
} from "../../functions/_shared/speech/voice-context.ts";
import { applyJobs } from "../../functions/_shared/speech/voice-jobs.ts";
import type { SayWord } from "../../functions/_shared/speech/voice-reading.ts";

type Group = "corpus" | "sentences" | "focused";
type UnitRow = [text: string, ipa: string[], fixed: boolean];
type Answer = [unit: number, ipa: string][];
type Case = [clauses: number[][], feminine: Answer, masculine: Answer];
type JobRow = [
  word: string,
  ipa: string,
  person: Target["person"],
  inti: boolean,
  form: string | null,
  form1: boolean,
  asks: ReadingJob["asks"],
  mnemonic: string | null,
  feminineK: boolean,
  kDone: boolean,
  expected: string,
];
type MarkRow = [liHost: string, nounOf: string, expected: string];
type Fixture = Record<Group, Case[]> & {
  units: UnitRow[];
  jobs: JobRow[];
  marks: MarkRow[];
  invented_marks: MarkRow[];
  similarity: [a: string, b: string, ratio: number][];
  voice: [spelling: string, reading: string][];
};

async function readFixture(): Promise<Fixture> {
  const file = await Deno.open(new URL("../fixtures/speech/voice_jobs.json.gz", import.meta.url));
  return await new Response(file.readable.pipeThrough(new DecompressionStream("gzip"))).json();
}

const fixture = readFixture();
const lexicon = await loadLexicon();
const phonemizer = await loadPhonemizer();
const readings = new Map<string, string>();
const say: SayWord = (word) => {
  const reading = readings.get(word) ?? phonemizer.phonemizeWord(word);
  readings.set(word, reading);
  return reading;
};

function assertNoMismatch(mismatches: string[]): void {
  assertEquals(
    mismatches.length,
    0,
    `${mismatches.length} mismatches:\n${mismatches.slice(0, 20).join("\n")}`,
  );
}

function assertEveryAnswer<Row>(
  rows: Row[],
  answer: (row: Row) => unknown,
  want: (row: Row) => unknown,
) {
  assert(rows.length > 0);
  assertNoMismatch(rows.flatMap((row) => {
    const actual = answer(row);
    return actual === want(row) ? [] : [`${JSON.stringify(row)} -> ${JSON.stringify(actual)}`];
  }));
}

function unit([text, ipa, fixed]: UnitRow): ContextUnit {
  return { text, fixed, ipa: [...ipa], liHost: "", nounOf: "" };
}

function answerTo(clauses: UnitRow[][], addressee: Addressee): Answer {
  const before = clauses.flat();
  const sentence = clauses.map((clause) => clause.map(unit));
  const units = sentence.flat();
  applyJobs(units, readInContext(sentence, addressee, lexicon), lexicon, say);
  return units.flatMap((u, k): Answer =>
    JSON.stringify(u.ipa) === JSON.stringify(before[k][1]) ? [] : [[k, u.ipa.join(" ")]]
  );
}

async function assertReadAsRecorded(group: Group): Promise<void> {
  const { units, [group]: cases } = await fixture;
  assert(cases.length > 0);
  assertNoMismatch(cases.flatMap(([numbers, feminine, masculine]) => {
    const clauses = numbers.map((clause) => clause.map((number) => units[number]));
    return ([["f", feminine], ["m", masculine]] as const).flatMap(([addressee, expected]) => {
      const [actual, want] = [answerTo(clauses, addressee), expected].map((a) => JSON.stringify(a));
      return actual === want
        ? []
        : [`${JSON.stringify(clauses)} for ${addressee} -> ${actual}, want ${want}`];
    });
  }));
}

function readJob(
  [word, ipa, person, inti, form, form1, asks, mnemonic, feminineK, kDone]: JobRow,
): string {
  const asked = unit([word, [ipa], false]);
  const target = Object.assign(new Target(), { person, inti, form, form1 });
  const job = { unit: asked, word, target, asks, mnemonic, feminineK, kDone };
  applyJobs([asked], [job], lexicon, say);
  return asked.ipa.join(" ");
}

function readMark([liHost, nounOf]: MarkRow, voice: SayWord): string {
  const marked = { ...unit(["كلمة", ["spoken"], false]), liHost, nounOf };
  applyJobs([marked], [], lexicon, voice);
  return marked.ipa.join(" ");
}

function read(addressee: Addressee, ...words: [text: string, ipa: string][]): string[] {
  const units = words.map(([text, ipa]) => unit([text, [ipa], false]));
  applyJobs(units, readInContext([units], addressee, lexicon), lexicon, say);
  return units.map((u) => u.ipa.join(" "));
}

Deno.test("two readings are as similar as difflib says", async () => {
  const { similarity: pairs } = await fixture;
  assertEveryAnswer(pairs, ([a, b]) => similarity(a, b), ([, , ratio]) => ratio);
});

Deno.test("the voice says every reading asked for like the native build", async () => {
  const { voice } = await fixture;
  assertEveryAnswer(voice, ([spelling]) => say(spelling), ([, reading]) => reading);
});

Deno.test("every sentence of the golden corpus gets the reference's readings", async () => {
  await assertReadAsRecorded("corpus");
});

Deno.test("seeded sentences get the reference's readings", async () => {
  await assertReadAsRecorded("sentences");
});

Deno.test("words another reading is asked for get the reference's", async () => {
  await assertReadAsRecorded("focused");
});

Deno.test("every kind of job changes a reading like the reference", async () => {
  const { jobs } = await fixture;
  assertEveryAnswer(jobs, readJob, (row) => row[10]);
});

Deno.test("marked verbs and nouns are read like the reference", async () => {
  const { marks } = await fixture;
  assertEveryAnswer(marks, (row) => readMark(row, say), (row) => row[2]);
});

Deno.test("marked words with made-up readings are treated like the reference", async () => {
  const { invented_marks: marks } = await fixture;
  assertEveryAnswer(marks, (row) => readMark(row, (word) => word), (row) => row[2]);
});

Deno.test("a verb with لي is the masculine verb and the dative", () => {
  assertEquals(read("m", ["ممكن", "mumkin"], ["تقولي", "tiʔuːli"])[1], "tiʔuːlli");
});

Deno.test("a perfect after a preposition loses the article the voice says", () => {
  assertEquals(read("m", ["فيه", "fiːh"], ["قطع", "ʔatˤaʕ"])[1], "ʔɑtɑʕ");
});

Deno.test("a word without a job keeps its reading", () => {
  assertEquals(read("m", ["البيت", "ʔilbeːt"], ["كبير", "kibiːr"]), ["ʔilbeːt", "kibiːr"]);
});
