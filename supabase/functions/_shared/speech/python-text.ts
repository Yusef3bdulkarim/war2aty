export const PYTHON_WHITESPACE =
  "\\t\\n\\v\\f\\r\\x1c-\\x20\\x85\\xa0\\u1680\\u2000-\\u200a\\u2028\\u2029\\u202f\\u205f\\u3000";

const LEADING_WHITESPACE = new RegExp(`^[${PYTHON_WHITESPACE}]+`, "u");
const TRAILING_WHITESPACE = new RegExp(`[${PYTHON_WHITESPACE}]+$`, "u");
const ALPHANUMERIC = /^[\p{L}\p{N}]$/u;

export function pythonStrip(text: string): string {
  return text.replace(LEADING_WHITESPACE, "").replace(TRAILING_WHITESPACE, "");
}

export function isPythonAlnum(char: string): boolean {
  return ALPHANUMERIC.test(char);
}

export function hasPythonAlnum(text: string): boolean {
  return [...text].some(isPythonAlnum);
}
