import type { Unit } from "./analyse.ts";
import type { Lexicon } from "./lexicon.ts";
import { caireneStress, finishWord, shortenUnstressed } from "./postprocess.ts";
import { bare } from "./read-numbers.ts";
import { constructState, elideArticle, numerals, type SandhiUnit, walla } from "./sandhi.ts";

export type FinishUnit = SandhiUnit & Pick<Unit, "hand" | "loan" | "unstressed">;

const CLITIC_END = /(?:ها|هم|كم|نا|ني|لي|له|لك|تك|تي|ته|ية|يه|يات|يين)$/;
const VOICE_WORD = "(?:[btdkɡqʔfvpszʃʒxɣħʕhmnlrwj]|[ˈˌ](?=[aiueoɑ])|[aiueoɑ]ː?)+";
const VOICE_LINE = new RegExp(`^(?:${VOICE_WORD}(?: ${VOICE_WORD})*)?$`);

export class UnspeakablePhonesError extends Error {
  constructor() {
    super("the voice has no token for a phone of this phrase");
    this.name = "UnspeakablePhonesError";
  }
}

function stressed(word: string, unit: FinishUnit): string {
  const marked = word.includes("ˈ") ? word : caireneStress(word);
  return !unit.hand && CLITIC_END.test(bare(unit.text)) ? shortenUnstressed(marked) : marked;
}

function finishClause(clause: readonly FinishUnit[], lex: Lexicon): string[] {
  const units = clause.filter((unit) => unit.ipa.length > 0);
  for (const unit of units) {
    unit.ipa = unit.ipa.map((word) => finishWord(word, !unit.hand, unit.loan));
  }
  numerals(units);
  walla(units);
  constructState(units, lex);
  elideArticle(units);
  return units.flatMap((unit) =>
    unit.ipa.map((word, i) => unit.unstressed.has(i) ? word : stressed(word, unit))
  ).filter((word) => word !== "");
}

export function finishPhrase(clauses: readonly (readonly FinishUnit[])[], lex: Lexicon): string {
  const line = clauses.flatMap((clause) => finishClause(clause, lex)).join(" ");
  if (!VOICE_LINE.test(line)) throw new UnspeakablePhonesError();
  return line;
}
