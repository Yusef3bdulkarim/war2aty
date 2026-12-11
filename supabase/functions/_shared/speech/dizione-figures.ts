import {
  cardinal,
  digits,
  duration,
  numberWords,
  ordinal,
  pairs,
  pluralOf,
  year,
} from "./dizione-number-words.ts";
import { CHAT, EXACT_UNITS, UNITS } from "./dizione-tables.ts";
import { isPythonUpper, pythonLstrip } from "./python-text.ts";

export const SPELL = String.fromCodePoint(0xe000);
export const END = String.fromCodePoint(0xe001);

const MONTHS = [
  "January",
  "February",
  "March",
  "April",
  "May",
  "June",
  "July",
  "August",
  "September",
  "October",
  "November",
  "December",
];
export const MONTH_NUMBER: ReadonlyMap<string, number> = new Map(
  MONTHS.map((name, index) => [name.toLowerCase().slice(0, 3), index + 1]),
);
const MONTH_PATTERN = MONTHS.join("|") + "|Jan|Feb|Mar|Apr|Jun|Jul|Aug|Sept|Sep|Oct|Nov|Dec";
const CURRENCY: ReadonlyMap<string, readonly [string, string, string, string]> = new Map([
  ["$", ["dollar", "dollars", "cent", "cents"]],
  ["£", ["pound", "pounds", "penny", "pence"]],
  ["€", ["euro", "euros", "cent", "cents"]],
  ["¥", ["yen", "yen", "", ""]],
  ["₹", ["rupee", "rupees", "paisa", "paise"]],
  ["USD", ["dollar", "dollars", "cent", "cents"]],
  ["EUR", ["euro", "euros", "cent", "cents"]],
  ["GBP", ["pound", "pounds", "penny", "pence"]],
  ["JPY", ["yen", "yen", "", ""]],
  ["INR", ["rupee", "rupees", "paisa", "paise"]],
  ["CHF", ["Swiss franc", "Swiss francs", "centime", "centimes"]],
  ["CAD", ["Canadian dollar", "Canadian dollars", "cent", "cents"]],
  ["AUD", ["Australian dollar", "Australian dollars", "cent", "cents"]],
  ["CNY", ["yuan", "yuan", "", ""]],
]);
const CURRENCY_CODES = "USD|EUR|GBP|JPY|INR|CHF|CAD|AUD|CNY";
const SCALE_LETTER: ReadonlyMap<string, string> = new Map([
  ["k", "thousand"],
  ["m", "million"],
  ["b", "billion"],
  ["bn", "billion"],
  ["t", "trillion"],
]);
const NOT_A_NOUN = words(
  "will would is was are were has had have can could should may might must shall did does do " +
    "to for in on at of from and or but nor that which who whom whose i you he she we they it me him " +
    "them us back each a an the per now today yesterday tomorrow already more less extra plus off " +
    "only as by with so then if when every monthly weekly yearly annually daily later instead too again " +
    "upfront up down out over under into onto than before after since until while because just still " +
    "also even here there this these those what where how why worth apiece total altogether " +
    "is being been not no cash",
);
export const SENTENCE_STARTERS = words(
  "the he she it i we they this that there but and in on at a an if when what why how who my our " +
    "you then so now after before however",
);
export const CAPITAL_WORDS = words(
  "IN ON AT TO OF BY OR IS AS IF NO SO WE HE MY ME DO GO UP AN AM PM BE IT US THE AND FOR BUT NOT ALL",
);
const PHONE_WORDS = words(
  "call dial ring phone telephone tel mobile cell fax hotline text sms whatsapp",
);
const PHONE_LINKS = words("to on at or us me him her them back");
const PIN_WORDS = words("code pin extension ext passcode password zip postcode cvv cvc otp");
const STRONG_WORDS = words("number id reference ref serial account tracking booking confirmation");
const WEAK_WORDS = words(
  "order ticket invoice case claim policy receipt transaction parcel shipment container payment " +
    "reservation membership customer batch lot item job issue bug request",
);
const LINK_WORDS = words("is was are were ends ending in with starts starting begins beginning");
const NOT_COUNTED = words(
  "is was has does goes ships arrives departs leaves shows needs blocks remains includes contains " +
    "says reads starts ends closes opens runs takes comes this his its us as yes plus minus less",
);
const RATIO_WORDS = words("ratio ratios scale odds aspect mix split proportion");
const DURATION_WORDS = words(
  "lasted took duration runtime recording video clip track lap pace length long",
);
const IDENTIFIER_GROUPS = [
  ["phone", PHONE_WORDS],
  ["pin", PIN_WORDS],
  ["strong", STRONG_WORDS],
  ["weak", WEAK_WORDS],
] as const;
const ZONES = "ET|CT|MT|PT|EST|EDT|CST|CDT|MST|MDT|PST|PDT|GMT|UTC|BST|CET|CEST|IST|AEST|AEDT|JST";
const LENGTHS = "mm|cm|km|m|ft|in|inch|inches|feet|foot|metres?|meters?|yards?|yd|px|pixels?";
const HALF_DAY = "(?:\\s?([AaPp])\\.[Mm]\\.?|\\s?([AaPp])[Mm]\\b)";
const AMOUNT = "(?<whole>\\d{1,3}(?:,\\d{3})+|\\d+)(?:\\.(?<fraction>\\d+))?";
const SIGN_AFTER = `[$£€¥₹](?![\\w$£€¥₹])|(?:${CURRENCY_CODES})(?![A-Za-z])`;
const CLOCK = "\\d{1,2}:[0-5]\\d(?:\\s?[AaPp]\\.?[Mm]\\.?)?|\\b\\d{1,2}\\s?[AaPp]\\.?[Mm]\\.?";
const GROUP_PART = "[A-Z0-9]*\\d[A-Z0-9]*";
const GROUP_CORE = `${GROUP_PART}(?: ${GROUP_PART})+`;

