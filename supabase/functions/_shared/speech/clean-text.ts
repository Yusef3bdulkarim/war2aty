import { PYTHON_WHITESPACE, pythonStrip } from "./python-text.ts";

const SPACE = `[${PYTHON_WHITESPACE}]`;
export const HELD_NUMBER_SEPARATOR: Readonly<Record<string, string>> = {
  ".": String.fromCodePoint(0xe0a1),
  ",": String.fromCodePoint(0xe0a2),
  ":": String.fromCodePoint(0xe0a3),
};
const NUMBER_SEPARATOR = /(?<=\p{Nd})[.,:](?=\p{Nd})/gu;
const TATWEEL_BEFORE_NO_LATIN = new RegExp(`ـ(?!${SPACE}*[A-Za-z0-9])`, "gu");
const DOUBLE_PLUS = /(?<=[A-Za-z0-9])\+\+/g;
const PLUS_BETWEEN_WORDS = new RegExp(
  `(?<=[A-Za-z0-9])${SPACE}*\\+${SPACE}*(?=[A-Za-z0-9])`,
  "gu",
);
const AMPERSAND_BETWEEN_WORDS = new RegExp(
  `(?<=[A-Za-z])${SPACE}*&${SPACE}*(?=[A-Za-z])`,
  "gu",
);
const QUOTES_AND_BRACKETS = /["«»“”()\[\]{}<>*_~`|/\\]/g;
const HYPHEN_INSIDE_A_WORD = /(?<=[A-Za-z0-9])-(?=[A-Za-z0-9])/g;
const HYPHEN = new RegExp(`${SPACE}*-${SPACE}*`, "gu");
const DOT_INSIDE_A_NAME = /(?<=[A-Za-z])\.(?=[A-Za-z])/g;
const DIGIT_ARABIC_BOUNDARY = /(?<=[0-9])(?=[ء-ي])|(?<=[ء-ي])(?=[0-9])/g;
const TATWEEL = new RegExp(`ـ${SPACE}*`, "gu");
const SPACE_RUN = new RegExp(`${SPACE}+`, "gu");

export function cleanText(text: string): string {
  const cleaned = text
    .normalize("NFC")
    .replaceAll("’", "'")
    .replaceAll("‘", "'")
    .replace(NUMBER_SEPARATOR, (separator) => HELD_NUMBER_SEPARATOR[separator])
    .replace(TATWEEL_BEFORE_NO_LATIN, "")
    .replace(DOUBLE_PLUS, " plus plus")
    .replace(PLUS_BETWEEN_WORDS, " plus ")
    .replace(AMPERSAND_BETWEEN_WORDS, " and ")
    .replaceAll("&", " و ")
    .replace(QUOTES_AND_BRACKETS, " ")
    .replace(HYPHEN_INSIDE_A_WORD, " ")
    .replace(HYPHEN, " ")
    .replace(DOT_INSIDE_A_NAME, " dot ")
    .replace(DIGIT_ARABIC_BOUNDARY, " ")
    .replace(TATWEEL, "ـ ")
    .replace(SPACE_RUN, " ");
  return pythonStrip(cleaned);
}
