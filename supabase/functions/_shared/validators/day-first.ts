import type { ModelExplanation } from "../schemas/explain-output.schema.ts";
import { MONTH_NAME, MONTH_NAMES, monthNumberOf } from "./month-names.ts";
import { isDayBesideMonthName } from "./printed-date.ts";
import { normaliseDigits } from "./text-matching.ts";

const MONTHS_IN_A_YEAR = 12;
const LAST_DAY_OF_ANY_MONTH = 31;

const GAP = "[\\s\\u200e\\u200f]*";
const NUMERIC_DATE = new RegExp(
  `(?<![\\d/.-])(\\d{4}|\\d{1,2})${GAP}([/.-])${GAP}(\\d{1,2})` +
    `(?:${GAP}\\2${GAP}(\\d{4}|\\d{1,2}))?(?![\\d/-])`,
  "g",
);

interface PrintedDate {
  readonly day: number;
  readonly month: number;
  readonly year: number | null;
  readonly order: "day first" | "month first" | "either";
}

function printedDateOf([, first, separator, second, third]: RegExpMatchArray): PrintedDate | null {
  const isYearFirst = first.length === 4;
  if (third === undefined && (isYearFirst || separator !== "/")) return null;
  if (isYearFirst && third.length === 4) return null;

  const [a, b] = isYearFirst ? [Number(third), Number(second)] : [Number(first), Number(second)];
  const isMonthFirst = !isYearFirst && b > MONTHS_IN_A_YEAR;
  const [day, month] = isMonthFirst ? [b, a] : [a, b];
  if (day < 1 || day > LAST_DAY_OF_ANY_MONTH || month < 1 || month > MONTHS_IN_A_YEAR) return null;

  return {
    day,
    month,
    year: yearOf(isYearFirst ? first : third),
    order: isMonthFirst
      ? "month first"
      : !isYearFirst && a > MONTHS_IN_A_YEAR
      ? "day first"
      : "either",
  };
}

function yearOf(digits: string | undefined): number | null {
  if (digits === undefined) return null;
  return digits.length === 4 ? Number(digits) : 2000 + Number(digits);
}

type IsSwapped = (day: number, month: number, year: number | null) => boolean;

function swapDetectorFor(reading: string): IsSwapped {
  const dates = [...normaliseDigits(reading).matchAll(NUMERIC_DATE)]
    .map(printedDateOf)
    .filter((date) => date !== null);
  const isWrittenMonthFirst = dates.some((date) => date.order === "month first") &&
    !dates.some((date) => date.order === "day first");

  const isPrinted: IsSwapped = (day, month, year) =>
    dates.some((date) =>
      date.day === day && date.month === month &&
      (year === null || date.year === null || date.year === year)
    );

  return (day, month, year) =>
    !isWrittenMonthFirst && day !== month && day <= MONTHS_IN_A_YEAR &&
    !isPrinted(day, month, year) && isPrinted(month, day, year) &&
    !isDayBesideMonthName(day, month, reading);
}

const DIGIT = "[\\d٠-٩]";
const DAY_AND_MONTH_NAME = new RegExp(
  `(?<!${DIGIT})(${DIGIT}{1,2})(\\s+(?:من\\s+)?)(${MONTH_NAME.source})` +
    `(?=(?:\\s+(?:سنة\\s+)?(${DIGIT}{4})(?!${DIGIT}))?)`,
  "g",
);
const DAY_FIRST_DATE = new RegExp(
  `(?<!${DIGIT})(${DIGIT}{1,2})([/-])(${DIGIT}{1,2})([/-]${DIGIT}{4})(?!${DIGIT})`,
  "g",
);
const YEAR_FIRST_DATE = new RegExp(
  `(?<!${DIGIT})(${DIGIT}{4}[/-])(${DIGIT}{1,2})([/-])(${DIGIT}{1,2})(?!${DIGIT})`,
  "g",
);

const numberIn = (text: string) => Number(normaliseDigits(text).replace(/\D/g, ""));

function inTheDigitsOf(sample: string, value: number): string {
  if (/\d/.test(sample)) return String(value);
  return String(value).replaceAll(
    /\d/g,
    (digit) => String.fromCharCode(0x0660 + Number(digit)),
  );
}

function textReadDayFirst(text: string, isSwapped: IsSwapped): string {
  return text
    .replaceAll(DAY_AND_MONTH_NAME, (written, day, gap, name, year) => {
      const month = monthNumberOf(name);
      if (!isSwapped(numberIn(day), month, year === undefined ? null : numberIn(year))) {
        return written;
      }
      return `${inTheDigitsOf(day, month)}${gap}${MONTH_NAMES[numberIn(day) - 1]}`;
    })
    .replaceAll(
      DAY_FIRST_DATE,
      (written, day, separator, month, year) =>
        isSwapped(numberIn(day), numberIn(month), numberIn(year))
          ? `${month}${separator}${day}${year}`
          : written,
    )
    .replaceAll(
      YEAR_FIRST_DATE,
      (written, year, month, separator, day) =>
        isSwapped(numberIn(day), numberIn(month), numberIn(year))
          ? `${year}${day}${separator}${month}`
          : written,
    );
}

export function withDatesReadDayFirst(
  explanation: ModelExplanation,
  reading: string,
): ModelExplanation {
  const isSwapped = swapDetectorFor(reading);
  const corrected = (text: string) => textReadDayFirst(text, isSwapped);
  const { paper, explain, todo, date, caution } = explanation;

  return {
    ...explanation,
    paper: { ...paper, title: corrected(paper.title) },
    explain: explain.map(corrected),
    todo: { ...todo, text: corrected(todo.text) },
    date: date === null
      ? null
      : { ...date, date: corrected(date.date), text: corrected(date.text) },
    caution: caution === null ? null : { ...caution, text: corrected(caution.text) },
  };
}
