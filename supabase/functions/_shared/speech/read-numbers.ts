import {
  cardinal,
  clock,
  CONSTRUCT,
  construct,
  decimal,
  DECIMAL_FRACTION,
  digits,
  fraction,
  FRACTIONS,
  HOUR,
  meridiem,
  ORDINALS,
  WA,
  withArticle,
} from "./numbers.ts";
import { AR, D, DECIMAL_MARK, HARAKAT, pattern, SLOT, type Slots, WORD, WS } from "./prepare.ts";
import { pythonBigInt, pythonInt, pythonStrip } from "./python-text.ts";

export const NUMBER_SLOT = "\\uE800-\\uF6FF";
const DM = DECIMAL_MARK;
const DECIMAL_MARK_CHAR = String.fromCodePoint(0xe0f0);

function words(list: string): ReadonlySet<string> {
  return new Set(list.split(" "));
}

export const NO_CONSTRUCT = words(
  "آلاف أبريل أغسطس أكتوبر ألف أنا أو إحنا إلا إلى إن ابريل احنا اغسطس اكتوبر الا الاف الصبح الصبحية الضهر الظهر العشا العشاء العصر الف الفجر اللى اللي المسا المساء المغرب الى الي ان انا او ب بالضبط بالظبط بالليل بالمئة بالمائة بالمية بالنهار برا برضه برضو بره بس بعد بين تحت تقريبا تقريباً تلت جوه حتى حوالى حوالي دا درجة درجه ده دول دي ديسمبر ربع زائد زي سبتمبر صباحا صباحاً عشان علشان على علي عن عند عنده عندي ف فالمية فبراير فقط فوق فى في قبل كان كانت كدا كده كل كمان ل لحد لغاية لكن لما لو مارس مايو مساء مساءً مش مع مقابل مليار مليون من ميلادي ناقص نص نوفمبر هجري هما هو هي هيبقى و وبس وتلت وثانية ودقيقة وربع ولا ولكن ونص يا يبقى يعني يناير يوليو يونيو",
);

export const UNIT_NOUNS = words(
  "أمبير امبير بوصة تيرا جرام جنية جنيه جنيهاً جيجا حصان درهم دولار دينار ريال سنت سنتي سنتيمتر صاغ طن فدان فولت قرش كيلو كيلوجرام كيلومتر لتر متر مللي ملي ميجا وات يورو",
);

export const DATE_BEFORE = words(
  "التاريخ الموافق الموعد الميعاد اليوم بتاريخ بيوم تاريخ ليوم موعد ميعاد وتاريخ ويوم يوم",
);

export const LABEL_BEFORE = words(
  "أوضة إصدار اصدار الأوضة البوابة الحلقة الخط الخطوة الدور الرقم السنة الشقة الصفحة العمارة الغرفة الفصل الكود المادة الموديل النسخة النمرة اليوم برقم بوابة حلقة خط خطوة دور رقم سنة سنه شقة صفحة صفحه عمارة غرفة فصل كود ليلة مادة موديل نسخة نمرة ورقم ويوم يوم",
);

const SCALE_NOUNS = words("مليون مليار");

const T_PLURAL = new Map([["أيام", "tijjaːm"], ["ايام", "tijjaːm"], ["إيام", "tijjaːm"]]);

export const ARTICLE_IPA = new Map([
  ["ال", "ʔil"],
  ["بال", "bil"],
  ["لل", "lil"],
  ["وال", "wul"],
  ["فال", "fil"],
  ["وبال", "wubil"],
  ["عال", "ʕal"],
  ["كال", "kal"],
]);
const ARTICLES = new Set(ARTICLE_IPA.values());

export const CLITIC_IPA = new Map([
  ["ب", "bi"],
  ["ل", "li"],
  ["و", "wu"],
  ["ف", "fa"],
  ["ك", "ka"],
  ["وب", "wubi"],
  ["ول", "wuli"],
  ["ع", "ʕa"],
]);

const SUBUNIT = new Map([["جنيه", "قرش"], ["جنية", "قرش"], ["دولار", "سنت"], ["يورو", "سنت"]]);