const FEET_AND_INCHES = /(?<![\w.])([1-9])\s?ft\.?\s?(\d|1[01])\s?in\b\.?/g;
const COMMA_AFTER_SIGN = new RegExp(
  `((?:[$£€¥₹]|(?<![A-Za-z])(?:${CURRENCY_CODES}))\\s?-?\\d+),(\\d{1,2})(?!\\d|[.,]\\d)`,
  "g",
);
const COMMA_BEFORE_SIGN = new RegExp(
  `(?<![\\w.,])(\\d+),(\\d{1,2})(?=\\s?(?:%|${SIGN_AFTER}))`,
  "g",
);
const MONEY = new RegExp(
  `(?:(?<![\\w.])(?<minus>-)\\s?)?(?<symbol>[$£€¥₹]|(?<![A-Za-z])(?:${CURRENCY_CODES})(?![A-Za-z]))\\s?` +
    `(?<inner>-)?${AMOUNT}(?:\\s?(?<scale>thousand|million|billion|trillion|bn|[kKmMbB])(?![A-Za-z]))?`,
  "g",
);
const MONEY_AFTER = new RegExp(
  "(?:(?<![\\w.])(?<minus>-)\\s?)?(?<![\\w.,^])" +
    "(?<whole>\\d{1,3}(?:,\\d{3})+|[1-9]\\d{0,2}(?: \\d{3})+|\\d+)(?:\\.(?<fraction>\\d+))?" +
    `\\s?(?<symbol>${SIGN_AFTER})`,
  "g",
);
const ZONED_CLOCK = new RegExp(`(${CLOCK})\\s(${ZONES})\\b`, "g");
const RATIO = /(?<![\d:.,])(\d{1,3}):(\d{1,3}(?:,\d{3})+|\d+)(?![\d:]|[.,]\d)/g;
const TIME = new RegExp(
  `(?<![\\d:])(\\d{1,2}):([0-5]\\d)(?::([0-5]\\d))?${HALF_DAY}?(?![\\d:])`,
  "g",
);
const HOUR = new RegExp(`(?<![\\d.:,])(\\d{1,2})${HALF_DAY}(?![A-Za-z])`, "g");
const MONTH_DAY = new RegExp(
  `\\b(${MONTH_PATTERN})\\.?\\s+(\\d{1,2})(st|nd|rd|th)?(?:,?\\s+(\\d{4}))?(?![\\d:])`,
  "g",
);
const DAY_MONTH = new RegExp(
  `(?<![\\d.,/:-])(\\d{1,2})(?:st|nd|rd|th)?\\s+(${MONTH_PATTERN})\\b(\\.(?=\\s+[a-z\\d]))?(?:,?\\s+(\\d{4}))?`,
  "g",
);
const PHONE = /(?<![\d-])(?:\+?(1)[-.\s])?\(?(\d{3})\)?[-.\s](\d{3})[-.\s](\d{4})(?![\d-])/g;
const GROUPED = new RegExp(
  `(?<![\\w.,:/#+-])(?<plus>\\+)?` +
    `(?:(?<lead>[A-Z]{2}) (?<core>${GROUP_CORE})(?: (?<trail>[A-Z]{2})(?![\\w]))?|(?<bare>${GROUP_CORE}))` +
    `(?![\\w]|[.,:/-]\\d|\\s?[%°])`,
  "g",
);
const BY_LENGTH = new RegExp(
  `(?:(?<=\\d)\\s?[xX×]|×)\\s?(?=\\d[\\d.,]*\\s?(?:${LENGTHS})\\b)`,
  "g",
);
const SPACED_TIMES = /(?<=\d)\s[xX×]\s(?=\d)/g;
const BY_PAIRS = /(?<![\w.,])(\d{1,4})[xX×](\d{1,4})(?![\w.,]|\.\d)/g;
const CHAT_FORM = /(?<![\w/'])[A-Za-z0-9/]*[0-9/][A-Za-z0-9/]*(?![\w/'])/g;
const DECADES = /(?<![\w.])'?(\d{2}|\d{4})'?s\b/g;
const ORDINAL_FIGURE = /(?<![\w.])(\d+)(?:st|nd|rd|th)\b/g;
const SCAN_LINES = /(?<![\w.])(144|240|360|480|540|576|720|900|1080|1440|2160|4320)([pi])\b/g;
const AREA_PLAIN = /(?<![\w.])(\d[\d,]*(?:\.\d+)?)\s?(km|cm|mm|m|ft)([23])(?![\w])/g;
const TIMES_FIGURE = /(?<![\w.])(\d+)x\b/g;

