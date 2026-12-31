import { CAIRO_TIME_ZONE } from "../time/cairo-day.ts";
import { CAIRO_CLOCK } from "./owner-alerts.ts";
import {
  type AppRelease,
  type PaperFailure,
  type ServiceActivity,
  STOPPED_HALFWAY,
} from "./service-activity.ts";

const CAUSE_WORDS: Readonly<Record<string, string>> = {
  ANALYSIS_FAILED: "الموديل ما طلعش شرح ينفع",
  INTERNAL_ERROR: "عطل في السيرفر بتاعنا",
  TIMEOUT: "الشرح اتأخر عن وقته",
  AI_RATE_LIMITED: "زحمة على الموديلات",
  AI_PROVIDER_RATE_LIMIT: "زحمة على الموديلات",
  OCR_UNAVAILABLE: "قراية الصورة وقعت",
  ONLINE_OCR_UNAVAILABLE: "قراية الصورة وقعت",
  GLOBAL_CAPACITY_REACHED: "شغل اليوم خلص",
  ANALYSIS_SERVICE: "السيرفر رد بخطأ",
  INVALID_ANALYSIS_RESPONSE: "التطبيق ما فهمش رد السيرفر",
  INVALID_REQUEST: "السيرفر رفض الطلب",
  [STOPPED_HALFWAY]: "الشغل وقف في النص",
};

const CAIRO_DATE = new Intl.DateTimeFormat("ar-EG-u-nu-latn", {
  timeZone: CAIRO_TIME_ZONE,
  weekday: "long",
  day: "numeric",
  month: "long",
});

function papers(count: number): string {
  return `${count} ${count >= 3 && count <= 10 ? "ورقات" : "ورقة"}`;
}

function people(failures: readonly PaperFailure[]): string {
  const count = new Set(failures.map(({ userId }) => userId)).size;
  return count === 1 ? "كلهم من شخص واحد" : `من ${count} أشخاص`;
}

function releaseWords(release: AppRelease): string {
  if (release === "old") return "النسخة القديمة";
  return release === "unknown" ? "نسخة مش معروفة" : `نسخة ${release}`;
}

function countsOf(labels: readonly string[]): string[] {
  const counts = new Map<string, number>();
  for (const label of labels) counts.set(label, (counts.get(label) ?? 0) + 1);
  return [...counts].toSorted(([, a], [, b]) => b - a).map(([label, count]) =>
    `- ${label}: ${count}`
  );
}

function breakdownOf(failures: readonly PaperFailure[]): string[] {
  return [
    "السبب:",
    ...countsOf(failures.map(({ cause }) => CAUSE_WORDS[cause] ?? cause)),
    "النسخة:",
    ...countsOf(failures.map(({ release }) => releaseWords(release))),
  ];
}

export function papersFailingText(failures: readonly PaperFailure[]): string {
  const last = failures[failures.length - 1];
  return [
    `ورقتي: ${papers(failures.length)} وقعوا في آخر ساعة، ${people(failures)}.`,
    `آخر واحدة الساعة ${CAIRO_CLOCK.format(last.at)}.`,
    ...breakdownOf(failures),
  ].join("\n");
}

export function dailyReportText(activity: ServiceActivity, now: Date): string {
  const { explained, failures, unreadable, phonesWithoutAnAnswer, crashes } = activity;
  const extras = [
    [unreadable, "ورق ما ينفعش يتشرح"],
    [phonesWithoutAnAnswer, "موبايلات ما وصلهاش رد (غالبا النت)"],
    [crashes, "التطبيق نفسه وقع"],
  ] as const;
  return [
    `ورقتي: تقرير آخر 24 ساعة، ${CAIRO_DATE.format(now)}.`,
    `اتشرح: ${explained}`,
    `وقع: ${failures.length}`,
    ...(failures.length === 0 ? [] : breakdownOf(failures)),
    ...extras.filter(([count]) => count > 0).map(([count, label]) => `${label}: ${count}`),
  ].join("\n");
}

export function serviceClosedText(closed: "everything" | "new version"): string {
  return closed === "everything"
    ? "ورقتي: الشرح مقفول في كل النسخ (analysis_enabled). محدش يقدر يشرح ورقة لحد ما يتفتح."
    : "ورقتي: الشرح مقفول في النسخة الجديدة (explain_enabled). النسخة القديمة شغالة.";
}
