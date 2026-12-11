import { latinToIpa } from "./latin.ts";
import { FEMALE_NAMES } from "./names.ts";
import { cardinal, digits, ORDINALS } from "./numbers.ts";
import {
  isPythonDigit,
  PYTHON_WHITESPACE,
  pythonBigInt,
  pythonInt,
  pythonStrip,
} from "./python-text.ts";

export const AR = "\\u0621-\\u063A\\u0641-\\u064A\\u067E\\u0686\\u0698\\u06A4\\u06AF";
export const HARAKAT = "\\u064B-\\u0652";
export const SLOT = "\\uE100-\\uF6FF";
export const CLAUSE_PUNCT = "،؛؟?!.…:;,";
export const WS = `[${PYTHON_WHITESPACE}]`;
export const D = "\\p{Nd}";
export const WORD = "\\p{L}\\p{N}_";
const LATIN_IGNORING_CASE = "A-Za-z\\u0130\\u0131";
export const DECIMAL_MARK = "\\uE0F0";
const TATWEEL = String.fromCodePoint(0x640);
const KASRA = String.fromCodePoint(0x650);
const FATHA = String.fromCodePoint(0x64e);

const LATIN_SLOT_START = 0xe100;
const NUMBER_SLOT_START = 0xe800;
const SLOT_END = 0xf700;

export type Slot = {
  ipa: string[];
  display: string;
  numeric: boolean;
  hand: boolean;
};

type SlotOptions = { numeric?: boolean; hand?: boolean; pad?: boolean };

export class Slots {
  readonly items: Slot[] = [];

  add(
    ipa: readonly string[],
    display: string,
    { numeric = false, hand = true, pad = true }: SlotOptions = {},
  ): string {
    const index = this.items.length;
    const base = numeric ? NUMBER_SLOT_START : LATIN_SLOT_START;
    const limit = numeric ? SLOT_END : NUMBER_SLOT_START;
    if (base + index >= limit) {
      throw new RangeError("too many number/Latin tokens in one text");
    }
    this.items.push({ ipa: [...ipa], display, numeric, hand });
    const char = String.fromCodePoint(base + index);
    return pad ? ` ${char} ` : char;
  }

  get(char: string): Slot {
    const code = char.codePointAt(0)!;
    return this.items[code - (code >= NUMBER_SLOT_START ? NUMBER_SLOT_START : LATIN_SLOT_START)];
  }
}

export type PrepareStats = {
  scriptStripped: number;
  latinTransliterated: number;
  symbolsStripped: number;
};

export type Prepared = { text: string; slots: Slots; stats: PrepareStats };

export function pattern(source: string, flags = "gu"): RegExp {
  return new RegExp(source, flags);
}

const PRESENTATION = pattern("[\\uFB50-\\uFDFF\\uFE70-\\uFEFF]");
const FOLD = new Map<string, string>([
  ...[
    [0x6a9, 0x643],
    [0x6cc, 0x64a],
    [0x6c0, 0x629],
    [0x6d5, 0x647],
    [0x6be, 0x647],
    [0x6d2, 0x64a],
    [0x6c3, 0x629],
    [0x679, 0x62a],
    [0x688, 0x62f],
    [0x691, 0x631],
    [0x6ba, 0x646],
    [0x671, 0x627],
    [0x6a8, 0x6af],
    [0x672, 0x623],
    [0x673, 0x625],
    [0x675, 0x623],
    [0x676, 0x624],
    [0x678, 0x626],
    [0x6ad, 0x6af],
    [0x6ab, 0x643],
  ].map(([from, to]): [string, string] => [String.fromCodePoint(from), String.fromCodePoint(to)]),
  ...[0x660, 0x6f0].flatMap((zero) =>
    Array.from({ length: 10 }, (_, digit): [string, string] => [
      String.fromCodePoint(zero + digit),
      String(digit),
    ])
  ),
  ...[
    [0x66a, "%"],
    [0x66c, ","],
    [0x66b, String.fromCodePoint(0xe0f0)],
    [0xbd, " 1/2"],
    [0xbc, " 1/4"],
    [0xbe, " 3/4"],
    [0x2153, " 1/3"],
    [0x2154, " 2/3"],
    [0x215b, " 1/8"],
    [0x2155, " 1/5"],
  ].map(([from, to]): [string, string] => [String.fromCodePoint(from as number), to as string]),
  ...[0xa0, 0x202f, 0x2007, 0x2009, 0x200a, 0x3000, 0x205f, 0x9, 0xa, 0xd, 0x200c].map(
    (from): [string, string] => [String.fromCodePoint(from), " "],
  ),
  ...[
    0x200b,
    0x200d,
    0x200e,
    0x200f,
    0x202a,
    0x202b,
    0x202c,
    0x202d,
    0x202e,
    0x2066,
    0x2067,
    0x2068,
    0x2069,
    0xfeff,
    0xad,
    0x61c,
    0x653,
    0x654,
    0x655,
    0x656,
    0x657,
    0x658,
    0x65f,
  ].map((from): [string, string] => [String.fromCodePoint(from), ""]),
]);
const DAGGER_YA = pattern(`ى[${HARAKAT}]*\\u0670`);
const DAGGER = pattern(`[${HARAKAT}]*\\u0670`);

