import type { ModelExplanation } from "../../functions/_shared/schemas/explain-output.schema.ts";
import { normalise } from "./metrics.ts";

export type ExplainedPage = Omit<ModelExplanation, "status" | "explain"> & {
  readonly status: ModelExplanation["status"] | "partial";
  readonly explain: readonly string[];
};

export type PageCard =
  | "title"
  | "explain"
  | "todo"
  | "date"
  | "caution"
  | "contact"
  | "place";

export interface PhraseRule {
  readonly name: string;
  readonly anyOf: readonly (string | RegExp)[];
  readonly in?: PageCard;
}

export interface PaperFacts {
  readonly mustSay: readonly PhraseRule[];
  readonly mustNotSay: readonly PhraseRule[];
  readonly dates: readonly (string | null)[];
  readonly asksForSomething: boolean | null;
  readonly mayBeRefused?: boolean;
}

export interface FactScore {
  readonly refused: boolean;
  readonly missing: readonly string[];
  readonly invented: readonly string[];
  readonly dateOk: boolean;
  readonly actionOk: boolean;
  readonly formalWords: number;
  readonly correct: boolean;
}

const FORMAL_WORDS = new Set([
  "هذا",
  "هذه",
  "يرجي",
  "الرجاء",
  "سيتم",
  "سوف",
  "التي",
  "الذي",
  "لديك",
  "لاستكمال",
  "صباحا",
  "مساء",
  "يحتوي",
  "تحتوي",
  "وذلك",
]);

const MONTHS = [
  "يناير",
  "فبراير",
  "مارس",
  "ابريل",
  "مايو",
  "يونيو",
  "يوليو",
  "اغسطس",
  "سبتمبر",
  "اكتوبر",
  "نوفمبر",
  "ديسمبر",
];

export const DEADLINE_WORDS: readonly RegExp[] = [/اخر (ميعاد|موعد|معاد|يوم|فرصه|مهله)/];

export function onDay(day: number, month: number): readonly RegExp[] {
  return [
    new RegExp(`(?<!\\d)0?${day} (شهر )?${MONTHS[month - 1]}`),
    new RegExp(`(?<![\\d/])0?${day}/0?${month}(?!\\d)`),
  ];
}

export function foldForFacts(text: string): string {
  return normalise(text)
    .replaceAll("٫", ".")
    .replace(/(?<=\d)[,٬](?=\d{3}(?!\d))/g, "")
    .replace(/(\d+\.\d*?[1-9])0+(?!\d)|(\d+)\.0+(?!\d)/g, "$1$2");
}

function mentions(text: string, phrase: string | RegExp): boolean {
  if (phrase instanceof RegExp) return phrase.test(text);
  const folded = foldForFacts(phrase);
  const escaped = folded.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  const before = /^\d/.test(folded) ? "(?<![\\d.])" : "";
  const after = /\d$/.test(folded) ? "(?!\\d|\\.\\d)" : "";
  return new RegExp(`${before}${escaped}${after}`).test(text);
}

function cardTexts(page: ExplainedPage): Readonly<Record<PageCard, string>> {
  return {
    title: page.paper.title,
    explain: page.explain.join(" "),
    todo: page.todo.text,
    date: page.date?.text ?? "",
    caution: page.caution?.text ?? "",
    contact: page.contact === null ? "" : `${page.contact.name} ${page.contact.phone}`,
    place: page.place?.text ?? "",
  };
}

function isSaid(cards: Readonly<Record<PageCard, string>>, rule: PhraseRule): boolean {
  const spoken = rule.in === undefined ? Object.values(cards).join(" | ") : cards[rule.in];
  const text = foldForFacts(spoken);
  return rule.anyOf.some((phrase) => mentions(text, phrase));
}

export function countFormalWords(text: string): number {
  return foldForFacts(text).split(/[^\p{L}]+/u).filter((word) => FORMAL_WORDS.has(word)).length;
}

export function scoreFacts(page: ExplainedPage, facts: PaperFacts): FactScore {
  if (page.status === "unsupported") {
    return {
      refused: true,
      missing: [],
      invented: [],
      dateOk: true,
      actionOk: true,
      formalWords: 0,
      correct: facts.mayBeRefused === true,
    };
  }

  const cards = cardTexts(page);
  const missing = facts.mustSay.filter((rule) => !isSaid(cards, rule)).map((rule) => rule.name);
  const invented = facts.mustNotSay.filter((rule) => isSaid(cards, rule)).map((rule) => rule.name);
  const dateOk = facts.dates.includes(page.date?.date ?? null);
  const actionOk = facts.asksForSomething === null ||
    page.todo.required === facts.asksForSomething;
  const written = [cards.title, cards.explain, cards.todo, cards.date, cards.caution].join(" ");

  return {
    refused: false,
    missing,
    invented,
    dateOk,
    actionOk,
    formalWords: countFormalWords(written),
    correct: missing.length === 0 && invented.length === 0 && dateOk,
  };
}
