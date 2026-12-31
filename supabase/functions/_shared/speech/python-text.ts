export const PYTHON_WHITESPACE =
  "\\t\\n\\v\\f\\r\\x1c-\\x20\\x85\\xa0\\u1680\\u2000-\\u200a\\u2028\\u2029\\u202f\\u205f\\u3000";

const LEADING_WHITESPACE = new RegExp(`^[${PYTHON_WHITESPACE}]+`, "u");
const TRAILING_WHITESPACE = new RegExp(`[${PYTHON_WHITESPACE}]+$`, "u");
const ALPHANUMERIC = /^[\p{L}\p{N}]$/u;

export function pythonStrip(text: string): string {
  return text.replace(LEADING_WHITESPACE, "").replace(TRAILING_WHITESPACE, "");
}

export function pythonLength(text: string): number {
  let length = 0;
  for (const _ of text) length++;
  return length;
}

export function pythonLstrip(text: string): string {
  return text.replace(LEADING_WHITESPACE, "");
}

export function isPythonAlnum(char: string): boolean {
  return ALPHANUMERIC.test(char);
}

export function hasPythonAlnum(text: string): boolean {
  return [...text].some(isPythonAlnum);
}

const ALPHA = /^\p{L}$/u;
const UPPER = /^\p{Uppercase}$/u;
const LOWER = /^\p{Lowercase}$/u;
const TITLE = /^\p{Lt}$/u;
const DECIMAL = /^\p{Nd}$/u;
const DIGIT =
  /^[\p{Nd}\u00b2\u00b3\u00b9\u1369-\u1371\u19da\u2070\u2074-\u2079\u2080-\u2089\u2460-\u2468\u2474-\u247c\u2488-\u2490\u24ea\u24f5-\u24fd\u24ff\u2776-\u277e\u2780-\u2788\u278a-\u2792\u{10a40}-\u{10a43}\u{10e60}-\u{10e68}\u{11052}-\u{1105a}\u{1f100}-\u{1f10a}]$/u;

export function isPythonAlpha(char: string): boolean {
  return ALPHA.test(char);
}

export function isPythonDigit(text: string): boolean {
  const chars = [...text];
  return chars.length > 0 && chars.every((char) => DIGIT.test(char));
}

export function isPythonUpper(text: string): boolean {
  return hasOnlyCase(text, UPPER, LOWER);
}

export function isPythonLower(text: string): boolean {
  return hasOnlyCase(text, LOWER, UPPER);
}

function hasOnlyCase(text: string, wanted: RegExp, other: RegExp): boolean {
  let cased = false;
  for (const char of text) {
    if (other.test(char) || TITLE.test(char)) return false;
    if (wanted.test(char)) cased = true;
  }
  return cased;
}

export function pythonInt(text: string): number {
  return Number(pythonBigInt(text));
}

export function pythonBigInt(text: string): bigint {
  let value = 0n;
  for (const char of text) {
    if (!DECIMAL.test(char)) {
      throw new RangeError(`invalid literal for int(): '${text}'`);
    }
    value = value * 10n + BigInt(decimalValue(char.codePointAt(0)!));
  }
  return value;
}

function decimalValue(codePoint: number): number {
  let start = codePoint;
  while (DECIMAL.test(String.fromCodePoint(start - 1))) start--;
  return (codePoint - start) % 10;
}

export function pythonFloatSum(values: Iterable<number>): number {
  let sum = 0;
  let compensation = 0;
  for (const value of values) {
    const next = sum + value;
    compensation += Math.abs(sum) >= Math.abs(value) ? (sum - next) + value : (value - next) + sum;
    sum = next;
  }
  return compensation !== 0 && Number.isFinite(compensation) ? sum + compensation : sum;
}
