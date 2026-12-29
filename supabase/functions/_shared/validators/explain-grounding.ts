/**
 * F36-T12 · Grounding, dedupe and the page cap for an explanation.
 *
 * The schema guarantees the SHAPE of what the model returned. It guarantees
 * neither truth nor length, and this is where both are enforced (§33.3–§33.5):
 *
 * 1. **Labels cleaned.** A model told never to write a heading sometimes still
 *    opens a card with «الشرح:». The app owns every title, so it goes.
 * 2. **Grounding by omission (§33.4).** A phone number, an amount or a date may
 *    appear only if it literally appears in the reading, after digit folding.
 *    An ungrounded value is REMOVED, never downgraded — the new design has no
 *    uncertainty affordance, so a hedge nobody can read would be worse than
 *    silence. Anything removed turns `success` into `partial`.
 * 3. **No repetition (§33.5).** The page is read aloud top to bottom, so a
 *    sentence repeated is heard twice. `explain` loses what another card says;
 *    `caution` loses what `todo` or `date` already said.
 * 4. **The page cap (§33.3).** The sum of every string the voice reads is at
 *    most 850 characters. Over it, the LAST `explain` paragraphs go first —
 *    never `todo`, `date`, `caution` or `contact`, which are what the user acts
 *    on.
 *
 * The checks are the v2 pipeline's own: `isIdentifierVerified`, `isNumberVerified`,
 * `isDateTraceable` and `isTimePrinted`, over `text-matching`'s digit folding.
 * Nothing here re-implements them. They take a `VerificationSources`, whose
 * candidates are empty here: the image path has no on-device extractor, so the
 * reading is the only source (and §33.4 says exactly that).
 *
 * ── What counts as an "amount" or a "phone" in prose ──────────────────────
 * `explain`, `todo`, `caution` and `date.text` are free text, and a model can
 * invent a figure inside a sentence as easily as in a field. Only what is
 * unmistakable is checked: a number beside a currency word, a run of at least
 * seven digits, and a `d/m/yyyy` or `yyyy-mm-dd` date. A bare "4" is a count,
 * not an amount («وفيها 4 أدوية» is the approved prescription line), and a
 * written-out «خمسين جنيه» cannot be checked at all. This is a floor, not a
 * proof — the prompt's rules and T18's golden set are the rest.
 *
 * ── Removal is by SENTENCE ────────────────────────────────────────────────
 * A sentence carrying an ungrounded value is dropped whole: cutting the number
 * out would leave «ادفع جنيه قبل الميعاد», which reads as an instruction.
 * `todo` and `explain` are never null (§33), so if every sentence goes, a fixed
 * line stands in — honest about the gap rather than silent.
 *
 * PRIVACY (§7, §51): the report counts what was changed and never what the
 * page contained. No function here logs anything.
 */

import type { ExtractedCandidates } from "../prompts/analysis-prompt.ts";
import {
  EXPLAIN_PAGE_MAX_CHARS,
  type ModelExplainStatus,
  type ModelExplanation,
} from "../schemas/explain-output.schema.ts";
import { isDateTraceable, isWellFormedDate } from "./date-validator.ts";
import {
  isIdentifierVerified,
  isNumberVerified,
  type VerificationSources,
} from "./number-validator.ts";
import {
  detectMedicalPaper,
  hasReferral,
  makesMedicalClaim,
  referralFor,
} from "./explain-medical.ts";
import { isDayPrinted } from "./printed-date.ts";
import { isTimePrinted, statesUnprintedTime, withTimeReworded } from "./printed-clock.ts";
import { digitsOf, normaliseDigits, normaliseForMatching } from "./text-matching.ts";

/** §33.6: `partial` is the server's word, so the grounded status is wider than the model's. */
export type GroundedStatus = ModelExplainStatus | "partial";

export interface GroundedExplanation extends Omit<ModelExplanation, "status"> {
  status: GroundedStatus;
}

/**
 * What grounding changed. Counts only: the report may be logged, and a log
 * line must never carry a figure from the user's paper (§51).
 */