function foldUnicode(text: string): string {
  const composed = text.replace(PRESENTATION, (form) => form.normalize("NFKC"));
  const folded = [...composed].map((char) => FOLD.get(char) ?? char).join("");
  return folded.replace(DAGGER_YA, "ى").replace(DAGGER, "ا").replaceAll("...", "…");
}

const CITATION = /\[[^\]]*\]/gu;
const SOURCE_TAG = pattern(
  `\\((?:رويترز|أ${WS}?ف${WS}?ب|ا${WS}?ف${WS}?ب|فرانس${WS}?برس|أسوشيتد${WS}?برس|` +
    `reuters|assoc[i\\u0130\\u0131]ated${WS}?press|ap|afp)\\.?\\)`,
  "giu",
);
const NON_ARABIC_SCRIPT = pattern(
  "[\\u0370-\\u03FF\\u0400-\\u052F\\u0530-\\u058F\\u0590-\\u05FF\\u0900-\\u0DFF" +
    "\\u0E00-\\u0EFF\\u0F00-\\u0FFF\\u1000-\\u109F\\u10A0-\\u10FF\\u1200-\\u137F" +
    "\\u3040-\\u30FF\\u3100-\\u312F\\u3130-\\u318F\\u3400-\\u4DBF\\u4E00-\\u9FFF" +
    "\\uAC00-\\uD7AF\\u{20000}-\\u{2CEAF}\\uFF00-\\uFFEF]",
);
const QUOTES = /["“”„«»‹›`‘‚‛]/gu;
const APOSTROPHE = /(?<![A-Za-z])['’]|['’](?![A-Za-z])/gu;

const EMAIL_URL = pattern(
  `[${WORD}.+\\-]+@[${WORD}\\-]+(?:\\.[${WORD}\\-]+)+|(?:https?://|www\\.)[^${PYTHON_WHITESPACE}\\u0600-\\u06FF]+`,
  "giu",
);
const MERIDIEM_LATIN = pattern(
  `(?<![${D}:])(${D}{1,2})(:${D}{2})?${WS}*(?:([aA])|([pP]))\\.?${WS}?[mM]\\.?(?![A-Za-z])`,
);
const CURRENCY_BEFORE = pattern(
  `(?<![${LATIN_IGNORING_CASE}])(US\\$|\\$|USD|€|EUR|£|EGP|L\\.E\\.?|LE|SAR|AED|KWD|QAR)${WS}*(?=${D})`,
  "giu",
);
const CURRENCY_HELD = pattern(`\\{([^}]*)\\}${WS}*(${D}[${D},.${DECIMAL_MARK}]*)`);
const CURRENCY_GULF = pattern(
  `(?<=[${D}${DECIMAL_MARK}])${WS}*(SAR|AED|KWD|QAR)(?![${LATIN_IGNORING_CASE}])`,
  "giu",
);
const GULF_WORD = new Map([["sar", "ريال"], ["aed", "درهم"], ["kwd", "دينار"], ["qar", "ريال"]]);
const CURRENCY_AFTER = pattern(
  `(?<=[${D}${DECIMAL_MARK}])${WS}*(?:(US\\$|\\$|USD|dollars?)|(€|EUR|euros?)|(£|EGP|L\\.E\\.?|LE)` +
    `|(ج${WS}*\\.${WS}*م${WS}*\\.?|جم${WS}*\\.|ج(?![${AR}${HARAKAT}])))(?![${LATIN_IGNORING_CASE}])`,
  "giu",
);
const TATWEEL_PROCLITIC = pattern(
  `(?<![${AR}])(وبال|وال|بال|فال|عال|كال|لل|ال|وب|ول|ب|ل|ك|و|ف)\\u0640+${WS}*(?=[${AR}A-Za-z${D}])`,
);
const LATIN_TOKEN = /[A-Za-z0-9]*[A-Za-z][A-Za-z0-9]*(?:['’&-][A-Za-z0-9]+)*&?/gu;
const EMOTICON =
  /(?<![A-Za-z0-9])(?:[:;=][-'^o]?[()DPpOo\]\[|*@$]+|[xX][Dd]+|<\/?3+|\^[_.-]?\^|[-T>oO][_.][-T<oO]|:'\()(?![A-Za-z0-9])/gu;
const LATIN_UNIT = pattern(
  `(?<![A-Za-z])(${D}+(?:[.,]${D}+)?)${WS}*(km|kg|mg|cm|mm|ml|g|gb|GB|Gb|mb|MB|Mb|tb|TB|kb|KB|` +
    `mbps|Mbps|gbps|Gbps|ghz|GHz|mhz|MHz|mah|mAh|kwh|kWh|kw|kW)(?![A-Za-z])`,
);
const DEGREE_LATIN = pattern(`°${WS}*[CcFf](?![A-Za-z])`);
const KMH = pattern(`(?<=${D})${WS}*(?:km/h|kmh|kph|KM/H)(?![A-Za-z])`);
const KILO = pattern(`(?<![A-Za-z${D}.,])(${D}+(?:\\.${D}+)?)${WS}?([kKM])(?![A-Za-z])`);
const TIMES_LATIN = pattern(`(?<=${D})${WS}*[xX×]${WS}*(?=${D})`);
const VERSUS = /(?<![A-Za-z])(?:vs|VS|Vs|v\.s)\.?(?![A-Za-z])/gu;
const LATIN_TITLE = /(?<![A-Za-z])(Dr|Mr|Mrs|Prof|Eng)\./gu;
const PHONE_ABBREV = pattern(`(?<![${AR}])ت${WS}*[:/]${WS}*(?=[+${D}])`);
const LATIN_CUE = pattern(
  `(?<![A-Za-z])((?:OTP|PIN|CVV|[Cc]ode|CODE|ID)(?:${WS}+(?:بتاعي|بتاعك|بتاعه|بتاعها|بتاعنا|هو))?${WS}*[:#]?${WS}*)` +
    `(${D}{3,})(?![${D}]|[.,:/]${D})`,
);
const LATIN_ORDINAL = pattern(
  `(?<![${WORD}])(${D}+)(?:st|nd|rd|th)(?![${LATIN_IGNORING_CASE}])`,
  "giu",
);
const ARABIC_OR_HARAKA = pattern(`^[${AR}${HARAKAT}]`, "u");

const URL_SEPARATOR = /([.@/:_-])/u;
const URL_PARTS = new Map<string, string[]>([
  ["com", ["kom"]],
  ["net", ["net"]],
  ["org", ["ʔorɡ"]],
  ["eg", ["ʔiː", "dʒiː"]],
  ["gov", ["ɡof"]],
  ["edu", ["ʔedu"]],
  ["io", ["ʔaj", "ʔoː"]],
  ["http", []],
  ["https", []],
]);

function urlIpa(address: string): string[] {
  const words: string[] = [];
  for (const part of address.split(URL_SEPARATOR)) {
    if (part === "" || "/:_-".includes(part)) continue;
    const lower = part.toLowerCase();
    const known = URL_PARTS.get(lower);
    if (part === ".") words.push("dot");
    else if (part === "@") words.push("ʔat");
    else if (lower === "www") words.push("dabliju", "dabliju", "dabliju");
    else if (known !== undefined) words.push(...known);
    else if (isPythonDigit(part)) words.push(...digits(part));
    else words.push(...latinToIpa(part));
  }
  return words;
}

function asciiNumber(text: string): number {
  return Number([...text].map((char) => (char === "." ? char : String(pythonInt(char)))).join(""));
}

function readKilo(found: string, number: string, scale: string): string {
  if (scale === "K" && [...number].length === 1) return found;
  const value = asciiNumber(number) * (scale === "M" ? 1_000_000 : 1000);
  if (!Number.isFinite(value)) {
    throw new RangeError("cannot convert float infinity to integer");
  }
  return Number.isInteger(value) ? BigInt(value).toString() : found;
}

function readLatinUnit(found: string, number: string, unit: string): string {
  if (unit !== "g") return `${number} ${unit}`;
  return ["2", "3", "4", "5"].includes(number) ? found : `${number} جم`;
}

function ordinalIpa(number: string): string[] {
  const value = pythonBigInt(number);
  const ordinal = value <= 10n ? ORDINALS[Number(value)] : undefined;
  return ordinal === undefined ? cardinal(value) : [ordinal];
}

function gulfWord(code: string): string {
  const word = GULF_WORD.get(code.toLowerCase());
  if (word === undefined) throw new RangeError(`no Gulf currency named ${code}`);
  return word;
}

const FIXED_ABBREVIATIONS: readonly [RegExp, string][] = [
  [pattern(`(?<![${AR}])ق${WS}*\\.${WS}*م${WS}*\\.?(?![${AR}])`), " قبل الميلاد "],
  [pattern(`(?<![${AR}])ص${WS}*\\.${WS}*ب${WS}*\\.?(?![${AR}])`), " صندوق بريد "],
  [
    pattern(`(?<![${AR}])ج${WS}*\\.${WS}*م${WS}*\\.${WS}*ع${WS}*\\.?(?![${AR}])`),
    " جمهورية مصر العربية ",
  ],
  [pattern(`(?<![${AR}])[اإ]لخ${WS}*\\.?(?![${AR}])`), " إلى آخره "],
  [pattern(`(?<![${AR}])ش${WS}*\\.${WS}*(?=[${AR}])`), "شارع "],
];

function fixedAbbreviations(text: string): string {
  return FIXED_ABBREVIATIONS.reduce(
    (current, [abbreviation, words]) => current.replace(abbreviation, words),
    text,
  );
}

export function prepareBeforeNumbers(input: string): Prepared {
  const slots = new Slots();
  const stats: PrepareStats = { scriptStripped: 0, latinTransliterated: 0, symbolsStripped: 0 };
  let text = foldUnicode(input);
  const foreign = text.match(NON_ARABIC_SCRIPT);
  if (foreign) {
    stats.scriptStripped = foreign.length;
    text = text.replace(NON_ARABIC_SCRIPT, " ");
  }
  text = text.replace(CITATION, " ").replace(SOURCE_TAG, " ").replace(QUOTES, " ")
    .replace(APOSTROPHE, " ");

  text = text.replace(EMAIL_URL, (address) => slots.add(urlIpa(address), address));
  text = text.replace(EMOTICON, " ").replace(DEGREE_LATIN, "°").replace(KMH, " كم/س");
  text = text.replace(
    LATIN_CUE,
    (_, cue: string, number: string) => cue + slots.add(digits(number), number, { numeric: true }),
  );
  text = text.replace(TIMES_LATIN, " في ").replace(VERSUS, " ضد ").replace(LATIN_TITLE, "$1 ");
  text = text.replace(LATIN_UNIT, readLatinUnit).replace(KILO, readKilo);
  text = text.replace(
    MERIDIEM_LATIN,
    (_, hour: string, minutes: string | undefined, am: string | undefined) =>
      `${hour}${minutes || ":00"} ${am ? "ص" : "م"}`,
  );
  text = text.replace(PHONE_ABBREV, "تليفون ");
  text = text.replace(CURRENCY_BEFORE, (_, currency: string) => `{${currency}}`);
  text = text.replace(
    CURRENCY_HELD,
    (_, currency: string, amount: string) => ` ${amount}${currency} `,
  );
  text = text.replace(
    CURRENCY_AFTER,
    (_, dollar: string | undefined, euro: string | undefined) =>
      ` ${dollar ? "دولار" : euro ? "يورو" : "جنيه"} `,
  );
  text = text.replace(CURRENCY_GULF, (_, code: string) => ` ${gulfWord(code)} `);
  text = text.replaceAll("$", " ").replaceAll("€", " ").replaceAll("£", " ");
  text = text.replace(
    LATIN_ORDINAL,
    (found, number: string) => slots.add(ordinalIpa(number), found, { numeric: true }),
  );
  text = text.replace(TATWEEL_PROCLITIC, "$1").replaceAll(TATWEEL, "");

  text = text.replace(LATIN_TOKEN, (token, offset: number, whole: string) => {
    const ipa = latinToIpa(token);
    if (ipa.length === 0) return " ";
    stats.latinTransliterated += 1;
    const glued = offset > 0 && ARABIC_OR_HARAKA.test(whole[offset - 1]);
    return glued ? slots.add(ipa, token, { pad: false }) + " " : slots.add(ipa, token);
  });
  return { text: fixedAbbreviations(text), slots, stats };
}

const TITLES: readonly [RegExp, string, string][] = [
  [
    pattern(`(?<![${AR}])أ${WS}*\\.${WS}*د${WS}*\\.?${WS}*(?=[${AR}])`),
    "أستاذ دكتور",
    "أستاذة دكتورة",
  ],
  [pattern(`(?<![${AR}])د${WS}*[./]${WS}*(?=[${AR}])`), "دكتور", "دكتورة"],
  [pattern(`(?<![${AR}])[أا]${WS}*[./]${WS}*(?=[${AR}])`), "أستاذ", "أستاذة"],
  [pattern(`(?<![${AR}])م${WS}*[./]${WS}*(?=[${AR}])`), "مهندس", "مهندسة"],
  [pattern(`(?<![${AR}])ك${WS}*[./]${WS}*(?=[${AR}])`), "كابتن", "كابتن"],
];
const LEADING_ARABIC_WORD = pattern(`^[${AR}]+`, "u");

function titles(text: string): string {
  return TITLES.reduce(
    (current, [title, male, female]) =>
      current.replace(title, (found: string, offset: number, whole: string) => {
        const next = whole.slice(offset + found.length).match(LEADING_ARABIC_WORD);
        return (next !== null && FEMALE_NAMES.has(next[0]) ? female : male) + " ";
      }),
    text,
  );
}

const AMPERSAND = pattern(`${WS}*&${WS}*`);
const DASH = pattern(
  `${WS}*[\\u2010-\\u2015\\u2212]+${WS}*|${WS}+-+${WS}+|^${WS}*-+${WS}*|${WS}*-+${WS}*$`,
);
const SYMBOLS = pattern(`[^${AR}${HARAKAT}${SLOT}${PYTHON_WHITESPACE}${CLAUSE_PUNCT}]+`);
const LAUGH = pattern(`(?<![${AR}])(?:ه{3,}|(?:ها){2,}ه?)(?![${AR}])`);
const LAUGH_DROPPED = pattern(`(?<![${AR}])(?:[هخ]{4,}|(?:هع){2,})(?![${AR}])`);
const STRETCH_VOWEL = /([اويأإآى])\1{2,}/gu;
const STRETCH_CONSONANT = pattern(`([${AR}])\\1{2,}`);
const STRETCH_MIDDLE = pattern(`(?<=[${AR}])((?![لن])[${AR}])\\1{2,}(?=[${AR}])`);
const STRETCH_LAST = pattern(`(?<=[${AR}][${AR}])([${AR}])\\1{2,}(?![${AR}${HARAKAT}])`);
const STRETCH_FINAL_ALEF = pattern(`(?<=[\\u0621-\\u064A])اا+(?=${WS}|$)`);
const LONE_ARTICLE = pattern(`(?<![${AR}${HARAKAT}])ال${WS}+(?=[${AR}])`);
const LONE_ARTICLE_END = pattern(`(?<![${AR}${HARAKAT}])ال(?![${AR}${HARAKAT}${SLOT}])`);
const PARTICLE_SUKUN = pattern(`(?<![${AR}])([بلفعوك])\\u0652(?=${WS})`);
const BARE_PARTICLE = pattern(
  `(?<![${AR}${HARAKAT}${SLOT}])([بلفعوك])${WS}+(?=[${AR}][${AR}${HARAKAT}]|[${SLOT}])`,
);
const PARTICLE_MARK = new Map([
  ["ب", KASRA],
  ["ل", KASRA],
  ["و", KASRA],
  ["ف", FATHA],
  ["ع", FATHA],
  ["ك", FATHA],
]);
const LETTER_NAME = new Map<string, string>(
  ([
    [0x627, "ألف"],
    [0x623, "ألف"],
    [0x625, "ألف"],
    [0x622, "ألف"],
    [0x649, "ألف"],
    [0x621, "همزة"],
    [0x624, "همزة"],
    [0x626, "همزة"],
    [0x628, "باء"],
    [0x62a, "تاء"],
    [0x629, "تاء"],
    [0x62b, "ثاء"],
    [0x62c, "جيم"],
    [0x62d, "حاء"],
    [0x62e, "خاء"],
    [0x62f, "دال"],
    [0x630, "ذال"],
    [0x631, "راء"],
    [0x632, "زاي"],
    [0x633, "سين"],
    [0x634, "شين"],
    [0x635, "صاد"],
    [0x636, "ضاد"],
    [0x637, "طاء"],
    [0x638, "ظاء"],
    [0x639, "عين"],
    [0x63a, "غين"],
    [0x641, "فاء"],
    [0x642, "قاف"],
    [0x643, "كاف"],
    [0x644, "لام"],
    [0x645, "ميم"],
    [0x646, "نون"],
    [0x647, "هاء"],
    [0x648, "واو"],
    [0x64a, "ياء"],
    [0x67e, "بيه"],
    [0x686, "تشيه"],
    [0x698, "جيه"],
    [0x6a4, "فيه"],
    [0x6af, "جيه"],
  ] as const).map(([letter, name]) => [String.fromCodePoint(letter), name]),
);
const LONE_LETTER = pattern(
  `(?<![${AR}${HARAKAT}${SLOT}])([${AR}])[${HARAKAT}]*(?![${AR}${HARAKAT}${SLOT}])`,
);
const WHITESPACE_RUN = pattern(`${WS}+`);

function loneLetter(found: string, letter: string): string {
  const mark = PARTICLE_MARK.get(letter);
  if (mark !== undefined && found.includes(mark)) return found;
  return LETTER_NAME.get(letter) ?? letter;
}

export function prepareAfterNumbers({ text: input, slots, stats }: Prepared): Prepared {
  let text = titles(input);
  text = text.replace(AMPERSAND, " و ").replace(DASH, " , ").replaceAll("-", " ");
  const symbolsStripped = text.match(SYMBOLS)?.length ?? 0;
  text = text.replace(SYMBOLS, " ");
  text = text.replace(
    LAUGH,
    (laugh) => " , " + slots.add([[...laugh].length >= 5 ? "hahaha" : "haha"], laugh) + " , ",
  );
  text = text.replace(LAUGH_DROPPED, " ");
  text = text.replace(STRETCH_VOWEL, "$1").replace(STRETCH_LAST, "$1").replace(
    STRETCH_MIDDLE,
    "$1",
  );
  text = text.replace(STRETCH_CONSONANT, "$1$1").replace(STRETCH_FINAL_ALEF, "ا");
  text = text.replace(LONE_ARTICLE, "ال").replace(LONE_ARTICLE_END, " ");
  text = text.replace(PARTICLE_SUKUN, "$1");
  text = text.replace(
    BARE_PARTICLE,
    (_, particle: string) => particle + PARTICLE_MARK.get(particle) + " ",
  );
  text = text.replace(LONE_LETTER, loneLetter);
  return {
    text: pythonStrip(text.replace(WHITESPACE_RUN, " ")),
    slots,
    stats: { ...stats, symbolsStripped },
  };
}
