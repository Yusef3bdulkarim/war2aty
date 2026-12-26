import { type DizionePhonemizer, loadDizione } from "./dizione-phonemizer.ts";
import { type Lexicon, loadLexicon } from "./lexicon.ts";
import { loadPhonemizer, type Phonemizer } from "./phonemizer.ts";
import { readPassage, type Utterance } from "./read-passage.ts";
import type { CardId, WrittenCard } from "./speech-request.ts";

export interface SpokenCard {
  readonly id: CardId;
  readonly sentences: readonly Utterance[];
}
export type PageReader = (cards: readonly WrittenCard[]) => readonly SpokenCard[];
export interface VoiceFrontEnd {
  readonly lexicon: Lexicon;
  readonly phonemizer: Phonemizer;
  readonly dizione: DizionePhonemizer;
}

export async function loadPageReader(): Promise<PageReader> {
  const [lexicon, phonemizer, dizione] = await Promise.all([
    loadLexicon(),
    loadPhonemizer(),
    loadDizione(),
  ]);
  return createPageReader({ lexicon, phonemizer, dizione });
}

export function createPageReader({ lexicon, phonemizer, dizione }: VoiceFrontEnd): PageReader {
  return (cards) => {
    const readingsOfThisPage = new Map<string, string>();
    const say = (word: string): string => {
      const reading = readingsOfThisPage.get(word) ?? phonemizer.phonemizeWord(word);
      readingsOfThisPage.set(word, reading);
      return reading;
    };
    const english = (run: string) => dizione.english(run);

    try {
      return cards.map(({ id, text }) => ({
        id,
        sentences: readPassage(text, { lexicon, say, english }),
      }));
    } finally {
      dizione.forgetWords();
    }
  };
}