export interface GroundingReport {
  /** Values removed for not being on the page. These make the status `partial`. */
  readonly ungroundedPhones: number;
  readonly ungroundedAmounts: number;
  readonly ungroundedDates: number;
  readonly ungroundedTimes: number;
  /** Sentences removed because another card already said them. */
  readonly duplicateSentences: number;
  /** Cards that opened with a heading the app owns. */
  readonly labelsCleaned: number;
  /**
   * Sentences removed from a prescription or lab result for stating a dose, a
   * schedule or a verdict (T13). Not ungrounded: they may be on the page, they
   * are just not ours to say.
   */
  readonly medicalClaimsRemoved: number;
  /** 1 when the fixed pharmacist/doctor line had to be added to `todo` (T13). */
  readonly referralsAdded: number;
  readonly dateTextsRebuilt: number;
  /** `explain` paragraphs dropped to fit the page cap. */
  readonly paragraphsTrimmed: number;
  /** False when the page still exceeds the cap with nothing left to trim. T15 decides. */
  readonly fitsPage: boolean;
}

export interface GroundingResult {
  readonly explanation: GroundedExplanation;
  readonly report: GroundingReport;
}

/**
 * Stand-ins for a `todo` or `explain` that grounding emptied. Both are never
 * null (§33), and a blank card would be read aloud as silence.
 */
export const EMPTY_TODO_TEXT = "راجع الورقة نفسها عشان تعرف المطلوب منك بالظبط.";
export const EMPTY_EXPLAIN_TEXT = "دي ورقة ومقدرتش أتأكد من كل المعلومات اللي فيها.";

const NO_CANDIDATES: ExtractedCandidates = {
  dates: [],
  times: [],
  amounts: [],
  phones: [],
  references: [],
};

// ── sentences ─────────────────────────────────────────────────────────────

/** Splits on sentence-final punctuation followed by space, and on newlines. */
function splitSentences(text: string): string[] {
  return text.split(/(?<=[.!?؟…])\s+|\n+/).map((s) => s.trim()).filter((s) => s.length > 0);
}

