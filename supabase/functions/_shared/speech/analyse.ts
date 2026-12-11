import { ARABIC_LOANS } from "./latin.ts";
import {
  AR,
  CLAUSE_PUNCT,
  pattern,
  prepareAfterNumbers,
  prepareBeforeNumbers,
  type PrepareStats,
  SLOT,
  type Slots,
  WS,
} from "./prepare.ts";
import { pythonStrip } from "./python-text.ts";
import { ARTICLE_IPA, bare, CLITIC_IPA, glue, NUMBER_SLOT, readNumbers } from "./read-numbers.ts";
import { VARIANTS } from "./variants.ts";

export const JOINER = String.fromCodePoint(0x2063);

export type Unit = {
  text: string;
  fixed: boolean;
  ipa: string[];
  prefix: string;
  hand: boolean;
  numeric: boolean;
  display: string;
  raw: string;
  future: boolean;
  liHost: string;
  nounOf: string;
  loan: boolean;
  unstressed: Set<number>;
};

export type Analysis = { clauses: Unit[][]; display: string; stats: PrepareStats };

export const PHRASES: readonly (readonly string[])[] = [
  ["إن", "شاء", "الله"],
  ["ان", "شاء", "الله"],
  ["ما", "شاء", "الله"],
  ["الحمد", "لله"],
  ["الله", "أكبر"],
  ["والله", "العظيم"],
  ["بسم", "الله"],
  ["كل", "سنة"],
  ["كتر", "خيرك"],
];

const PHRASES_BY_FIRST = Map.groupBy(PHRASES, (phrase) => phrase[0]);

const LOAN_PREFIXES = ["وبال", "وال", "بال", "فال", "لل", "كال", "عال", "ال", "و", "ب", "ل", "ف"];
const SHORT_STEM_CLITICS = new Set(["ب", "ل", "ف"]);

const CLAUSE_SPLIT = pattern(`[${CLAUSE_PUNCT}]+`);
const WHITESPACE_RUN = pattern(`${WS}+`);
const SLOT_IN_WORD = pattern(`[${SLOT}]`, "u");
const STARTS_WITH_NUMBER_SLOT = pattern(`^[${NUMBER_SLOT}]`, "u");
const STARTS_WITH_ARABIC = pattern(`^[${AR}]`, "u");

function unit(text: string, fields: Partial<Unit> = {}): Unit {
  return {
    text,
    fixed: false,
    ipa: [],
    prefix: "",
    hand: false,
    numeric: false,
    display: "",
    raw: "",
    future: false,
    liHost: "",
    nounOf: "",
    loan: false,
    unstressed: new Set(),
    ...fields,
  };
}

function pythonSplit(text: string): string[] {
  return text.split(WHITESPACE_RUN).filter((word) => word !== "");
}

function prefixIpa(prefix: string): string | undefined {
  return ARTICLE_IPA.get(prefix) ?? CLITIC_IPA.get(prefix);
}

type Loan = { wordsUsed: number; prefix: string; ipa: string[] };

function loan(words: readonly string[], i: number): Loan | null {
  const first = bare(words[i]);
  const next = i + 1 < words.length ? bare(words[i + 1]) : null;
  for (const prefix of ["", ...LOAN_PREFIXES]) {
    if (prefix && !first.startsWith(prefix)) continue;
    const stem = first.slice(prefix.length);
    if (!stem) continue;
    const keys: [number, string | null][] = [[2, next ? `${stem} ${next}` : null], [1, stem]];
    for (const [wordsUsed, key] of keys) {
      if (wordsUsed === 1 && [...stem].length <= 3 && SHORT_STEM_CLITICS.has(prefix)) continue;
      const loanIpa = key === null ? undefined : ARABIC_LOANS.get(key);
      if (loanIpa === undefined) continue;
      const ipa = pythonSplit(loanIpa);
      return { wordsUsed, prefix, ipa: prefix ? glue(prefixIpa(prefix)!, ipa) : ipa };
    }
  }
  return null;
}

function mergeCliticsWithNumbers(words: string[], slots: Slots): void {
  for (let j = words.length - 2; j >= 0; j--) {
    if (
      CLITIC_IPA.has(bare(words[j])) && STARTS_WITH_NUMBER_SLOT.test(words[j + 1]) &&
      !STARTS_WITH_ARABIC.test(slots.get(words[j + 1][0]).display)
    ) {
      words.splice(j, 2, bare(words[j]) + words[j + 1]);
    }
  }
}

function phraseAt(words: readonly string[], i: number, first: string): number {
  for (const phrase of PHRASES_BY_FIRST.get(first) ?? []) {
    const candidate = words.slice(i, i + phrase.length).map(bare);
    if (candidate.length === phrase.length && candidate.every((word, k) => word === phrase[k])) {
      return phrase.length;
    }
  }
  return 0;
}

function slotUnits(word: string, at: number, slots: Slots, units: Unit[]): string {
  const slot = slots.get(word[at]);
  let prefix = bare(word.slice(0, at));
  let ipa = [...slot.ipa];
  const article = ARTICLE_IPA.get(prefix);
  const clitic = CLITIC_IPA.get(prefix);
  if (article !== undefined) {
    ipa = glue(article, ipa);
  } else if (clitic !== undefined) {
    ipa = glue(clitic, ipa);
  } else if (prefix) {
    units.push(unit(prefix, { display: prefix }));
    prefix = "";
  }
  if (ipa.length > 0) {
    units.push(unit(prefix + JOINER, {
      fixed: true,
      ipa,
      prefix,
      hand: slot.hand,
      numeric: slot.numeric,
      display: prefix + slot.display,
    }));
  }
  return word.slice(at + 1);
}

function clauseUnits(clause: string, slots: Slots): Unit[] {
  const words = pythonSplit(clause);
  mergeCliticsWithNumbers(words, slots);
  const units: Unit[] = [];
  let i = 0;
  while (i < words.length) {
    const word = words[i];
    const slotAt = word.search(SLOT_IN_WORD);
    if (slotAt >= 0) {
      const rest = slotUnits(word, slotAt, slots, units);
      if (rest) words.splice(i + 1, 0, rest);
      i += 1;
      continue;
    }
    const found = loan(words, i);
    if (found) {
      units.push(unit(found.prefix + JOINER, {
        fixed: true,
        ipa: found.ipa,
        prefix: found.prefix,
        hand: true,
        display: words.slice(i, i + found.wordsUsed).join(" "),
        loan: true,
      }));
      i += found.wordsUsed;
      continue;
    }
    const phraseLength = phraseAt(words, i, bare(word));
    if (phraseLength > 0) {
      const text = words.slice(i, i + phraseLength).join(" ");
      units.push(unit(text, { display: text }));
      i += phraseLength;
      continue;
    }
    units.push(unit(VARIANTS.get(word) ?? word, { display: word }));
    i += 1;
  }
  return units;
}

export function analyse(text: string): Analysis {
  if (!pythonStrip(text)) {
    return {
      clauses: [],
      display: "",
      stats: { scriptStripped: 0, latinTransliterated: 0, symbolsStripped: 0 },
    };
  }
  const before = prepareBeforeNumbers(text);
  const prepared = prepareAfterNumbers({
    ...before,
    text: readNumbers(before.text, before.slots),
  });
  const clauses = prepared.text.split(CLAUSE_SPLIT)
    .map((clause) => clauseUnits(clause, prepared.slots))
    .filter((units) => units.length > 0);
  const display = clauses.flat().map((u) => u.display).join(" ");
  return { clauses, display, stats: prepared.stats };
}
