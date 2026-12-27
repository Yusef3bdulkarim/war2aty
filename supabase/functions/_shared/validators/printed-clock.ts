import { isWellFormedTime } from "./date-validator.ts";
import { normaliseDigits } from "./text-matching.ts";

interface PrintedClock {
  readonly hour: number;
  readonly minute: number;
  readonly marker: string | null;
  readonly hasMinutes: boolean;
}

const FULL_DATE = /\d{1,4}[/.-]\d{1,2}[/.-]\d{1,4}/g;
const DIACRITICS_AND_TATWEEL = /[\u064B-\u0652\u0640]/g;

const BEFORE_NOON = "صباحا|صباح|الصبح|قبل الظهر|قبل الضهر|الفجر|فجرا|ص|a\\.?m\\.?";
const AFTER_NOON = "مساءا|مساء|بعد الظهر|بعد الضهر|العصر|عصرا|المغرب|العشاء|العشا|م|p\\.?m\\.?";
const NOON = "الظهر|ظهرا|الضهر";
const NIGHT = "بالليل|ليلا";

const isBeforeNoon = new RegExp(`^(?:${BEFORE_NOON})$`, "i");
const isAfterNoon = new RegExp(`^(?:${AFTER_NOON})$`, "i");
const isNoon = new RegExp(`^(?:${NOON})$`);

const CLOCK = new RegExp(
  "(?<![\\d/.:,])(الساع[ةه]\\s*:?\\s*)?" +
    "(\\d{1,2})(?:\\s*:\\s*(\\d{2})|\\.(\\d{2}))?(?::\\d{2})?(?![\\d/:]|\\.\\d)" +
    `(?:[^\\S\\n]*(${BEFORE_NOON}|${AFTER_NOON}|${NOON}|${NIGHT})(?![\\p{L}\\d]))?`,
  "giu",
);

function printedClocks(text: string): PrintedClock[] {
  const readable = normaliseDigits(text)
    .replaceAll(DIACRITICS_AND_TATWEEL, "")
    .replaceAll(FULL_DATE, " ");

  const clocks: PrintedClock[] = [];
  for (const match of readable.matchAll(CLOCK)) {
    const [, introduction, hourText, colonMinutes, dotMinutes, marker] = match;
    const isClock = introduction !== undefined || colonMinutes !== undefined ||
      marker !== undefined;
    if (!isClock) continue;

    const hour = Number(hourText);
    const minute = Number(colonMinutes ?? dotMinutes ?? 0);
    if (hour > 23 || minute > 59) continue;
    clocks.push({
      hour,
      minute,
      marker: marker ?? null,
      hasMinutes: colonMinutes !== undefined || dotMinutes !== undefined,
    });
  }
  return clocks;
}

function hourOnDayClock({ hour, marker }: PrintedClock): number {
  if (marker === null || hour === 0 || hour > 12) return hour;
  const morning = hour % 12;
  const evening = morning + 12;
  if (isBeforeNoon.test(marker)) return morning;
  if (isAfterNoon.test(marker)) return evening;
  if (isNoon.test(marker)) return hour === 10 || hour === 11 ? morning : evening;
  return morning < 5 ? morning : evening;
}

function possibleMinutesOfDay(clock: PrintedClock): number[] {
  const hour = hourOnDayClock(clock);
  const couldBeEitherHalf = clock.marker === null && hour >= 1 && hour <= 12;
  const hours = couldBeEitherHalf ? [hour % 12, (hour % 12) + 12] : [hour];
  return hours.map((possible) => possible * 60 + clock.minute);
}

function minutesOfDay(time: string): number {
  const [hour, minute] = time.split(":").map(Number);
  return hour * 60 + minute;
}

export function isTimePrinted(time: string, reading: string): boolean {
  if (!isWellFormedTime(time)) return false;
  const wanted = minutesOfDay(time);
  return printedClocks(reading).some((clock) =>
    (clock.hasMinutes || clock.marker !== null) &&
    hourOnDayClock(clock) * 60 + clock.minute === wanted
  );
}

export function statesUnprintedTime(
  text: string,
  time: string | null,
  reading: string,
): boolean {
  const known = new Set(printedClocks(reading).flatMap(possibleMinutesOfDay));
  if (time !== null) known.add(minutesOfDay(time));
  return printedClocks(text).some((clock) =>
    !possibleMinutesOfDay(clock).some((possible) => known.has(possible))
  );
}