export const UNIT_NAMES = [...new Set([...UNITS.keys(), ...EXACT_UNITS.keys()])]
  .sort((a, b) => b.length - a.length || (a < b ? -1 : a > b ? 1 : 0))
  .map(escapeRegExp)
  .join("|");
const UNIT = new RegExp(
  `(?<![\\w.])(\\d[\\d,]*(?:\\.\\d+)?)(?:[-–](\\d[\\d,]*(?:\\.\\d+)?))?\\s?(${UNIT_NAMES})(?![A-Za-z])`,
  "gi",
);
const UNIT_AFTER = new RegExp(`^\\s?(?:${UNIT_NAMES})(?![A-Za-z])`, "i");

export function words(text: string): ReadonlySet<string> {
  return new Set(text.split(" "));
}

function escapeRegExp(text: string): string {
  return text.replace(/[\\^$.*+?()[\]{}|/-]/g, "\\$&");
}

export function sub(
  text: string,
  pattern: RegExp,
  replace: (match: RegExpExecArray) => string,
): string {
  let out = "";
  let last = 0;
  for (const match of text.matchAll(pattern)) {
    out += text.slice(last, match.index) + replace(match);
    last = match.index + match[0].length;
  }
  return out + text.slice(last);
}

function matchEnd(match: RegExpExecArray): number {
  return match.index + match[0].length;
}

export function spelled(letters: string): string {
  return `${SPELL}${letters}${END}`;
}