const DIGIT_CUES = "كود|الكود|بالكود|رمز|الرمز|كلمة السر|الباسورد|باسورد|الرقم السري|رقم سري|" +
  "تليفون|التليفون|تلفون|موبايل|الموبايل|موبايلي|رقمي|رقمه|رقمها|رقمك|اتصل|اتصلوا|" +
  "اتصلي|كلمنا|كلموا|الخط الساخن|خط ساخن|هوت لاين|الهوت لاين|واتساب|الواتساب|" +
  "فاكس|الفاكس|رقم الطلب|رقم الأوردر|رقم الاوردر|الرقم القومي|رقم قومي|" +
  "رقم البطاقة|رقم الحساب|رقم العضوية|رقم|الرقم|برقم|ورقم";
const CALL_VERB =
  "اتصل|اتصلي|اتصلوا|اتصلت|كلم|كلمي|كلموا|كلمني|كلمنا|كلمونا|ابعت|ابعتي|ابعتوا|ابعتلي|" +
  "ابعتلنا|ابعتيلي|ابعتولنا|ابعث|اطلب|اطلبي|اطلبوا";
const MERIDIEM_AM = "ص|صباحا|صباحاً|صباحًا|الصبح";
const MERIDIEM_PM = "م|مساء|مساءً|مساءا|مساءًا|بالليل";
const MERIDIEM_TAIL = `(${WS}*(?:(${MERIDIEM_AM})|(${MERIDIEM_PM}))(?![${AR}${HARAKAT}]))?`;
const NUMBER_END = `(?:(?<=${D})|(?<=[${NUMBER_SLOT}]))`;

