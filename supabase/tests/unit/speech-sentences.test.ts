import { assertEquals } from "jsr:@std/assert@1";

import { cleanText, HELD_NUMBER_SEPARATOR } from "../../functions/_shared/speech/clean-text.ts";
import { finished, foldDigits, sentences } from "../../functions/_shared/speech/sentences.ts";

const BYTE_ORDER_MARK = String.fromCodePoint(0xfeff);
const KELVIN_SIGN = String.fromCodePoint(0x212a);

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);

type GoldenRecord = { text: string };
type SentenceStages = { sentences: string[]; clean: string[] };
type StagesMeta = { golden_sha256: string; records: number };

async function readGzipLines(name: string): Promise<string[]> {
  const file = await Deno.open(new URL(name, FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return text.split("\n").filter((line) => line.length > 0);
}

async function sha256Hex(name: string): Promise<string> {
  const bytes = await Deno.readFile(new URL(name, FIXTURES));
  const digest = await crypto.subtle.digest("SHA-256", bytes);
  return [...new Uint8Array(digest)]
    .map((byte) => byte.toString(16).padStart(2, "0"))
    .join("");
}

async function goldenTexts(): Promise<string[]> {
  const [, ...records] = await readGzipLines("golden.jsonl.gz");
  return records.map((line) => (JSON.parse(line) as GoldenRecord).text);
}

async function referenceStages(): Promise<SentenceStages[]> {
  const [, ...records] = await readGzipLines("sentences.jsonl.gz");
  return records.map((line) => JSON.parse(line) as SentenceStages);
}

Deno.test("the sentence fixture was made from the committed golden corpus", async () => {
  const [metaLine] = await readGzipLines("sentences.jsonl.gz");
  const { meta } = JSON.parse(metaLine) as { meta: StagesMeta };

  assertEquals(meta.golden_sha256, await sha256Hex("golden.jsonl.gz"));
  assertEquals(meta.records, (await goldenTexts()).length);
});

Deno.test("sentences matches the Python reference on every golden text", async () => {
  const texts = await goldenTexts();
  const reference = await referenceStages();

  const mismatches = texts
    .map((text, index) => ({
      index,
      expected: reference[index].sentences,
      actual: sentences(finished(foldDigits(text))),
    }))
    .filter(({ expected, actual }) => JSON.stringify(expected) !== JSON.stringify(actual));

  assertEquals(mismatches, []);
});

Deno.test("cleanText matches the Python reference on every golden sentence", async () => {
  const reference = await referenceStages();

  const mismatches = reference
    .flatMap(({ sentences, clean }) =>
      sentences.map((sentence, index) => ({
        sentence,
        expected: clean[index],
        actual: cleanText(sentence),
      }))
    )
    .filter(({ expected, actual }) => expected !== actual);

  assertEquals(mismatches, []);
});

Deno.test("foldDigits folds Arabic-Indic digits and leaves Persian digits", () => {
  assertEquals(foldDigits("٠١٢٩ ۱"), "0129 ۱");
});

Deno.test("sentences treats Python-only whitespace as a space", () => {
  assertEquals(sentences("قال.\x1cتمام."), ["قال.", "تمام."]);
});

Deno.test("sentences does not end a sentence after an Arabic abbreviation", () => {
  assertEquals(sentences("د. أحمد جه. تمام"), ["د. أحمد جه.", "تمام"]);
});

Deno.test("sentences does not end a sentence after an English title", () => {
  assertEquals(sentences("Mr. Smith came. OK"), ["Mr. Smith came.", "OK"]);
});

Deno.test("sentences ends a sentence after a non-ASCII capital", () => {
  assertEquals(sentences(`5 ${KELVIN_SIGN}. Next one`), [`5 ${KELVIN_SIGN}.`, "Next one"]);
});

Deno.test("sentences drops a sentence with no letter or digit", () => {
  assertEquals(sentences("\u{1F642}. تمام"), ["تمام"]);
});

Deno.test("finished adds a full stop after a face", () => {
  assertEquals(finished("see you :)"), "see you :).");
});

Deno.test("finished adds a full stop after an Arabic comma", () => {
  assertEquals(finished("تمام،"), "تمام،.");
});

Deno.test("finished trims trailing spaces and a byte-order mark before the stop", () => {
  assertEquals(finished(`تمام ${BYTE_ORDER_MARK}`), "تمام.");
});

Deno.test("finished keeps a mark inside closing quotes", () => {
  assertEquals(finished('قال "تمام!"'), 'قال "تمام!"');
});

Deno.test("finished keeps a lone mark", () => {
  assertEquals(finished(":"), ":");
});

Deno.test("cleanText keeps a trailing byte-order mark as Python's strip does", () => {
  assertEquals(cleanText(`تمام${BYTE_ORDER_MARK}`), `تمام${BYTE_ORDER_MARK}`);
});

Deno.test("cleanText holds a separator between any decimal digits", () => {
  assertEquals(
    cleanText("۱.۵ و 2,500"),
    `۱${HELD_NUMBER_SEPARATOR["."]}۵ و 2${HELD_NUMBER_SEPARATOR[","]}500`,
  );
});

Deno.test("cleanText splits dotted names and hyphenated words", () => {
  assertEquals(cleanText("Node.js و USB-C"), "Node dot js و USB C");
});

Deno.test("cleanText separates digits from a following Arabic word", () => {
  assertEquals(cleanText("10دقايق"), "10 دقايق");
});