/** Two sentences are "the same" when only spacing and punctuation differ. */
function sentenceKey(sentence: string): string {
  return normaliseForMatching(sentence)
    .replaceAll(/[.!?؟،,:;…"'«»()\-–—*#]/g, "")
    .replaceAll(/\s+/g, " ")
    .trim();
}

const join = (sentences: readonly string[]) => sentences.join(" ");

// ── labels ────────────────────────────────────────────────────────────────

/**
 * The headings the app draws itself (§33.3), plus the stray markdown a model
 * adds to a heading. Anchored to the start: a colon mid-sentence is prose.
 */
const LABEL = new RegExp(
  "^[\\s*#>\\-–—]*(?:الشرح|شرح الورقة|المطلوب|اعمل إيه|أعمل إيه|اعمل ايه|أعمل ايه|ميعاد|الميعاد|" +
    "خلي بالك|تنبيه|تحذير|ملاحظة|تكلم مين|تروح فين|العنوان|المكان)\\s*[:：]\\s*",
);

function cleanLabel(text: string, onClean: () => void): string {
  const cleaned = text.replace(LABEL, "").replaceAll("**", "").trim();
  if (cleaned !== text.trim()) onClean();
  return cleaned;
}

// ── grounding of values inside prose ──────────────────────────────────────

const DECIMAL_COMMA = /(?<=[\d٠-٩]),(?=[\d٠-٩]{2}(?![\d٠-٩]))/g;

function withDecimalPoints(text: string): string {
  return text.replaceAll(DECIMAL_COMMA, ".");
}

const CURRENCY = "(?:جنيه|جنية|ج\\.م|EGP|L\\.E\\.?|LE)";
const NUMBER = "\\d[\\d,]*(?:\\.\\d+)?";
const AMOUNT_AFTER = new RegExp(`(${NUMBER})\\s*${CURRENCY}`, "gi");
const AMOUNT_BEFORE = new RegExp(`${CURRENCY}\\s*(${NUMBER})`, "gi");
const PHONE_LIKE = /\+?\d(?:[\s-]?\d){6,}/g;
const DATE_LIKE = /\b(\d{1,4})[/-](\d{1,2})[/-](\d{1,4})\b/g;

type ProseKind = "phone" | "amount" | "date";

function isoOfDateLike([, a, b, c]: RegExpMatchArray): string {
  return a.length === 4
    ? `${a}-${b.padStart(2, "0")}-${c.padStart(2, "0")}`
    : `${c}-${b.padStart(2, "0")}-${a.padStart(2, "0")}`;
}

function isDateOnPage(isoDate: string, sources: VerificationSources): boolean {
  const [, month, day] = isoDate.split("-").map(Number);
  return isDateTraceable(isoDate, sources) && isDayPrinted(day, month, sources.ocrText);
}

/** The kinds of unverifiable value found in a sentence, none when it is clean. */
function ungroundedIn(sentence: string, sources: VerificationSources): ProseKind[] {
  const text = normaliseForMatching(sentence);
  const found = new Set<ProseKind>();

  for (const pattern of [AMOUNT_AFTER, AMOUNT_BEFORE]) {
    for (const match of text.matchAll(pattern)) {
      const value = Number(match[1].replaceAll(",", ""));
      if (!isNumberVerified(value, sources)) found.add("amount");
    }
  }

  const digits = normaliseDigits(sentence);

  // Dates are blanked first: "2026-11-20" is eight digits with separators, and
  // would otherwise be tested as a phone against a page that prints it
  // day-first, dropping a date that IS on the paper.
  for (const match of digits.replaceAll(DATE_LIKE, " ").matchAll(PHONE_LIKE)) {
    if (!isIdentifierVerified(match[0], sources)) found.add("phone");
  }

  for (const match of digits.matchAll(DATE_LIKE)) {
    // Year-first when the first part is four digits, day-first otherwise: how
    // an Egyptian paper writes it. `isDateTraceable` only asks that each part
    // be on the page, so a swapped day and month cannot cause a false drop.
    const iso = isoOfDateLike(match);
    if (!isWellFormedDate(iso) || !isDateOnPage(iso, sources)) found.add("date");
  }

  for (const { day, month } of namedDates(digits)) {
    if (day !== null && !isDayPrinted(day, month, sources.ocrText)) found.add("date");
  }

  return [...found];
}

const MONTH_NAMES = [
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

const MONTH_NAME = new RegExp(MONTH_PATTERNS.map((pattern) => pattern.source).join("|"));
const DAY_MONTH_YEAR = new RegExp(
  `(?<!\\d)(\\d{1,2})?\\s*(${MONTH_NAME.source})(?:\\s+(?:سنة\\s+)?(\\d{4})(?!\\d))?`,
  "g",
);
const YEAR = /(?<!\d)\d{4}(?!\d)/g;

function carriesDate(text: string): boolean {
  return /\d/.test(normaliseDigits(text)) || MONTH_NAME.test(text);
}

function monthNumberOf(name: string): number {
  return MONTH_PATTERNS.findIndex((pattern) => pattern.test(name)) + 1;
}

interface DateMention {
  readonly day: number | null;
  readonly month: number;
  readonly year: number | null;
}

function namedDates(digits: string): DateMention[] {
  return [...digits.matchAll(DAY_MONTH_YEAR)].map(([, day, month, year]) => ({
    day: day === undefined ? null : Number(day),
    month: monthNumberOf(month),
    year: year === undefined ? null : Number(year),
  }));
}

function dateMentions(text: string): { mentions: DateMention[]; rest: string } {
  const digits = normaliseDigits(text);
  const numeric = [...digits.matchAll(DATE_LIKE)].map((match) => {
    const [year, month, day] = isoOfDateLike(match).split("-").map(Number);
    return { day, month, year };
  });
  const prose = digits.replaceAll(DATE_LIKE, " ");
  return {
    mentions: [...numeric, ...namedDates(prose)],
    rest: prose.replaceAll(DAY_MONTH_YEAR, " "),
  };
}

function agrees(mention: DateMention, date: DateMention): boolean {
  return mention.month === date.month &&
    (mention.day === null || mention.day === date.day) &&
    (mention.year === null || mention.year === date.year);
}

function contradictsDate(text: string, isoDate: string, reading: string): boolean {
  const [year, month, day] = isoDate.split("-").map(Number);
  const cardDate = { day, month, year };
  const { mentions, rest } = dateMentions(text);
  const others = mentions.filter((mention) => !agrees(mention, cardDate));

  if (others.length > 0) {
    const printedYears = new Set((normaliseDigits(reading).match(YEAR) ?? []).map(Number));
    const isPrinted = ({ day, month, year }: DateMention) =>
      day !== null && isDayPrinted(day, month, reading) &&
      (year === null || printedYears.has(year));
    const saysCardDate = others.length < mentions.length ||
      new RegExp(`(?<!\\d)0?${day}(?!\\d)`).test(rest);
    if (!saysCardDate || !others.every(isPrinted)) return true;
  }

  return [...rest.matchAll(YEAR)].some(([yearText]) => Number(yearText) !== year);
}

function arabicIndicDigits(value: string): string {
  return value.replaceAll(/\d/g, (digit) => String.fromCharCode(0x0660 + Number(digit)));
}

function partOfDay(hour: number): string {
  if (hour >= 5 && hour < 12) return "الصبح";
  if (hour >= 12 && hour < 15) return "الضهر";
  if (hour >= 15 && hour < 18) return "العصر";
  return "بالليل";
}

function spokenTime(time: string): string {
  const [hour, minute] = time.split(":").map(Number);
  const displayHour = hour % 12 === 0 ? 12 : hour % 12;
  const clock = minute === 0
    ? `${displayHour}`
    : `${displayHour}:${String(minute).padStart(2, "0")}`;
  return `الساعة ${arabicIndicDigits(clock)} ${partOfDay(hour)}`;
}

function withHourOfTheDateCard(text: string, time: string): string {
  return withTimeReworded(text, time, (written) => {
    const words = spokenTime(time);
    return /\d/.test(written) ? normaliseDigits(words) : words;
  });
}

function rebuiltDateText(label: string, isoDate: string, time: string | null): string {
  const [year, month, day] = isoDate.split("-").map(Number);
  const spokenDate = `${arabicIndicDigits(String(day))} ${MONTH_NAMES[month - 1]} ${
    arabicIndicDigits(String(year))
  }`;
  const when = time === null ? spokenDate : `${spokenDate} ${spokenTime(time)}`;
  const bareLabel = label.replace(/[\s:：.،,؛;…\-–—]+$/, "");
  return bareLabel.length === 0 ? when : `${bareLabel}: ${when}`;
}

// ── the page ──────────────────────────────────────────────────────────────

/** Every string the voice reads, summed (§33.3). */
export function pageLength(explanation: Omit<ModelExplanation, "status">): number {
  const strings = [
    explanation.paper.title,
    ...explanation.explain,
    explanation.todo.text,
    explanation.date?.text ?? "",
    explanation.caution?.text ?? "",
    explanation.contact?.name ?? "",
    explanation.place?.text ?? "",
  ];
  return strings.reduce((sum, s) => sum + s.length, 0);
}

/**
 * Grounds, dedupes and caps one explanation against the reading.
 *
 * `unsupported` is returned untouched: the slot is released and nothing is
 * shown, so there is nothing to ground.
 */
export function groundExplanation(model: ModelExplanation, reading: string): GroundingResult {
  const sources: VerificationSources = { ocrText: reading, candidates: NO_CANDIDATES };

  let ungroundedPhones = 0;
  let ungroundedAmounts = 0;
  let ungroundedDates = 0;
  let ungroundedTimes = 0;
  let duplicateSentences = 0;
  let labelsCleaned = 0;
  let medicalClaimsRemoved = 0;
  let referralsAdded = 0;
  let dateTextsRebuilt = 0;
  const medical = detectMedicalPaper(reading);
  const onLabel = () => labelsCleaned++;

  if (model.status === "unsupported") {
    return {
      explanation: model,
      report: {
        ungroundedPhones,
        ungroundedAmounts,
        ungroundedDates,
        ungroundedTimes,
        duplicateSentences,
        labelsCleaned,
        medicalClaimsRemoved: 0,
        referralsAdded: 0,
        dateTextsRebuilt: 0,
        paragraphsTrimmed: 0,
        fitsPage: true,
      },
    };
  }

  /** Drops sentences carrying an ungrounded value, counting each kind once per sentence. */
  const ground = (text: string): string => {
    const kept: string[] = [];
    for (const sentence of splitSentences(text)) {
      if (medical !== null && makesMedicalClaim(sentence)) {
        medicalClaimsRemoved++;
        continue;
      }
      const kinds = ungroundedIn(sentence, sources);
      if (kinds.length === 0) {
        kept.push(sentence);
        continue;
      }
      if (kinds.includes("phone")) ungroundedPhones++;
      if (kinds.includes("amount")) ungroundedAmounts++;
      if (kinds.includes("date")) ungroundedDates++;
    }
    return join(kept);
  };

  const clean = (text: string) => withDecimalPoints(ground(cleanLabel(text, onLabel)));

  // ── the cards ───────────────────────────────────────────────────────────
  let explain = model.explain.map(clean).filter((p) => p.length > 0);
  const todoText = clean(model.todo.text);
  let todo = { required: model.todo.required, text: todoText || EMPTY_TODO_TEXT };
  if (medical !== null && !hasReferral(medical, todoText)) {
    // The referral is the whole instruction for these papers, so when it is
    // missing it REPLACES the empty-todo stand-in rather than following it.
    todo = { required: true, text: join([todoText, referralFor(medical)].filter(Boolean)) };
    referralsAdded++;
  }

  let date = model.date;
  if (date !== null) {
    const wellFormed = isWellFormedDate(date.date);
    if (!wellFormed || !isDateOnPage(date.date, sources)) {
      // The whole card goes: a date nobody can find on the page is the most
      // damaging thing this endpoint could say, and `date` is nullable for it.
      ungroundedDates++;
      date = null;
    } else {
      // A time the page does not print is dropped alone; the date itself stands.
      let time = date.time;
      if (time !== null && !isTimePrinted(time, reading)) {
        ungroundedTimes++;
        time = null;
      }
      let text = clean(date.text);
      if (!carriesDate(text)) {
        text = rebuiltDateText(text, date.date, time);
        dateTextsRebuilt++;
      } else if (
        contradictsDate(text, date.date, reading) || statesUnprintedTime(text, time, reading)
      ) {
        text = rebuiltDateText("", date.date, time);
        dateTextsRebuilt++;
      }
      date = { date: date.date, time, text };
    }
  }

  let caution = model.caution === null ? null : { text: clean(model.caution.text) };
  if (caution !== null && caution.text.length === 0) caution = null;

  const cardTime = date?.time ?? null;
  if (cardTime !== null) {
    const reworded = (text: string) => withHourOfTheDateCard(text, cardTime);
    explain = explain.map(reworded);
    todo = { ...todo, text: reworded(todo.text) };
    if (date !== null) date = { ...date, text: reworded(date.text) };
    if (caution !== null) caution = { text: reworded(caution.text) };
  }

  let contact = model.contact;
  if (contact !== null) {
    const phone = digitsOf(contact.phone);
    // `isIdentifierVerified` is a digit-sequence test, so «٠١٠…» on the page
    // matches "010…" from the model.
    if (phone.length === 0 || !isIdentifierVerified(phone, sources)) {
      ungroundedPhones++;
      contact = null;
    } else {
      contact = { name: contact.name, phone };
    }
  }

  // `place` is an address "as printed": OCR spacing makes a literal match
  // unreliable, so it is passed through, as the contract's validators do for
  // names and labels.
  const place = model.place;

  // ── no repetition ───────────────────────────────────────────────────────
  // What the action cards say is kept where it is; the repeat is removed from
  // the card that is only describing it.
  const claimed = new Set<string>();
  const claim = (text: string | undefined) => {
    for (const s of splitSentences(text ?? "")) claimed.add(sentenceKey(s));
  };
  claim(todo.text);
  claim(date?.text);

  const withoutRepeats = (text: string, seen: Set<string>): string => {
    const kept: string[] = [];
    for (const sentence of splitSentences(text)) {
      const key = sentenceKey(sentence);
      if (key.length > 0 && seen.has(key)) {
        duplicateSentences++;
        continue;
      }
      seen.add(key);
      kept.push(sentence);
    }
    return join(kept);
  };

  if (caution !== null) {
    const text = withoutRepeats(caution.text, claimed);
    caution = text.length === 0 ? null : { text };
  }
  claim(caution?.text);
  claim(contact?.name);
  claim(place?.text);

  // Duplicates are matched across `explain` as well as against the cards, so
  // the set is shared and filled as the paragraphs are walked.
  explain = explain.map((p) => withoutRepeats(p, claimed)).filter((p) => p.length > 0);
  if (explain.length === 0) explain = [EMPTY_EXPLAIN_TEXT];

  // ── the page cap ────────────────────────────────────────────────────────
  const build = (): Omit<ModelExplanation, "status"> => ({
    paper: model.paper,
    explain,
    todo,
    date,
    caution,
    contact,
    place,
  });

  let paragraphsTrimmed = 0;
  while (pageLength(build()) > EXPLAIN_PAGE_MAX_CHARS && explain.length > 1) {
    explain = explain.slice(0, -1);
    paragraphsTrimmed++;
  }

  const ungrounded = ungroundedPhones + ungroundedAmounts + ungroundedDates + ungroundedTimes;
  const built = build();

  return {
    explanation: { ...built, status: ungrounded > 0 ? "partial" : model.status },
    report: {
      ungroundedPhones,
      ungroundedAmounts,
      ungroundedDates,
      ungroundedTimes,
      duplicateSentences,
      labelsCleaned,
      medicalClaimsRemoved,
      referralsAdded,
      dateTextsRebuilt,
      paragraphsTrimmed,
      fitsPage: pageLength(built) <= EXPLAIN_PAGE_MAX_CHARS,
    },
  };
}
