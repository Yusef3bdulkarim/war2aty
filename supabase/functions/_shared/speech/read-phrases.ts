import { analyse } from "./analyse.ts";
import { type Addressee, detectAddressee } from "./gender.ts";
import type { Lexicon } from "./lexicon.ts";
import { readInContext } from "./voice-context.ts";
import { finishPhrase } from "./voice-finish.ts";
import { applyJobs } from "./voice-jobs.ts";
import { readUnits, type SayWord } from "./voice-reading.ts";

export type Sentence = {
  readonly phrases: readonly string[];
  readonly context: string;
  readonly addressee: Addressee | null;
};

export function readPhrases(sentence: Sentence, lex: Lexicon, say: SayWord): string[] {
  const phrases = sentence.phrases.map((phrase) => analyse(phrase).clauses);
  const clauses = phrases.flat();
  const units = clauses.flat();
  const addressee = sentence.addressee ?? detectAddressee(sentence.context, lex) ?? "m";
  readUnits(units, lex, say);
  applyJobs(units, readInContext(clauses, addressee, lex), lex, say);
  return phrases.map((phrase) => finishPhrase(phrase, lex));
}
