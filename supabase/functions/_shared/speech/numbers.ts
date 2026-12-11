import { isPythonDigit, pythonBigInt, pythonInt } from "./python-text.ts";

const ONES = [
  "sefr",
  "waːħid",
  "itneːn",
  "talaːta",
  "ʔarbaʕa",
  "xamsa",
  "sitta",
  "sabʕa",
  "tamanja",
  "tisʕa",
  "ʕaʃara",
];

const TEENS: Record<number, string> = {
  11: "ħidaːʃar",
  12: "itnaːʃar",
  13: "talattaːʃar",
  14: "ʔarbaʕtaːʃar",
  15: "xamastaːʃar",
  16: "sittaːʃar",
  17: "sabaʕtaːʃar",
  18: "tamantaːʃar",
  19: "tisaʕtaːʃar",
};

const TENS: Record<number, string> = {
  20: "ʕiʃriːn",
  30: "talatiːn",
  40: "ʔarbiʕiːn",
  50: "xamsiːn",
  60: "sittiːn",
  70: "sabʕiːn",
  80: "tamaniːn",
  90: "tisʕiːn",
};

const HUNDREDS: Record<number, string> = {
  1: "mijja",
  2: "miteːn",
  3: "tultumijja",
  4: "rubʕumijja",
  5: "xumsumijja",
  6: "suttumijja",
  7: "subʕumijja",
  8: "tumnumijja",
  9: "tusʕumijja",
};

export const CONSTRUCT: Record<number, string> = {
  3: "talat",
  4: "ʔarbaʕ",
  5: "xamas",
  6: "sitt",
  7: "sabaʕ",
  8: "taman",
  9: "tisaʕ",
  10: "ʕaʃar",
};

const CONSTRUCT_HUNDREDS: Record<number, string> = {
  1: "mit",
  2: "miteːn",
  3: "tultumiːt",
  4: "rubʕumiːt",
  5: "xumsumiːt",
  6: "suttumiːt",
  7: "subʕumiːt",
  8: "tumnumiːt",
  9: "tusʕumiːt",
};

const DIGIT_WORDS = ONES.slice(0, 10);

export const WA = "wu";

const SCALES: ReadonlyArray<readonly [bigint, string, string, string]> = [
  [1_000_000_000n, "maljaːr", "maljareːn", "miljaraːt"],
  [1_000_000n, "maljoːn", "maljoneːn", "malajiːn"],
  [1000n, "ʔalf", "ʔalfeːn", "talaːf"],
];

function belowThousand(n: number): string[] {
  const words: string[] = [];
  const hundreds = Math.floor(n / 100);
  const rest = n % 100;
  if (hundreds) words.push(HUNDREDS[hundreds]);
  if (!rest) return words;
  if (words.length) words.push(WA);
  if (rest <= 10) {
    words.push(ONES[rest]);
  } else if (rest < 20) {
    words.push(TEENS[rest]);
  } else {
    const units = rest % 10;
    if (units) words.push(ONES[units], WA);
    words.push(TENS[rest - units]);
  }
  return words;
}

function scaleWords(
  count: bigint,
  one: string,
  two: string,
  plural: string,
): string[] {
  if (count === 1n) return [one];
  if (count === 2n) return [two];
  if (count >= 3n && count <= 10n) return [CONSTRUCT[Number(count)], plural];
  if (count < 1000n && count % 100n === 0n) {
    return [CONSTRUCT_HUNDREDS[Number(count / 100n)], one];
  }
  return [...(count < 1000n ? belowThousand(Number(count)) : cardinal(count)), one];
}

export function cardinal(n: number | bigint): string[] {
  const value = BigInt(n);
  if (value < 0n) return ["naːʔes", ...cardinal(-value)];
  if (value === 0n) return ["sefr"];
  const words: string[] = [];
  let rest = value;
  for (const [size, one, two, plural] of SCALES) {
    if (rest < size) continue;
    const count = rest / size;
    rest %= size;
    if (words.length) words.push(WA);
    words.push(...scaleWords(count, one, two, plural));
  }
  if (rest) {
    if (words.length) words.push(WA);
    words.push(...belowThousand(Number(rest)));
  }
  return words;
}

export function construct(n: number): string[] | null {
  if (n in CONSTRUCT) return [CONSTRUCT[n]];
  if (n % 100 === 0 && n >= 100 && n <= 900) {
    return [CONSTRUCT_HUNDREDS[n / 100]];
  }
  if (n % 1000 === 0 && n >= 3000 && n <= 10000) return cardinal(n);
  return null;
}

export function digits(text: string): string[] {
  return [...text].filter(isPythonDigit).map((char) => DIGIT_WORDS[pythonInt(char)]);
}