const OPERATORS: readonly [RegExp, string][] = [
  [pattern(`(?<=${D})${WS}*\\+${WS}*(?=${D})`), " زائد "],
  [pattern(`(?<=${D})${WS}*[×xX*]${WS}*(?=${D})`), " في "],
  [pattern(`(?<=${D})${WS}*÷${WS}*(?=${D})`), " على "],
  [pattern(`(?<=${D})${WS}*=${WS}*(?=${D})`), " يساوي "],
];
const DATE_ISO = pattern(
  `(?<![${D}/.\\-])(${D}{4})([/\\-])(${D}{1,2})\\2(${D}{1,2})(?![${D}/.\\-])`,
);
const DATE = pattern(
  `(?<![${D}/.\\-])(${D}{1,2})([/.\\-])(${D}{1,2})\\2(${D}{4}|${D}{2})(?![${D}/.\\-])`,
);
const PLUS_PHONE = pattern(`(?<![${D}${WORD}])\\+${WS}?(${D}[${D} \\-]{6,}${D})(?![${D}])`);
const PHONE_RUN = pattern(
  `(?<![${D}.,:/\\-])(0${D}{0,4}([ .\\-])${D}{1,8}(?:\\2${D}{1,8}){0,8})(?![${D}]|[.,:/]${D})`,
);
const CUE_NUMBER = pattern(
  `((?<![${AR}])(?:${DIGIT_CUES})(?:(?:${WS}+[${AR}]+)?${WS}+ال[${AR}]+)?` +
    `(?:${WS}+(?:على|علي|هو|هيكون|بتاعي|بتاعك|بتاعه|بتاعها|بتاعنا|بتاعكم)){0,2}${WS}*[:：#]?${WS}*)` +
    `(${D}[${D} \\-]{2,}${D})(?![${D}])`,
);
const CALL_ON = pattern(
  `((?<![${AR}])(?:و|ف)?(?:${CALL_VERB})(?![${AR}])(?:${WS}+[${AR}]+){0,3}` +
    `${WS}+(?:على|علي|ع)${WS}*[:#]?${WS}*)(${D}{3,})(?![${D}]|[.,:/${DM}]${D})`,
);
const GROUPED = pattern(
  `(?<![${D}.,:/\\-])(0${D}{1,4}(?:[ \\-]${D}{2,8}){1,4})(?![${D}]|[.,:/]${D})`,
);
const CARD = pattern(`(?<![${D}.,])(${D}{4}(?:[ \\-]${D}{4}){3})(?![${D}])`);
const HOTLINE = pattern(`(?<![${D}.,:/${DM}+])(19${D}{3})(?![${D}]|[.,:/${DM}]${D})`);
const BARE_AM = pattern(
  `(?<![${D}:.,])(${D}{1,2})${WS}*(?:ص|صباحا|صباحاً|صباحًا)(?![${AR}${HARAKAT}])`,
);
const BARE_PM = pattern(
  `(?<![${D}:.,])(${D}{1,2})${WS}*(?:م|مساء|مساءً|مساءا)(?![${AR}${HARAKAT}])`,
);
const TIME_CONTEXT = pattern(
  `${D}${WS}*:${WS}*${D}|ص(?![\\u0621-\\u064A])|الساعة|الساعه|صباح|مساء|بالليل|الصبح`,
  "u",
);
const TIME = pattern(
  `(?<![${D}:.,])(${D}{1,2})${WS}?:${WS}?(${D}{2})(?::${D}{2})?(?![${D}:])${MERIDIEM_TAIL}`,
);
const HOUR_MERIDIEM = pattern(
  `((?<![${AR}])(?:ال|و|ف|ب|لل)?(?:ساعة|ساعه)${WS}*)(${D}{1,2})(?![${D}:.,])${MERIDIEM_TAIL}`,
);
const SCORE = pattern(`(?<![${D}:.,])(${D}{1,3})${WS}?:${WS}?(${D}{1,3})(?![${D}:])`);
const MIXED_FRACTION = pattern(
  `(?<![${D}/.,])(${D}+)${WS}+(${D})/(${D}{1,2})(?![${D}/])`,
);
const FRACTION = pattern(`(?<![${D}/.,])(${D}{1,4})${WS}?/${WS}?(${D}{1,4})(?![${D}/])`);
const THOUSANDS_COMMA = pattern(
  `(?<![${D}.,${DM}])(${D}{1,3})((?:,${D}{3})+)(?![${D}]|[.,${DM}]${D})`,
);
const THOUSANDS_DOT = pattern(
  `(?<![${D}.,${DM}])(${D}{1,3})((?:\\.${D}{3})+)(?![${D}]|[.,${DM}]${D})`,
);
const THOUSANDS_DECIMAL = pattern(
  `(?<![${D}.,${DM}])(${D}{1,3}(?:,${D}{3})+)(\\.${D}+)(?![${D}]|[.,${DM}]${D})`,
);
const MONEY_DECIMAL = pattern(
  `(?<![${D}.,${DM}])(${D}+)[.,${DM}](${D}${D})${WS}*(جنيه|جنية|دولار|يورو)(?![${AR}${HARAKAT}])`,
);
const DECIMAL_NUMBER = pattern(
  `(?<![${D}.,${DM}])(${D}+)[.,${DM}](${D}+)(?![${D}]|[.,${DM}]${D})`,
);
const SCALED_DECIMAL = pattern(
  `(?<![${D}.,${DM}])(${D}+)[.,${DM}](${D}+)${WS}*(مليون|مليار|ألف|الف)(?![\\u0621-\\u064A])`,
);
const PERCENT_BEFORE = pattern(`%${WS}*(${D}+)`);
const PERCENT_AFTER = pattern(`${NUMBER_END}${WS}*%`);
const DEGREE = pattern(
  `(${D}+)${WS}*°${WS}*(?:[CcFf](?![A-Za-z])|[سم](?![${AR}]))?`,
);
const SCORE_CONTEXT = pattern(
  `(?<![${AR}])(?:ال|و|ف|ب)?(?:نتيجة|ماتش|مباراة|مباراه|ماتشات|شوط)(?![${AR}])` +
    `|(?<![${AR}])(?:كسب|خسر|غلب|اتغلب|فاز|اتعادل|تعادل)[${AR}]*` +
    `|(?<![${AR}])(?:هدف|أهداف|اهداف|جون|أجوان|اجوان|جول)(?![${AR}])`,
  "u",
);
const HOURS_CONTEXT = pattern(`(?<![${AR}])(?:ال)?(?:مواعيد|ساعة|ساعه|ساعات)(?![${AR}])`, "u");
const RANGE = pattern(
  `(?<![${D}.,:/\\-–${DM}])(${D}+)${WS}*[\\-–]${WS}*(${D}+)(?![${D}.,:/\\-–${DM}])`,
);
const NEGATIVE = pattern(`(?<![${WORD}${D}${SLOT}])[\\-−]${WS}*(?=${D})`);
const LEADING_ZERO = pattern(`(?<![${D}.,:/${DM}])(0${D}+)(?![${D}]|[.,:/${DM}]${D})`);
const LONG = pattern(`(?<![${D}.,:/${DM}])(${D}{7,})(?![${D}]|[.,:/${DM}]${D})`);
const ROUND = /^[1-9]0+$/u;
const YEAR_SUFFIX = pattern(
  `(?:(?<![${D}.,])(1${D}{3}|20${D}${D})|(?<=(?:سنة|عام|سنه)${WS})(${D}{1,4}))` +
    `${WS}*(م|هـ|ه)(?![${AR}${HARAKAT}²³23])`,
);
const UNITS: readonly [RegExp, readonly string[]][] = (
  [
    [`كم${WS}*/${WS}*(?:س|ساعة)`, ["kiːlo", "fi", "ssaːʕa"]],
    [`م${WS}*[²2]|متر مربع`, ["mitr", "murabbaʕ"]],
    ["كجم|كغ|كيلوجرام|كيلو جرام", ["kiːlo"]],
    ["كم", ["kiːlo"]],
    ["سم", ["santi"]],
    ["مم|ملم", ["milli"]],
    ["مل", ["milli"]],
    ["جم|غم|غ", ["ɡraːm"]],
    ["لتر", ["litr"]],
    ["م", ["mitr"]],
  ] as const
).map(([unit, ipa]) => [
  pattern(`${NUMBER_END}${WS}*(?:${unit})(?![${AR}${HARAKAT}])`),
  ipa,
]);
const THOUSAND_WORD = pattern(
  `(?<![${D}.,])(${D}+)${WS}+(?:آلاف|الاف|ألاف|ألف|الف)(?![${AR}])`,
);
const DEFINITE_NUMBER = pattern(
  `(?<![${AR}])(وبال|وال|بال|فال|لل|ال)${WS}*(${D}+)(?![${D}])`,
);
const CLITIC_NUMBER = pattern(
  `(?<![${AR}${HARAKAT}])([بلوفك])[${HARAKAT}]?${WS}*(${D}+)(?![${D}])`,
);
const INTEGER = pattern(`${D}+`);
const NEXT_WORD = pattern(`${WS}+([${AR}]{2,})(?![${AR}${HARAKAT}${D}${SLOT}])`, "uy");
const PREVIOUS_WORD = pattern(`([${AR}${HARAKAT}]+)${WS}*$`, "u");
const HOUR_WORD = pattern(
  `(?:^|${WS})(?:ال|و|ف|ب|لل|وال|بال)?(?:ساعة|ساعه)${WS}*$`,
  "u",
);
const HARAKA = pattern(`[${HARAKAT}]`);
const NOT_A_DIGIT = pattern(`\\P{Nd}`);
const CARD_SEPARATOR = /[ -]/u;

