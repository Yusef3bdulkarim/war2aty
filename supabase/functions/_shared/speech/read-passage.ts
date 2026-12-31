import type { Phones } from "./dizione-symbols.ts";
import { type Addressee, detectAddressee } from "./gender.ts";
import type { Lexicon } from "./lexicon.ts";
import { readPhrases } from "./read-phrases.ts";
import { finished, foldDigits, sentences, shorter } from "./sentences.ts";
import { arabicText, phonemize } from "./tokens.ts";
import type { SayWord } from "./voice-reading.ts";

export type Utterance = {
  readonly tokens: readonly number[];
  readonly stress: readonly number[];
};
export type PassageReaders = {
  readonly lexicon: Lexicon;
  readonly say: SayWord;
  readonly english: (run: string) => readonly Phones[];
};

const MODEL_MAX_TOKENS = 512;
export const UTTERANCE_LIMIT = MODEL_MAX_TOKENS - 12;
const PRIVATE_USE = /\p{Co}/gu;

export class WordTooLongError extends Error {
  override name = "WordTooLongError";

  constructor() {
    super("a single word is too long for one utterance");
  }
}

export function readPassage(
  text: string,
  { lexicon, say, english }: PassageReaders,
): Utterance[] {
  const passage = foldDigits(text.replace(PRIVATE_USE, " "));
  const cuedAddressee = (written: string): Addressee | null =>
    detectAddressee(arabicText(written), lexicon);
  const passageAddressee = cuedAddressee(passage);

  const read = (piece: string): Utterance[] => {
    const addressee = cuedAddressee(piece) ?? passageAddressee;
    const phonemized = phonemize(piece, {
      arabic: (phrases, context) => readPhrases({ phrases, context, addressee }, lexicon, say),
      english,
    });
    if (!phonemized) return [];
    const { tokens, stress } = phonemized;
    if (tokens.length <= UTTERANCE_LIMIT) return [{ tokens, stress }];
    const pieces = shorter(piece);
    if (pieces.length === 0) throw new WordTooLongError();
    return pieces.flatMap(read);
  };

  return sentences(finished(passage)).flatMap(read);
}