export const ORDINALS: Record<number, string> = {
  1: "ʔawwil",
  2: "taːni",
  3: "taːlit",
  4: "raːbiʕ",
  5: "xaːmis",
  6: "saːdis",
  7: "saːbiʕ",
  8: "taːmin",
  9: "taːsiʕ",
  10: "ʕaːʃir",
};

const SUN_CONSONANTS = ["t", "d", "s", "z", "ʃ", "r", "n", "l"];
const NOT_SUN_CLUSTERS = ["dʒ", "ts"];

export function withArticle(word: string, article = "ʔil"): string {
  if (word.startsWith("ʔ")) return article + word;
  const isSun = SUN_CONSONANTS.some((sun) => word.startsWith(sun)) &&
    !NOT_SUN_CLUSTERS.some((cluster) => word.startsWith(cluster));
  return isSun ? article.slice(0, -1) + word[0] + word : article + word;
}

export const HOUR: Record<number, string> = {
  1: "waħda",
  2: "itneːn",
  3: "talaːta",
  4: "ʔarbaʕa",
  5: "xamsa",
  6: "sitta",
  7: "sabʕa",
  8: "tamanja",
  9: "tisʕa",
  10: "ʕaʃara",
  11: "ħidaːʃar",
  12: "itnaːʃar",
};

function twelveHour(hour: number): number {
  return hour % 12 || 12;
}

function minutes(m: number): string[] {
  if (m === 1) return ["diʔiːʔa"];
  if (m === 2) return ["diʔiʔteːn"];
  if (m >= 3 && m <= 10) return [CONSTRUCT[m], "daʔaːjiʔ"];
  return [...cardinal(m), "diʔiːʔa"];
}

export function clock(hour: number, minute: number): string[] {
  const current = HOUR[twelveHour(hour)];
  const next = HOUR[(twelveHour(hour) % 12) + 1];
  if (minute === 0) return [current];
  const readings: Record<number, string[]> = {
    5: [current, WA, "xamsa"],
    10: [current, WA, "ʕaʃara"],
    15: [current, WA, "rubʕ"],
    20: [current, WA, "tilt"],
    25: [current, WA, "noss", "ʔilla", "xamsa"],
    30: [current, WA, "noss"],
    35: [current, WA, "noss", WA, "xamsa"],
    40: [next, "ʔilla", "tilt"],
    45: [next, "ʔilla", "rubʕ"],
    50: [next, "ʔilla", "ʕaʃara"],
    55: [next, "ʔilla", "xamsa"],
  };
  return readings[minute] ?? [current, WA, ...minutes(minute)];
}

export function meridiem(hour: number, pm: boolean): string[] {
  const h = twelveHour(hour);
  if (!pm) return h >= 4 && h <= 11 ? ["ʔessobħ"] : ["billeːl"];
  if (h === 12 || h <= 2) return ["ʔeddɑhr"];
  if (h <= 5) return ["ʔilʕɑsr"];
  return ["billeːl"];
}

export const FRACTIONS: ReadonlyMap<string, readonly string[]> = new Map([
  ["1/2", ["noss"]],
  ["1/3", ["tilt"]],
  ["2/3", ["tilteːn"]],
  ["1/4", ["rubʕ"]],
  ["3/4", ["talat", "tirbaːʕ"]],
  ["1/8", ["tumn"]],
  ["1/5", ["xums"]],
  ["1/10", ["ʕuʃr"]],
]);

export const DECIMAL_FRACTION: Record<string, string[]> = {
  "5": ["noss"],
  "50": ["noss"],
  "25": ["rubʕ"],
  "75": ["talat", "tirbaːʕ"],
};

export function fraction(numerator: number, denominator: number): string[] {
  const named = FRACTIONS.get(`${numerator}/${denominator}`);
  if (named) return [...named];
  return [...cardinal(numerator), "ʕala", ...cardinal(denominator)];
}

function stripZeros(text: string): string {
  return text.replace(/^0+|0+$/g, "");
}

export function decimal(integerPart: string, fractionPart: string): string[] {
  const whole = pythonBigInt(integerPart || "0");
  let frac = fractionPart;
  if ([...frac].length > 2) frac = frac.replace(/0+$/, "") || "0";
  if (Object.hasOwn(DECIMAL_FRACTION, frac)) {
    const named = DECIMAL_FRACTION[frac];
    return whole === 0n ? [...named] : [...cardinal(whole), WA, ...named];
  }
  if (!stripZeros(frac)) return cardinal(whole);
  const head = [...cardinal(whole), "fɑːsel"];
  if (frac.startsWith("0") || [...frac].length > 3) {
    return [...head, ...digits(frac)];
  }
  return [...head, ...cardinal(pythonInt(frac))];
}
