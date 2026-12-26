import { hasPythonAlnum, isPythonAlnum, PYTHON_WHITESPACE, pythonStrip } from "./python-text.ts";

const ARABIC_INDIC_DIGIT = /[٠-٩]/g;
const SPACE_RUN = new RegExp(`[${PYTHON_WHITESPACE}\\ufeff]+`, "gu");
const TEXT_END = new RegExp(`[${PYTHON_WHITESPACE}\\ufeff]+$`, "u");
const SENTENCE_END = new RegExp(
  `(?:(?<=[.!?؟…])|(?<=[.!?؟…]["')\\]»]))[${PYTHON_WHITESPACE}]+(?=[^${PYTHON_WHITESPACE}])`,
  "u",
);
const NOT_AN_END =
  /(?:\b(?:mr|mrs|ms|dr|prof|sr|jr|st|vs|etc|no|inc|ltd|co|e\.g|i\.e|a\.m|p\.m)|\b[A-Z])\.$/i;
const NOT_AN_END_ARABIC = new RegExp(
  `(?:^|[${PYTHON_WHITESPACE}(])(?:[\\u0621-\\u064A]\\.)+$`,
  "u",
);
const CLAUSE_END = new RegExp(`(?<=[,;:—،؛])[${PYTHON_WHITESPACE}]+`, "u");
const CLOSING_MARKS = new Set(['"', "'", "”", "’", ")", "]", "»"]);
const MARKS_AFTER_A_WORD = new Set([".", "!", "?", "…", ",", ";", ":"]);
const MARKS_ON_THEIR_OWN = new Set([".", "!", "?", "…"]);
const PAUSES_ON_THEIR_OWN = new Set([",", ";", ":"]);

export function foldDigits(text: string): string {
  return text.replace(
    ARABIC_INDIC_DIGIT,
    (digit) => String.fromCharCode(digit.charCodeAt(0) - 0x0660 + 0x30),
  );
}

export function finished(text: string): string {
  const body = text.replace(TEXT_END, "");
  if (!body) return text;
  const lastWord = [...body.split(SPACE_RUN).at(-1)!];
  const marked = lastWord.some(isPythonAlnum)
    ? MARKS_AFTER_A_WORD.has(withoutClosingMarks(lastWord).at(-1) ?? "")
    : lastWord.some((char) => MARKS_ON_THEIR_OWN.has(char)) ||
      PAUSES_ON_THEIR_OWN.has(lastWord.join(""));
  return marked ? text : `${body}.`;
}

export function sentences(text: string): string[] {
  const parts: string[] = [];
  let current = "";
  for (const piece of pythonStrip(text.replace(SPACE_RUN, " ")).split(SENTENCE_END)) {
    current = current ? `${current} ${piece}` : piece;
    if (!NOT_AN_END.test(current) && !NOT_AN_END_ARABIC.test(current)) {
      parts.push(current);
      current = "";
    }
  }
  if (current) parts.push(current);
  return parts.filter(hasPythonAlnum);
}

export function shorter(text: string): string[] {
  const clauses = text.split(CLAUSE_END);
  if (clauses.length > 1) return clauses;
  const words = text.split(" ");
  if (words.length < 2) return [];
  const half = Math.ceil(words.length / 2);
  return [words.slice(0, half).join(" "), words.slice(half).join(" ")];
}

function withoutClosingMarks(chars: string[]): string[] {
  let end = chars.length;
  while (end > 0 && CLOSING_MARKS.has(chars[end - 1])) end--;
  return chars.slice(0, end);
}
