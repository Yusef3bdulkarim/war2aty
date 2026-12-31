import { assert, assertEquals, assertThrows } from "jsr:@std/assert@1";

import { Slots } from "../../functions/_shared/speech/prepare.ts";
import {
  DATE_BEFORE,
  LABEL_BEFORE,
  NO_CONSTRUCT,
  readNumbers,
  UNIT_NOUNS,
} from "../../functions/_shared/speech/read-numbers.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);

type SlotEntry = [string[], string, boolean, boolean];

type PrepareCase = {
  input: string;
  before?: string;
  before_slots?: number;
  numbers?: string;
  numbers_slots?: number;
  slots?: SlotEntry[];
  raises?: string;
};

type PrepareFixture = { corpus: PrepareCase[]; extra: PrepareCase[] };

type NumbersCase = { input: string; output?: string; slots?: SlotEntry[]; raises?: string };

type NumbersFixture = {
  tables: {
    no_construct: string[];
    unit_nouns: string[];
    date_before: string[];
    label_before: string[];
  };
  cases: NumbersCase[];
};

async function gunzipJson<T>(name: string): Promise<T> {
  const file = await Deno.open(new URL(name, FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as T;
}

function slotsFrom(entries: SlotEntry[]): Slots {
  const slots = new Slots();
  for (const [ipa, display, numeric, hand] of entries) slots.add(ipa, display, { numeric, hand });
  return slots;
}

function entries(slots: Slots): SlotEntry[] {
  return slots.items.map((slot) => [slot.ipa, slot.display, slot.numeric, slot.hand]);
}

type Mismatch = { input: string; expected: unknown; actual: unknown };

function mismatch(testCase: PrepareCase): Mismatch | null {
  const slots = slotsFrom(testCase.slots!.slice(0, testCase.before_slots));
  const text = readNumbers(testCase.before!, slots);
  const expected = {
    text: testCase.numbers,
    slots: testCase.slots!.slice(0, testCase.numbers_slots),
  };
  const actual = { text, slots: entries(slots) };
  return JSON.stringify(actual) === JSON.stringify(expected)
    ? null
    : { input: testCase.before!, expected, actual };
}

function mismatches(cases: PrepareCase[]): Mismatch[] {
  return cases.filter((testCase) => testCase.raises === undefined).map(mismatch).filter(
    (found): found is Mismatch => found !== null,
  );
}

const prepared = await gunzipJson<PrepareFixture>("prepare.json.gz");

Deno.test("readNumbers matches the reference on every text the corpus feeds the numbers pass", () => {
  assertEquals(prepared.corpus.length > 8000, true);
  assertEquals(mismatches(prepared.corpus).slice(0, 5), []);
});

Deno.test("readNumbers matches the reference on the prepare fixture's synthetic texts", () => {
  assertEquals(prepared.extra.length > 9000, true);
  assertEquals(mismatches(prepared.extra).slice(0, 5), []);
});

const synthetic = await gunzipJson<NumbersFixture>("read_numbers.json.gz");

function syntheticMismatches(): Mismatch[] {
  return synthetic.cases.filter((testCase) => testCase.raises === undefined).flatMap(
    (testCase) => {
      const slots = new Slots();
      const text = readNumbers(testCase.input, slots);
      const expected = { text: testCase.output, slots: testCase.slots };
      const actual = { text, slots: entries(slots) };
      return JSON.stringify(actual) === JSON.stringify(expected)
        ? []
        : [{ input: testCase.input, expected, actual }];
    },
  );
}

Deno.test("the word lists equal the reference's", () => {
  assertEquals([...NO_CONSTRUCT].sort(), [...synthetic.tables.no_construct].sort());
  assertEquals([...UNIT_NOUNS].sort(), [...synthetic.tables.unit_nouns].sort());
  assertEquals([...DATE_BEFORE].sort(), [...synthetic.tables.date_before].sort());
  assertEquals([...LABEL_BEFORE].sort(), [...synthetic.tables.label_before].sort());
});

Deno.test("readNumbers matches the reference on the synthetic numbers texts", () => {
  assertEquals(synthetic.cases.length > 7000, true);
  assertEquals(syntheticMismatches().slice(0, 5), []);
});

Deno.test("readNumbers throws wherever the reference raises", () => {
  const raising = synthetic.cases.filter((testCase) => testCase.raises !== undefined);
  assert(raising.length > 0);
  for (const testCase of raising) assertThrows(() => readNumbers(testCase.input, new Slots()));
});
