import { HELD_NUMBER_SEPARATOR } from "./clean-text.ts";
import { PYTHON_WHITESPACE } from "./python-text.ts";

export type WrittenArticle = { readonly prefix: string; readonly article: "" | "ال" | "لل" };
export type Run =
  | { kind: "ar"; text: string }
  | { kind: "en"; text: string; article: WrittenArticle | null };
export type ArticlePhone = readonly [phone: string, optional: boolean];

const SPACES = new RegExp(`[${PYTHON_WHITESPACE}]+`, "u");
const ARTICLE = /^([وف]?[بك]?|[وف]?ع)(ال|لل)ـ$/;
const BARE_PREFIX = /^([وف]?[بكل])ـ$/;
const LATIN_WORD = /^[0-9]*[A-Za-z][A-Za-z0-9']*$/;
const HELD = Object.values(HELD_NUMBER_SEPARATOR).join("");
const HELD_SEPARATOR = new RegExp(`[${HELD}]`, "g");
const NUMBER = new RegExp(`^[0-9${HELD}]+$`);
const ARABIC_LETTER = /[ء-يٱ]/;
const WRITTEN_SEPARATOR = new Map(
  Object.entries(HELD_NUMBER_SEPARATOR).map(([written, held]) => [held, written]),
);

const PREFIX_PHONES: Readonly<Record<string, readonly string[]>> = {
  "و": ["w", "i"],
  "ف": ["f", "a"],
  "ب": ["b", "i"],
  "ك": ["k", "a"],
  "ع": ["ʕ", "a"],
  "ل": ["l", "i"],
};
const ENGLISH_SUN_PHONES = new Set(["t", "d", "s", "z", "n", "l", "ɹ", "ʃ", "θ", "ð"]);

export function runs(phrase: string): Run[] {
  const out: Run[] = [];
  let article: WrittenArticle | null = null;
  for (const word of phrase.split(SPACES)) {
    const written = writtenArticle(word);
    if (written) {
      article = written;
      continue;
    }
    const open: Run | undefined = article ? undefined : out.at(-1);
    const kind = kindOf(word, open);
    if (!kind) continue;
    const text = NUMBER.test(word) ? writtenNumber(word, kind) : word;
    if (open?.kind === kind) {
      open.text += ` ${text}`;
    } else if (kind === "en") {
      out.push({ kind, text, article });
    } else {
      out.push({ kind, text: article ? article.prefix + article.article + text : text });
    }
    article = null;
  }
  return out;
}

export function articlePhones(
  { prefix, article }: WrittenArticle,
  firstPhone: string,
  phraseInitial: boolean,
): ArticlePhone[] {
  const prefixPhones = [...prefix].flatMap((letter) => PREFIX_PHONES[letter]);
  if (!article) return prefixPhones.map(alwaysSaid);
  const lam = ENGLISH_SUN_PHONES.has(firstPhone) ? firstPhone : "l";
  if (article === "لل") return [...prefixPhones, "l", "i", lam].map(alwaysSaid);
  if (prefix) return [...prefixPhones, lam].map(alwaysSaid);
  return phraseInitial ? [["ʔ", true], ["i", false], [lam, false]] : [["i", true], [lam, false]];
}

function writtenArticle(word: string): WrittenArticle | null {
  const withArticle = ARTICLE.exec(word);
  if (withArticle) {
    return { prefix: withArticle[1], article: withArticle[2] as "ال" | "لل" };
  }
  const barePrefix = BARE_PREFIX.exec(word);
  return barePrefix && { prefix: barePrefix[1], article: "" };
}

function kindOf(word: string, open: Run | undefined): Run["kind"] | null {
  if (LATIN_WORD.test(word)) return "en";
  if (NUMBER.test(word)) return open?.kind === "en" ? "en" : "ar";
  return ARABIC_LETTER.test(word) ? "ar" : null;
}

function writtenNumber(word: string, kind: Run["kind"]): string {
  const number = word.replace(HELD_SEPARATOR, (held) => WRITTEN_SEPARATOR.get(held)!);
  return kind === "en" ? number.replaceAll(".", " point ") : number;
}

function alwaysSaid(phone: string): ArticlePhone {
  return [phone, false];
}
