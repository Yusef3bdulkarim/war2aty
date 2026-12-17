import { assertEquals, assertNotEquals, assertThrows } from "jsr:@std/assert@1";

import {
  DizionePhonemizer,
  loadDizione,
} from "../../functions/_shared/speech/dizione-phonemizer.ts";
import { loadLexicon } from "../../functions/_shared/speech/lexicon.ts";
import { loadPhonemizer } from "../../functions/_shared/speech/phonemizer.ts";
import { WordTooLongError } from "../../functions/_shared/speech/read-passage.ts";
import { createPageReader } from "../../functions/_shared/speech/read-page.ts";

const UNKNOWN_ENGLISH_WORD = "zorvanex";
const TOO_LONG_WORD = "كتاب-".repeat(150);

const lexicon = await loadLexicon();
const phonemizer = await loadPhonemizer();
const dizione = await loadDizione();

function pageReaderThatRecordsWhatItWorksOut() {
  const arabicWords: string[] = [];
  const englishGuesses: string[] = [];
  const { model } = dizione;
  const readPage = createPageReader({
    lexicon,
    phonemizer: {
      phonemizeWord: (word) => {
        arabicWords.push(word);
        return phonemizer.phonemizeWord(word);
      },
    },
    dizione: new DizionePhonemizer(
      dizione.lexicon,
      dizione.aligner,
      {
        spellable: (word) => model.spellable(word),
        predict: (word) => {
          englishGuesses.push(word);
          return model.predict(word);
        },
      },
      dizione.homographs,
    ),
  });
  return { readPage, arabicWords, englishGuesses };
}

Deno.test("the cards of the contract's example get the contract's tokens and stress", () => {
  const readPage = createPageReader({ lexicon, phonemizer, dizione });
  assertEquals(
    readPage([
      { id: "contact", text: "مدرسة النور" },
      { id: "place", text: "مدرسة النور، شارع الجمهورية، دمنهور" },
    ]),
    // deno-fmt-ignore
    [
      {
        id: "contact",
        sentences: [{
          tokens: [1,31,44,14,34,44,22,46,13,3,46,32,32,49,34,6,2],
          stress: [0,0,0,0,0,1,0,0,0,0,0,0,0,1,0,0,0],
        }],
      },
      {
        id: "place",
        sentences: [{
          tokens: [1,31,44,14,34,44,22,46,13,3,46,32,32,49,34,5,24,45,34,50,29,3,46,33,16,48,31,30,48,34,46,36,36,44,5,14,44,31,44,32,30,49,34,6,2],
          stress: [0,0,0,0,0,1,0,0,0,0,0,0,0,1,0,0,0,1,0,0,0,0,0,0,0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,0,0,1,0,0,0],
        }],
      },
    ],
  );
});

Deno.test("a card with nothing to pronounce stays on the page, with no sentences", () => {
  const readPage = createPageReader({ lexicon, phonemizer, dizione });
  const cards = readPage([{ id: "explain", text: "★ ☎" }, {
    id: "contact",
    text: "مدرسة النور",
  }]);
  assertEquals(cards.map(({ id, sentences }) => [id, sentences.length]), [
    ["explain", 0],
    ["contact", 1],
  ]);
});

Deno.test("a cue in one card does not set the addressee of another", () => {
  const readPage = createPageReader({ lexicon, phonemizer, dizione });
  const cue = "يا مدام منى، لازم تبلغي المدرسة.";
  const addressed = "خد بطاقتك معاك.";
  const [alone] = readPage([{ id: "contact", text: addressed }]);
  const [inOneCard] = readPage([{ id: "todo", text: `${cue} ${addressed}` }]);
  const [, besideTheCue] = readPage([
    { id: "todo", text: cue },
    { id: "contact", text: addressed },
  ]);
  assertNotEquals(inOneCard.sentences.slice(-1), alone.sentences);
  assertEquals(besideTheCue, alone);
});

Deno.test("one card that cannot be read fails the whole page", () => {
  const readPage = createPageReader({ lexicon, phonemizer, dizione });
  assertThrows(
    () =>
      readPage([
        { id: "contact", text: "مدرسة النور" },
        { id: "explain", text: TOO_LONG_WORD },
      ]),
    WordTooLongError,
  );
});

Deno.test("a word is worked out once for a page, whatever card it is in", () => {
  const { readPage, arabicWords, englishGuesses } =
    pageReaderThatRecordsWhatItWorksOut();
  readPage([
    { id: "explain", text: `مدرسة النور ${UNKNOWN_ENGLISH_WORD}` },
    { id: "contact", text: `مدرسة النور ${UNKNOWN_ENGLISH_WORD}` },
  ]);
  assertEquals(arabicWords.length, new Set(arabicWords).size);
  assertEquals(englishGuesses, [UNKNOWN_ENGLISH_WORD]);
});

Deno.test("no word of a page is kept for the next page", () => {
  const { readPage, arabicWords, englishGuesses } =
    pageReaderThatRecordsWhatItWorksOut();
  const page = [{
    id: "contact",
    text: `مدرسة النور ${UNKNOWN_ENGLISH_WORD}`,
  }] as const;
  readPage(page);
  const workedOutForTheFirst = [...arabicWords];
  readPage(page);
  assertEquals(arabicWords, [...workedOutForTheFirst, ...workedOutForTheFirst]);
  assertEquals(englishGuesses, [UNKNOWN_ENGLISH_WORD, UNKNOWN_ENGLISH_WORD]);
});

Deno.test("no word is kept from a page that could not be read", () => {
  const { readPage, englishGuesses } = pageReaderThatRecordsWhatItWorksOut();
  assertThrows(
    () =>
      readPage([
        { id: "contact", text: UNKNOWN_ENGLISH_WORD },
        { id: "explain", text: TOO_LONG_WORD },
      ]),
    WordTooLongError,
  );
  readPage([{ id: "contact", text: UNKNOWN_ENGLISH_WORD }]);
  assertEquals(englishGuesses, [UNKNOWN_ENGLISH_WORD, UNKNOWN_ENGLISH_WORD]);
});
