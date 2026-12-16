import { assertEquals, assertStrictEquals } from "jsr:@std/assert@1";

import { loadPhonemizer } from "../../functions/_shared/speech/phonemizer.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);

async function readLines(name: string): Promise<string[]> {
  const text = await Deno.readTextFile(new URL(name, FIXTURES));
  return text.split("\n").filter((line) => line.length > 0);
}

Deno.test("phonemizeWord matches the native espeak build on every recorded word", async () => {
  const words = await readLines("phonemizer_words.txt");
  const expected = await readLines("phonemizer_native.txt");
  assertEquals(words.length, expected.length);

  const phonemizer = await loadPhonemizer();
  const mismatches = words
    .map((word, index) => ({
      word,
      expected: expected[index],
      actual: phonemizer.phonemizeWord(word),
    }))
    .filter(({ expected, actual }) => expected !== actual);

  assertEquals(mismatches, []);
});

Deno.test("a word of unstressed pieces alone is stressed like the native build", async () => {
  const phonemizer = await loadPhonemizer();
  assertEquals(phonemizer.phonemizeWord("للش"), "lˈilʃ");
  assertEquals(phonemizer.phonemizeWord("وللچ"), "wulilˈiʒ");
});

Deno.test("loadPhonemizer returns the same instance on every call in a worker", async () => {
  const [first, second] = await Promise.all([
    loadPhonemizer(),
    loadPhonemizer(),
  ]);

  assertStrictEquals(first, second);
  assertStrictEquals(await loadPhonemizer(), first);
});
