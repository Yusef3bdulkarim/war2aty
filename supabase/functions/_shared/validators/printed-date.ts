import { normaliseDigits } from "./text-matching.ts";

const MONTH_WORDS: readonly RegExp[] = [
  /^(يناير|jan(uary)?)$/,
  /^(فبراير|feb(ruary)?)$/,
  /^(مارس|mar(ch)?)$/,
  /^([أإا]بريل|apr(il)?)$/,
  /^(مايو|may)$/,
  /^(يوني[وةه]|june?)$/,
  /^(يولي[وةه]|july?)$/,
  /^([أا]غسطس|aug(ust)?)$/,
  /^(سبتمبر|sept?(ember)?)$/,
  /^([أا]كتوبر|oct(ober)?)$/,
  /^(نوفمبر|nov(ember)?)$/,
  /^(ديسمبر|dec(ember)?)$/,
];

interface DatePart {
  readonly value: number;
  readonly isMonthName: boolean;
}

function monthOfWord(word: string): number | null {
  const bare = word.replace(/^(?:[ولب]|لل)(?=.{4,})/, "");
  const index = MONTH_WORDS.findIndex((pattern) => pattern.test(word) || pattern.test(bare));
  return index === -1 ? null : index + 1;
}

function datePartsOf(text: string): DatePart[] {
  const tokens = normaliseDigits(text).toLowerCase().match(/\d+|\p{L}+/gu) ?? [];
  return tokens.flatMap((token): DatePart[] => {
    if (/^\d/.test(token)) return [{ value: Number(token), isMonthName: false }];
    const month = monthOfWord(token);
    return month === null ? [] : [{ value: month, isMonthName: true }];
  });
}

export function isDayPrinted(day: number, month: number, reading: string): boolean {
  const parts = datePartsOf(reading);
  const isDay = (part: DatePart) => !part.isMonthName && part.value === day;
  const isMonth = (part: DatePart) => part.value === month;
  return parts.some((part, index) => {
    const next = parts[index + 1];
    if (next === undefined) return false;
    return (isDay(part) && isMonth(next)) || (isMonth(part) && isDay(next));
  });
}
