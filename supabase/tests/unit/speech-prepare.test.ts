import { assert, assertEquals, assertThrows } from "jsr:@std/assert@1";

import { FEMALE_NAMES } from "../../functions/_shared/speech/names.ts";
import {
  prepareAfterNumbers,
  prepareBeforeNumbers,
  type Prepared,
  type PrepareStats,
  Slots,
} from "../../functions/_shared/speech/prepare.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);

type SlotEntry = [string[], string, boolean, boolean];

type ReferenceStats = {
  latin_dropped: number;
  script_stripped: number;
  latin_transliterated: number;
  symbols_stripped: number;
};

type PrepareCase = {
  input: string;
  before?: string;
  before_slots?: number;
  numbers?: string;
  numbers_slots?: number;
  after?: string;
  stats?: ReferenceStats;
  slots?: SlotEntry[];
  raises?: string;
};

type PrepareFixture = {
  meta: { golden_sha256: string };
  female_names: string[];
  corpus: PrepareCase[];
  extra: PrepareCase[];
};

async function reference(): Promise<PrepareFixture> {
  const file = await Deno.open(new URL("prepare.json.gz", FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as PrepareFixture;
}

async function sha256Hex(name: string): Promise<string> {
  const bytes = await Deno.readFile(new URL(name, FIXTURES));
  const digest = await crypto.subtle.digest("SHA-256", bytes);
  return [...new Uint8Array(digest)]
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("");
}

function portStats(stats: ReferenceStats, symbolsStripped: number): PrepareStats {
  return {
    scriptStripped: stats.script_stripped,
    latinTransliterated: stats.latin_transliterated,
    symbolsStripped,
  };
}

function view(prepared: Prepared): unknown {
  return {
    text: prepared.text,
    slots: prepared.slots.items.map((slot) => [slot.ipa, slot.display, slot.numeric, slot.hand]),
    stats: prepared.stats,
  };
}

function slotsFrom(entries: SlotEntry[]): Slots {
  const slots = new Slots();
  for (const [ipa, display, numeric, hand] of entries) slots.add(ipa, display, { numeric, hand });
  return slots;
}

type Mismatch = { input: string; half: string; expected: unknown; actual: unknown };

function beforeMismatch(testCase: PrepareCase): Mismatch | null {
  const stats = testCase.stats!;
  const expected = {
    text: testCase.before,
    slots: testCase.slots!.slice(0, testCase.before_slots),
    stats: portStats(stats, 0),
  };
  const actual = view(prepareBeforeNumbers(testCase.input));
  return JSON.stringify(actual) === JSON.stringify(expected)
    ? null
    : { input: testCase.input, half: "before", expected, actual };
}

function afterMismatch(testCase: PrepareCase): Mismatch | null {
  const stats = testCase.stats!;
  const slots = testCase.slots!;
  const prepared = {
    text: testCase.numbers!,
    slots: slotsFrom(slots.slice(0, testCase.numbers_slots)),
    stats: portStats(stats, 0),
  };
  const expected = { text: testCase.after, slots, stats: portStats(stats, stats.symbols_stripped) };
  const actual = view(prepareAfterNumbers(prepared));
  return JSON.stringify(actual) === JSON.stringify(expected)
    ? null
    : { input: testCase.input, half: "after", expected, actual };
}

function mismatches(cases: PrepareCase[]): Mismatch[] {
  return cases.filter((testCase) => testCase.raises === undefined).flatMap((testCase) =>
    [beforeMismatch(testCase), afterMismatch(testCase)].filter((found): found is Mismatch =>
      found !== null
    )
  );
}

const fixture = await reference();

Deno.test("the prepare fixture was made from the committed golden corpus", async () => {
  assertEquals(fixture.meta.golden_sha256, await sha256Hex("golden.jsonl.gz"));
});

Deno.test("FEMALE_NAMES holds the reference's names with their spellings", () => {
  assertEquals([...FEMALE_NAMES].sort(), [...fixture.female_names].sort());
});

Deno.test("the reference never drops Latin in the translit mode the port follows", () => {
  const cases = [...fixture.corpus, ...fixture.extra];
  assert(cases.every((testCase) => (testCase.stats?.latin_dropped ?? 0) === 0));
});

Deno.test("prepare matches the reference on every text the corpus feeds it", () => {
  assertEquals(fixture.corpus.length > 8000, true);
  assertEquals(mismatches(fixture.corpus).slice(0, 5), []);
});

Deno.test("prepare matches the reference on the synthetic texts", () => {
  assertEquals(fixture.extra.length > 9000, true);
  assertEquals(mismatches(fixture.extra).slice(0, 5), []);
});

Deno.test("prepare throws where the reference raises, which is always before the numbers pass", () => {
  const raising = fixture.extra.filter((testCase) => testCase.raises !== undefined);
  assert(raising.length > 0);
  assert(raising.every((testCase) => testCase.before === undefined));
  for (const testCase of raising) {
    assertThrows(() => prepareBeforeNumbers(testCase.input));
  }
});

Deno.test("a title before a female name takes the feminine form", () => {
  const before = prepareBeforeNumbers("د. فاطمة و د/ محمد");
  assertEquals(prepareAfterNumbers(before).text, "دكتورة فاطمة وِ دكتور محمد");
});

Deno.test("an e-mail address is one slot read part by part", () => {
  const prepared = prepareBeforeNumbers("ابعت على info@war2aty.com");
  assertEquals(prepared.text.endsWith(String.fromCodePoint(0xe100) + " "), true);
  assertEquals(prepared.slots.items, [{
    ipa: ["info", "ʔat", "dabliju", "ʔeː", "ʔaːr", "tuː", "ʔeː", "tiː", "waːj", "dot", "kom"],
    display: "info@war2aty.com",
    numeric: false,
    hand: true,
  }]);
});