function nextWord(text: string, at: number): string | null {
  NEXT_WORD.lastIndex = at;
  return NEXT_WORD.exec(text)?.[1] ?? null;
}

function nextWordEnd(text: string, at: number): number {
  NEXT_WORD.lastIndex = at;
  NEXT_WORD.exec(text);
  return NEXT_WORD.lastIndex;
}

function previousWord(text: string, end: number): string | null {
  return PREVIOUS_WORD.exec(text.slice(0, end))?.[1] ?? null;
}

export function bare(word: string): string {
  return word.replace(HARAKA, "");
}

function codePoints(text: string): number {
  return [...text].length;
}

function asciiDigits(text: string): string {
  return [...text].map((char) => String(pythonInt(char))).join("");
}

function constructOf(n: bigint): string[] | null {
  return n <= 10_000n ? construct(Number(n)) : null;
}

function constructBefore(n: bigint, noun: string): string[] | null {
  if (SCALE_NOUNS.has(noun)) {
    return n % 100n === 0n && n >= 100n && n <= 900n ? constructOf(n) : null;
  }
  const hasConstruct = n <= 10n && Object.hasOwn(CONSTRUCT, Number(n));
  if (NO_CONSTRUCT.has(noun) || (UNIT_NOUNS.has(noun) && hasConstruct)) return null;
  return constructOf(n);
}

