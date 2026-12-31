export const MONTH_NAMES = [
  "يناير",
  "فبراير",
  "مارس",
  "أبريل",
  "مايو",
  "يونيو",
  "يوليو",
  "أغسطس",
  "سبتمبر",
  "أكتوبر",
  "نوفمبر",
  "ديسمبر",
];

const MONTH_PATTERNS = [
  /يناير/,
  /فبراير/,
  /مارس/,
  /[أإا]بريل/,
  /مايو/,
  /يوني[وةه]/,
  /يولي[وةه]/,
  /[أا]غسطس/,
  /سبتمبر/,
  /[أا]كتوبر/,
  /نوفمبر/,
  /ديسمبر/,
];

export const MONTH_NAME = new RegExp(MONTH_PATTERNS.map((pattern) => pattern.source).join("|"));

export function monthNumberOf(name: string): number {
  return MONTH_PATTERNS.findIndex((pattern) => pattern.test(name)) + 1;
}