export function wordsBefore(text: string, position: number, count = 4): string[] {
  const clause = text.slice(Math.max(0, position - 80), position).split(/[.!?;…]\s|[()"]/).at(-1)!;
  return (clause.match(/[A-Za-z]+/g) ?? []).map((word) => word.toLowerCase()).slice(-count);
}

export type Identifier = "phone" | "pin" | "strong" | "weak" | "enter" | null;

export function identifier(text: string, position: number): Identifier {
  const before = wordsBefore(text, position);
  if (!before.length) return null;
  const last = before[before.length - 1];
  if (
    PHONE_WORDS.has(last) ||
    (PHONE_LINKS.has(last) && before.slice(-3, -1).some((word) => PHONE_WORDS.has(word)))
  ) {
    return "phone";
  }
  let index = before.length - 1;
  while (index > 0 && LINK_WORDS.has(before[index])) index--;
  for (const [kind, group] of IDENTIFIER_GROUPS) {
    if (group.has(before[index])) return kind;
  }
  return last === "enter" ? "enter" : null;
}

export function shortNumber(text: string): boolean {
  if (text.startsWith("0")) return false;
  return text.length <= 2 || /^.0+$/.test(text);
}

export function decimalComma(text: string): string {
  return /^\d+,\d{1,2}$/.test(text) ? text.replaceAll(",", ".") : text;
}

export function alnum(group: string, zero = "zero"): string {
  return (group.match(/[A-Za-z]+|\d+/g) ?? [])
    .map((run) => /^\d+$/.test(run) ? digits(run, zero) : spelled(run))
    .join(" ");
}

export function digitGroups(groups: string[], zero = "zero"): string {
  if (groups.every((group) => shortNumber(group) && group.length <= 2)) {
    return groups.map((group) => cardinal(Number(group))).join(" , ");
  }
  return groups.map((group) => digits(group, zero)).join(" , ");
}

function date(
  month: number,
  day: number,
  yearText?: string,
  the = false,
  plain = false,
): string | null {
  if (!(1 <= month && month <= 12) || !(1 <= day && day <= 31)) return null;
  let spoken = plain
    ? `${MONTHS[month - 1]} ${cardinal(day)}`
    : the
    ? `the ${ordinal(day)} of ${MONTHS[month - 1]}`
    : `${MONTHS[month - 1]} ${ordinal(day)}`;
  if (yearText) {
    const value = Number(yearText);
    spoken += " " +
      (yearText.length === 4 ? year(value) : (value < 10 ? "oh " : "") + cardinal(value));
  }
  return ` ${spoken} `;
}

function halfDay(match: RegExpExecArray, dotted?: string, plain?: string): string {
  const letter = dotted || plain;
  if (!letter) return "";
  const following = pythonLstrip(match.input.slice(matchEnd(match)));
  const first = /^[A-Za-z']+/.exec(following);
  const closes = Boolean(dotted) && match[0].endsWith(".") &&
    (!following ||
      (isPythonUpper(following[0]) && first !== null &&
        SENTENCE_STARTERS.has(first[0].toLowerCase())));
  return `${SPELL}${letter.toUpperCase()}M${END}${closes ? " ." : ""} `;
}

function beforeNoun(match: RegExpExecArray): boolean {
  const before = /(?:^|[\s(])(a|an|the|this|that|your|my|our|their|his|her|its)\s+$/i.exec(
    match.input.slice(0, match.index),
  );
  const after = /^\s+([a-z]+)\b(?!['’])/.exec(match.input.slice(matchEnd(match)));
  if (!before || !after || NOT_A_NOUN.has(after[1])) return false;
  const word = after[1];
  if (["a", "an"].includes(before[1].toLowerCase())) {
    return !word.endsWith("ed") && !word.endsWith("ly");
  }
  return !["ed", "ing", "ly"].some((ending) => word.endsWith(ending)) &&
    (!word.endsWith("s") || word.endsWith("ss"));
}

function amount(
  symbol: string,
  whole: string,
  fraction: string | undefined,
  scale: string | undefined,
  describesNoun: boolean,
): string {
  const names = CURRENCY.get(symbol)!;
  const [one, , cent] = names;
  const many = describesNoun ? one : names[1];
  const cents = describesNoun ? cent : names[3];
  if (scale) {
    const lower = scale.toLowerCase();
    return `${numberWords(whole + (fraction ? "." + fraction : ""))} ${
      SCALE_LETTER.get(lower) ?? lower
    } ${many}`;
  }
  if (fraction && (fraction.length > 2 || !cent)) {
    return `${numberWords(whole + "." + fraction)} ${many}`;
  }
  const units = BigInt(whole);
  const change = Number((fraction || "0").padEnd(2, "0"));
  const parts: string[] = [];
  if (units || !change) parts.push(`${cardinal(units)} ${units === 1n ? one : many}`);
  if (change && cent) parts.push(`${cardinal(change)} ${change === 1 ? cent : cents}`);
  return parts.join(" and ");
}

function money(match: RegExpExecArray): string {
  const found = match.groups!;
  const whole = found.whole.replaceAll(",", "").replaceAll(" ", "");
  const spoken = amount(found.symbol, whole, found.fraction, found.scale, beforeNoun(match));
  return (found.minus || found.inner ? " minus " : " ") + spoken + " ";
}

function time(match: RegExpExecArray): string {
  const hour = Number(match[1]);
  const minute = Number(match[2]);
  const second = match[3];
  const half = match[4] || match[5];
  const before = wordsBefore(match.input, match.index, 3);
  if (second !== undefined && !half && !(before.length && before.at(-1) === "at")) {
    return ` ${duration(hour, minute, Number(second))} `;
  }
  if (hour > 24 && second === undefined && !half) {
    const after = /^\s*([A-Za-z]+)/.exec(match.input.slice(matchEnd(match)));
    if (
      before.some((word) => DURATION_WORDS.has(word)) ||
      (after && DURATION_WORDS.has(after[1].toLowerCase()))
    ) {
      return ` ${duration(0, hour, minute)} `;
    }
    return ` ${cardinal(hour)} ${minute < 10 ? "oh " : ""}${cardinal(minute)} `;
  }
  if (hour > 24) return match[0];
  let spoken = cardinal(hour);
  if (minute === 0) {
    if (!half) spoken = hour === 0 ? "midnight" : spoken + (hour > 12 ? " hundred" : " o'clock");
  } else {
    spoken += (minute < 10 ? " oh " : " ") + cardinal(minute);
  }
  if (second) {
    const seconds = Number(second);
    spoken += " and " + cardinal(seconds) + (seconds === 1 ? " second" : " seconds");
  }
  return ` ${spoken} ` + halfDay(match, match[4], match[5]);
}

function ratio(match: RegExpExecArray): string {
  const [, first, second] = match;
  if (first.length <= 2 && second.length === 2 && "012345".includes(second[0])) {
    const after = /^\s*([A-Za-z]+)/.exec(match.input.slice(matchEnd(match)));
    if (
      !(wordsBefore(match.input, match.index, 3).some((word) => RATIO_WORDS.has(word)) ||
        (after && RATIO_WORDS.has(after[1].toLowerCase())))
    ) {
      return match[0];
    }
  }
  return ` ${numberWords(first)} to ${numberWords(second)} `;
}

function dayMonth(match: RegExpExecArray): string {
  const month = match[2];
  const spoken = date(
    MONTH_NUMBER.get(month.toLowerCase().slice(0, 3))!,
    Number(match[1]),
    match[4],
    true,
  );
  if (spoken === null) return match[0];
  return spoken + (match[3] && MONTHS.includes(month) ? ". " : "");
}

function phone(match: RegExpExecArray): string {
  const groups = match.slice(1).filter((group): group is string => Boolean(group));
  return " " +
    groups.map((group) => group === "800" ? "eight hundred" : digits(group, "oh")).join(", ") + " ";
}

function chatForm(match: RegExpExecArray): string {
  const said = CHAT.get(match[0].toLowerCase());
  if (said === undefined) return match[0];
  if (said === "-") return " ";
  return " " +
    said.split(/\s+/).filter(Boolean)
      .map((part) => part.startsWith("*") ? `${SPELL}${part.slice(1)}${END}` : part)
      .join(" ") +
    " ";
}

function unitNames(unit: string): readonly [string, string] | undefined {
  return EXACT_UNITS.get(unit) ?? UNITS.get(unit.toLowerCase());
}

function measure(match: RegExpExecArray): string {
  const unit = match[3];
  const names = unitNames(unit);
  const next = match.input.slice(matchEnd(match), matchEnd(match) + 1);
  if (names === undefined || (unit.length === 1 && ["-", "'", "/"].includes(next))) return match[0];
  const [one, many] = names;
  const value = decimalComma(match[1]);
  const upper = match[2] && decimalComma(match[2]);
  if (upper) return ` ${numberWords(value)} to ${numberWords(upper)} ${many} `;
  return ` ${numberWords(value)} ${value === "1" || value === "1.0" ? one : many} `;
}

function square(match: RegExpExecArray): string {
  const unit = match[2];
  const [one, many] = unit === "in"
    ? ["inch", "inches"]
    : EXACT_UNITS.get(unit) ?? UNITS.get(unit)!;
  const kind = "²2".includes(match[3]) ? "square" : "cubic";
  const value = decimalComma(match[1]);
  return ` ${numberWords(value)} ${kind} ${value === "1" || value === "1.0" ? one : many} `;
}

export class DizioneFigures {
  constructor(private readonly isWord: (word: string) => boolean) {}

  counted(text: string, end: number): boolean {
    const after = /^\s*([A-Za-z]+)/.exec(text.slice(end));
    if (!after) return false;
    const word = after[1].toLowerCase();
    if (["people", "men", "women", "children", "feet", "miles"].includes(word)) return true;
    return word.length > 3 && word.endsWith("s") && !word.endsWith("ss") &&
      !NOT_COUNTED.has(word) &&
      this.isWord(word.slice(0, -1));
  }

  figures(text: string): string {
    text = sub(
      text,
      FEET_AND_INCHES,
      (m) => ` ${cardinal(Number(m[1]))} feet ${cardinal(Number(m[2]))} inches `,
    );
    text = text.replace(COMMA_AFTER_SIGN, "$1.$2");
    text = text.replace(COMMA_BEFORE_SIGN, "$1.$2");
    text = sub(text, MONEY, money);
    text = sub(text, MONEY_AFTER, money);

    text = sub(text, ZONED_CLOCK, (m) => `${m[1]} ${spelled(m[2])}`);
    text = sub(text, RATIO, ratio);
    text = sub(text, TIME, time);
    text = sub(text, HOUR, (m) => ` ${cardinal(Number(m[1]))} ` + halfDay(m, m[2], m[3]));

    text = sub(
      text,
      MONTH_DAY,
      (m) =>
        date(
          MONTH_NUMBER.get(m[1].toLowerCase().slice(0, 3))!,
          Number(m[2]),
          m[4],
          false,
          !(m[3] || m[4]),
        ) ??
          m[0],
    );
    text = sub(text, DAY_MONTH, dayMonth);

    text = sub(text, PHONE, phone);
    text = sub(text, GROUPED, (m) => this.grouped(m));

    text = text.replace(BY_LENGTH, " by ");
    text = text.replace(SPACED_TIMES, " times ");
    text = sub(text, BY_PAIRS, (m) => ` ${pairs(Number(m[1]))} by ${pairs(Number(m[2]))} `);
    text = sub(text, CHAT_FORM, chatForm);
    text = sub(text, DECADES, (m) => {
      const value = Number(m[1]);
      return " " + pluralOf(m[1].length === 4 ? year(value) : cardinal(value)) + " ";
    });
    text = sub(text, ORDINAL_FIGURE, (m) => ` ${ordinal(BigInt(m[1]))} `);
    text = sub(text, SCAN_LINES, (m) => ` ${pairs(Number(m[1]))} ${spelled(m[2])} `);
    text = sub(text, AREA_PLAIN, square);
    text = sub(text, UNIT, measure);
    text = sub(text, TIMES_FIGURE, (m) => ` ${numberWords(m[1])} times `);
    return text;
  }

  private grouped(match: RegExpExecArray): string {
    const text = match.input;
    const found = match.groups!;
    const plus = found.plus;
    let lead: string | undefined = found.lead;
    let trail: string | undefined = found.trail;
    const core = (found.core ?? found.bare).split(" ");
    let head = "";
    let tail = "";
    if (lead !== undefined && CAPITAL_WORDS.has(lead)) {
      head = lead + " ";
      tail = trail ? " " + trail : "";
      lead = undefined;
      trail = undefined;
    }
    const kind = identifier(text, match.index);
    const pure = core.every((part) => /^\d+$/.test(part));
    if (pure && !plus && !lead) {
      const following = text.slice(matchEnd(match));
      const isAmount = this.counted(text, matchEnd(match)) || UNIT_AFTER.test(following);
      if (
        kind === null && core[0][0] !== "0" && core[0].length <= 3 &&
        core.slice(1).every((part) => part.length === 3) &&
        (core.at(-1) === "000" || (isAmount && core.length > 2))
      ) {
        return head + core.join(",") + tail;
      }
      if (
        !(kind || (core[0].length > 1 && core[0][0] === "0") ||
          (core.length > 2 && core.some((part) => part.length > 2)))
      ) {
        return match[0];
      }
    } else if (!pure && !lead && !plus && kind === null) {
      return match[0];
    }
    const zero = plus || kind === "phone" ||
        (pure && core[0][0] === "0" && core.reduce((sum, part) => sum + part.length, 0) >= 10)
      ? "oh"
      : "zero";
    let spoken = pure
      ? digitGroups(core, zero)
      : core.map((part) => /^\d+$/.test(part) ? digits(part, zero) : alnum(part, zero)).join(" , ");
    if (lead) spoken = `${spelled(lead)} , ${spoken}`;
    if (trail) spoken = `${spoken} , ${spelled(trail)}`;
    return head + (plus ? " plus " : " ") + spoken + " " + tail;
  }
}
