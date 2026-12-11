import { type Phones, VOWEL_SET } from "./dizione-symbols.ts";

export function promote(phones: Phones): Phones {
  const marks = phones.map(([, stress]) => stress);
  if (marks.includes(1)) return phones;
  const target = marks.includes(2)
    ? marks.lastIndexOf(2)
    : phones.findIndex(([phone]) => VOWEL_SET.has(phone));
  return phones.map(([phone, stress], index) => [phone, index === target ? 1 : stress] as const);
}