export function glue(prefixIpa: string, ipa: readonly string[]): string[] {
  if (ipa.length === 0) return [prefixIpa];
  if (ARTICLES.has(prefixIpa)) return [withArticle(ipa[0], prefixIpa), ...ipa.slice(1)];
  return [prefixIpa + ipa[0], ...ipa.slice(1)];
}

function hourWord(hour: number): string {
  return HOUR[hour % 12 || 12];
}

export function readNumbers(input: string, slots: Slots): string {
  const num = (ipa: readonly string[], display: string) =>
    slots.add(ipa, display, { numeric: true });

  const date = (found: string, day: string, month: string, year: string) => {
    const d = pythonInt(day);
    const m = pythonInt(month);
    if (!(d >= 1 && d <= 31 && m >= 1 && m <= 12)) return found;
    return num([...cardinal(d), ...cardinal(m), ...cardinal(pythonInt(year))], found);
  };

  const meridiemOf = (tail: string | undefined, hour: number): [string[], string] => {
    const written = pythonStrip(tail ?? "");
    if (!written) return [[], ""];
    if (written === "ص" || written === "م") return [meridiem(hour, written === "م"), ""];
    return [[], " " + written];
  };

  let text = input;
  for (const [operator, word] of OPERATORS) text = text.replace(operator, word);
  text = text.replace(
    DATE_ISO,
    (found, year: string, _: string, month: string, day: string) => date(found, day, month, year),
  );
  text = text.replace(
    DATE,
    (found, day: string, _: string, month: string, year: string) => date(found, day, month, year),
  );
  text = text.replace(
    PLUS_PHONE,
    (found, number: string) => num(["zaːjid", ...digits(number)], found),
  );

  text = text.replace(PHONE_RUN, (found, run: string, separator: string) => {
    const allDigits = run.replace(NOT_A_DIGIT, "");
    const groups = run.split(separator);
    if (
      codePoints(allDigits) < 7 ||
      (separator === "." && groups.length < 3) ||
      (groups[0] === "0" && groups.some((group) => codePoints(group) > 1))
    ) {
      return found;
    }
    return num(digits(allDigits), run);
  });

  text = text.replace(CUE_NUMBER, (found, cue: string, number: string) => {
    const need = cue.includes("كود") || cue.includes("رمز") ? 3 : 4;
    if (codePoints(number.replace(NOT_A_DIGIT, "")) < need) return found;
    return cue + num(digits(number), number);
  });

  text = text.replace(
    CALL_ON,
    (found, call: string, number: string, offset: number, whole: string) => {
      const next = nextWord(whole, offset + found.length);
      if (next !== null && !NO_CONSTRUCT.has(next)) return found;
      return call + num(digits(number), number);
    },
  );
  text = text.replace(GROUPED, (_, number: string) => num(digits(number), number));

  text = text.replace(CARD, (found, number: string) => {
    const groups = number.split(CARD_SEPARATOR);
    const years = groups.every((group) => {
      const year = pythonInt(group);
      return year >= 1900 && year <= 2099;
    });
    if (new Set(groups).size === 1 || years) return found;
    return num(digits(number), number);
  });

  text = text.replace(HOTLINE, (found, number: string, offset: number, whole: string) => {
    const next = nextWord(whole, offset + found.length);
    if (number.endsWith("00") || (next !== null && !NO_CONSTRUCT.has(next))) return found;
    return num(digits(number), number);
  });

  const bareMeridiem = (suffix: string) => (found: string, hour: string) => {
    const value = pythonInt(hour);
    return value >= 1 && value <= 12 ? `${hour}:00 ${suffix}` : found;
  };
  text = text.replace(BARE_AM, bareMeridiem("ص"));
  if (TIME_CONTEXT.test(text)) text = text.replace(BARE_PM, bareMeridiem("م"));
  text = text.replace(
    TIME,
    (found, hour: string, minute: string, tail: string | undefined) => {
      const h = pythonInt(hour);
      const m = pythonInt(minute);
      if (h > 24 || m > 59) return num([...cardinal(h), ...cardinal(m)], found);
      const [ipa, word] = meridiemOf(tail, h);
      return num([...clock(h, m), ...ipa], found) + word;
    },
  );
  text = text.replace(
    HOUR_MERIDIEM,
    (found, lead: string, hour: string, tail: string | undefined) => {
      const h = pythonInt(hour);
      if (!(h >= 1 && h <= 24)) return found;
      const [ipa, word] = meridiemOf(tail, h);
      return lead + num([hourWord(h), ...ipa], hour) + word;
    },
  );
  text = text.replace(
    SCORE,
    (found, home: string, away: string) =>
      num([...cardinal(pythonInt(home)), ...cardinal(pythonInt(away))], found),
  );

  text = text.replace(
    MIXED_FRACTION,
    (found, whole: string, numerator: string, denominator: string) =>
      num(
        [
          ...cardinal(pythonBigInt(whole)),
          WA,
          ...fraction(pythonInt(numerator), pythonInt(denominator)),
        ],
        found,
      ),
  );

  text = text.replace(
    FRACTION,
    (found, top: string, bottom: string, offset: number, whole: string) => {
      const a = pythonInt(top);
      const b = pythonInt(bottom);
      const previous = previousWord(whole, offset);
      if (
        (previous !== null && DATE_BEFORE.has(bare(previous)) && a >= 1 && a <= 31 && b >= 1 &&
          b <= 12) ||
        (a >= 1000 && b >= 1000)
      ) {
        return num([...cardinal(a), ...cardinal(b)], found);
      }
      if (FRACTIONS.has(`${a}/${b}`)) return num(fraction(a, b), found);
      if (b === 0 || (a >= 1 && a <= 31 && b >= 1 && b <= 12 && a > b)) {
        return num([...cardinal(a), ...cardinal(b)], found);
      }
      return num(fraction(a, b), found);
    },
  );

  text = text.replace(
    THOUSANDS_DECIMAL,
    (_, whole: string, rest: string) => whole.replaceAll(",", "") + rest,
  );
  text = text.replace(
    THOUSANDS_COMMA,
    (found, head: string, groups: string) =>
      num(cardinal(pythonBigInt(head + groups.replaceAll(",", ""))), found),
  );
  text = text.replace(
    THOUSANDS_DOT,
    (found, head: string, groups: string) =>
      num(cardinal(pythonBigInt(head + groups.replaceAll(".", ""))), found),
  );

  text = text.replace(SCALED_DECIMAL, (found, whole: string, frac: string, word: string) => {
    const scale = word.startsWith("مليون")
      ? 1_000_000n
      : word.startsWith("مليار")
      ? 1_000_000_000n
      : 1000n;
    const x = Number(`${asciiDigits(whole)}.${asciiDigits(frac)}`) * Number(scale);
    const half = Object.hasOwn(DECIMAL_FRACTION, frac) ? DECIMAL_FRACTION[frac] : undefined;
    if (half) {
      const wholeValue = pythonBigInt(whole);
      const head = wholeValue ? cardinal(wholeValue * scale) : [];
      return num(head.length ? [...head, WA, ...half] : [...half, ...cardinal(scale)], found);
    }
    if (!Number.isFinite(x)) {
      throw new RangeError("cannot convert float infinity to integer");
    }
    const rounded = Math.round(x);
    const n = BigInt(rounded);
    if (codePoints(frac) > 3 || Math.abs(x - rounded) > 1e-6 || (scale > 1000n && n % 1000n)) {
      return found;
    }
    return num(cardinal(n), found);
  });

  text = text.replace(MONEY_DECIMAL, (found, whole: string, cents: string, currency: string) => {
    if (Object.hasOwn(DECIMAL_FRACTION, cents) || cents === "00") return found;
    const subunit = num(cardinal(pythonInt(cents)), cents) + " " + SUBUNIT.get(currency);
    const wholeValue = pythonBigInt(whole);
    if (!wholeValue) return subunit;
    return num(cardinal(wholeValue), whole) + ` ${currency} و` + subunit;
  });
  text = text.replace(
    DECIMAL_NUMBER,
    (found, whole: string, frac: string) => num(decimal(whole, frac), found),
  );

  text = text.replace(PERCENT_BEFORE, "$1 %");
  text = text.replace(PERCENT_AFTER, " في المية ");
  text = text.replaceAll("%", " ");

  text = text.replace(DEGREE, (found, number: string) => {
    const n = pythonBigInt(number);
    const counted = n >= 3n && n <= 10n ? construct(Number(n)) : null;
    return num(counted ? [...counted, "darɡaːt"] : [...cardinal(n), "daraɡa"], found);
  });

  const score = SCORE_CONTEXT.test(text);
  const hours = HOURS_CONTEXT.test(text);
  text = text.replace(RANGE, (_, first: string, second: string) => {
    const a = pythonBigInt(first);
    const b = pythonBigInt(second);
    const isRange = !score && a > 0n && (b > a || (hours && b < a && a <= 12n));
    const secondIpa = isRange ? glue("li", cardinal(b)) : cardinal(b);
    return num(cardinal(a), first) + num(secondIpa, second);
  });
  text = text.replace(NEGATIVE, " ناقص ");

  text = text.replace(LEADING_ZERO, (_, number: string) => num(digits(number), number));
  text = text.replace(LONG, (_, number: string) => {
    if (ROUND.test(number)) return num(cardinal(pythonBigInt(number)), number);
    return num(digits(number), number);
  });

  text = text.replace(
    YEAR_SUFFIX,
    (_, year: string | undefined, counted: string | undefined, suffix: string) =>
      (year || counted) + (suffix === "م" ? " ميلادي" : slots.add(["hiɡri"], "هـ")),
  );
  for (const [unit, ipa] of UNITS) {
    text = text.replace(unit, (found) => slots.add(ipa, pythonStrip(found)));
  }
  text = text.replace(THOUSAND_WORD, (found, number: string) => {
    const n = pythonBigInt(number);
    return n <= 999n ? String(n * 1000n) : found;
  });

  text = text.replace(
    DEFINITE_NUMBER,
    (found, article: string, number: string, offset: number, whole: string) => {
      const articleIpa = ARTICLE_IPA.get(article)!;
      const n = pythonBigInt(number);
      const next = nextWord(whole, offset + found.length);
      const previous = previousWord(whole, offset);
      const counted = next === null ? null : constructBefore(n, next);
      let ipa: string[];
      if (counted) {
        ipa = counted;
      } else if (
        n >= 1n && n <= 10n && previous !== null &&
        ["ال", "لل", "بال"].some((prefix) => previous.startsWith(prefix))
      ) {
        ipa = [ORDINALS[Number(n)]];
      } else {
        ipa = cardinal(n);
      }
      return num(glue(articleIpa, ipa), found);
    },
  );

  text = text.replace(
    CLITIC_NUMBER,
    (found, clitic: string, number: string, offset: number, whole: string) => {
      const n = pythonBigInt(number);
      const next = nextWord(whole, offset + found.length);
      const counted = next === null ? null : constructBefore(n, next);
      return num(glue(CLITIC_IPA.get(clitic)!, counted || cardinal(n)), found);
    },
  );

  const out: string[] = [];
  let position = 0;
  for (const match of text.matchAll(INTEGER)) {
    const start = match.index;
    out.push(text.slice(position, start));
    const end = start + match[0].length;
    const n = pythonBigInt(match[0]);
    const before = text.slice(0, start);
    const next = nextWord(text, end);
    const previous = previousWord(text, start);
    let ipa: string[] | null = null;
    if (HOUR_WORD.test(before) && n >= 1n && n <= 24n) {
      ipa = [hourWord(Number(n))];
    } else if (previous !== null && LABEL_BEFORE.has(previous)) {
      ipa = null;
    } else if (next !== null && constructBefore(n, next)) {
      ipa = constructBefore(n, next);
      const plural = T_PLURAL.get(next);
      if (ipa && plural !== undefined && n <= 10n) {
        out.push(num(ipa, match[0]));
        out.push(slots.add([plural], next));
        position = nextWordEnd(text, end);
        continue;
      }
    }
    out.push(num(ipa || cardinal(n), match[0]));
    position = end;
  }
  out.push(text.slice(position));
  return out.join("").replaceAll(DECIMAL_MARK_CHAR, " ");
}
