export const ONES = [
  "zero",
  "one",
  "two",
  "three",
  "four",
  "five",
  "six",
  "seven",
  "eight",
  "nine",
  "ten",
  "eleven",
  "twelve",
  "thirteen",
  "fourteen",
  "fifteen",
  "sixteen",
  "seventeen",
  "eighteen",
  "nineteen",
];
export const TENS = ["twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"];
const SCALES = ["thousand", "million", "billion", "trillion", "quadrillion", "quintillion"];
const SCALE_LIMIT = 1000n ** BigInt(SCALES.length + 1);
const ORDINAL: ReadonlyMap<string, string> = new Map([
  ["one", "first"],
  ["two", "second"],
  ["three", "third"],
  ["five", "fifth"],
  ["eight", "eighth"],
  ["nine", "ninth"],
  ["twelve", "twelfth"],
]);

export function cardinal(value: number | bigint): string {
  const number = BigInt(value);
  if (number < 0n) return "minus " + cardinal(-number);
  if (number < 20n) return ONES[Number(number)];
  if (number < 100n) {
    const ones = Number(number % 10n);
    return TENS[Number(number / 10n) - 2] + (ones ? " " + ONES[ones] : "");
  }
  if (number < 1000n) {
    const rest = number % 100n;
    return ONES[Number(number / 100n)] + " hundred" + (rest ? " " + cardinal(rest) : "");
  }
  if (number >= SCALE_LIMIT) return digits(number.toString());
  const parts: string[] = [];
  let rest = number;
  for (let power = SCALES.length; power > 0; power--) {
    const size = 1000n ** BigInt(power);
    const count = rest / size;
    rest %= size;
    if (count) parts.push(cardinal(count) + " " + SCALES[power - 1]);
  }
  if (rest) parts.push(cardinal(rest));
  return parts.join(" ");
}

export function ordinal(value: number | bigint): string {
  const words = cardinal(value).split(" ");
  const last = words[words.length - 1];
  words[words.length - 1] = ORDINAL.get(last) ??
    (last.endsWith("y") ? last.slice(0, -1) + "ieth" : last + "th");
  return words.join(" ");
}

export function digits(text: string, zero = "zero"): string {
  return [...text]
    .filter((char) => char >= "0" && char <= "9")
    .map((char) => char === "0" ? zero : ONES[Number(char)])
    .join(" ");
}

export function year(number: number): string {
  if (!(1000 <= number && number <= 2999)) return cardinal(number);
  const high = Math.floor(number / 100);
  const low = number % 100;
  if (low === 0) return high % 10 === 0 ? cardinal(number) : cardinal(high) + " hundred";
  if (high === 20 && low < 10) return "two thousand " + ONES[low];
  return cardinal(high) + (low < 10 ? " oh " + ONES[low] : " " + cardinal(low));
}

export function pairs(number: number): string {
  const high = Math.floor(number / 100);
  const low = number % 100;
  if (!(100 <= number && number <= 9999) || (low === 0 && (high < 10 || high % 10 === 0))) {
    return cardinal(number);
  }
  if (low === 0) return cardinal(high) + " hundred";
  return cardinal(high) + (low < 10 ? " oh " + ONES[low] : " " + cardinal(low));
}

export function numberWords(text: string): string {
  const plain = text.replaceAll(",", "");
  const point = plain.indexOf(".");
  const whole = point < 0 ? plain : plain.slice(0, point);
  const fraction = point < 0 ? "" : plain.slice(point + 1);
  if (fraction) return (whole ? cardinal(BigInt(whole)) : "") + " point " + digits(fraction);
  if ((whole.length > 1 && whole.startsWith("0")) || whole.length > 18) return digits(whole);
  return cardinal(BigInt(whole));
}

export function duration(hours: number, minutes: number, seconds: number): string {
  const parts = ([[hours, "hour"], [minutes, "minute"], [seconds, "second"]] as const)
    .filter(([count]) => count)
    .map(([count, name]) => `${cardinal(count)} ${count === 1 ? name : name + "s"}`);
  if (parts.length < 2) return parts.length ? parts[0] : "zero seconds";
  return parts.slice(0, -1).join(", ") + " and " + parts[parts.length - 1];
}

export function pluralOf(words: string): string {
  const space = words.lastIndexOf(" ");
  const head = space < 0 ? "" : words.slice(0, space);
  const last = words.slice(space + 1);
  const plural = last.endsWith("y") ? last.slice(0, -1) + "ies" : last + "s";
  return (head ? head + " " : "") + plural;
}
