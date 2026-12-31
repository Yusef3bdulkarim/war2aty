import { type Phones, VOWEL_SET } from "./dizione-symbols.ts";

const SPLIT: ReadonlyMap<string, string> = new Map([
  ["ɑːɹ", "ɑː"],
  ["ɔːɹ", "ɔː"],
  ["oːɹ", "oː"],
  ["ɪɹ", "ɪ"],
  ["ɛɹ", "ɛ"],
  ["ʊɹ", "ʊ"],
]);
const RHOTIC: ReadonlySet<string> = new Set(["ɚ", "ɜː", "aɪɚ"]);
const NO_LINK_BEFORE: ReadonlySet<string> = new Set(["and", "or", "if"]);
const FLAP_BEFORE_VOWEL: ReadonlySet<string> = new Set(["it", "at"]);

export type UnitSource =
  | "inline"
  | "letters"
  | "name"
  | "phrase"
  | "prefix"
  | "homograph"
  | "function"
  | "dictionary"
  | "ending"
  | "model";

export class SentenceUnit {
  constructor(
    readonly word: string,
    public phones: Phones,
    readonly kind: string,
    readonly final: Phones | null,
    readonly attach: boolean,
    readonly source: UnitSource,
  ) {}

  get lastWord(): string {
    return this.word.slice(this.word.lastIndexOf(" ") + 1);
  }

  get firstWord(): string {
    return this.word.split(" ")[0];
  }
}

export function unstress(phones: Phones): Phones {
  return phones.map(([phone]) => [phone, 0] as const);
}

export function promote(phones: Phones): Phones {
  const marks = phones.map(([, stress]) => stress);
  if (marks.includes(1)) return phones;
  const target = marks.includes(2)
    ? marks.lastIndexOf(2)
    : phones.findIndex(([phone]) => VOWEL_SET.has(phone));
  return phones.map(([phone, stress], index) => [phone, index === target ? 1 : stress] as const);
}

function hasVowel(phones: Phones): boolean {
  return phones.some(([phone]) => VOWEL_SET.has(phone));
}

function stressedInClause(
  unit: SentenceUnit,
  index: number,
  count: number,
  primaryFollows: boolean,
) {
  const promoted = () => unit.final ?? promote(unit.phones);
  const last = index === count - 1;
  switch (unit.kind) {
    case "u":
      return unstress(unit.phones);
    case "uf":
      return last ? promoted() : unstress(unit.phones);
    case "ur":
      return primaryFollows ? unstress(unit.phones) : promoted();
    case "s":
      return primaryFollows ? unit.phones : promoted();
    case "si":
      if (!primaryFollows) return promoted();
      return index === 0 ? unit.phones : unstress(unit.phones);
    case "pf":
      return last ? promoted() : unit.phones;
    default:
      return unit.phones;
  }
}

export function stressClause(units: SentenceUnit[]): void {
  let primaryFollows = false;
  for (let index = units.length - 1; index >= 0; index--) {
    const unit = units[index];
    unit.phones = stressedInClause(unit, index, units.length, primaryFollows);
    primaryFollows ||= unit.phones.some(([, stress]) => stress === 1);
  }
  if (units.length && !units.some((unit) => unit.phones.some(([, stress]) => stress !== 0))) {
    const last = units.findLast((unit) => hasVowel(unit.phones));
    if (last !== undefined) last.phones = promote(last.phones);
  }
}

export function joinClause(units: SentenceUnit[]): void {
  for (let index = 0; index + 1 < units.length; index++) {
    const unit = units[index];
    const following = units[index + 1];
    if (!unit.phones.length || !following.phones.length || !VOWEL_SET.has(following.phones[0][0])) {
      continue;
    }
    const [last, stress] = unit.phones[unit.phones.length - 1];
    const kept = unit.phones.slice(0, -1);
    if (unit.lastWord === "the" && last === "ə") {
      unit.phones = [...kept, ["ɪ", stress]];
    } else if (unit.lastWord === "to" && last === "ə") {
      unit.phones = [...kept, ["ʊ", stress]];
    } else if (NO_LINK_BEFORE.has(following.firstWord)) {
      continue;
    } else if (SPLIT.has(last)) {
      unit.phones = [...kept, [SPLIT.get(last)!, stress], ["ɹ", 0]];
    } else if (RHOTIC.has(last)) {
      unit.phones = [...unit.phones, ["ɹ", 0]];
    } else if (
      last === "t" && FLAP_BEFORE_VOWEL.has(unit.word) && unit.phones.length > 1 &&
      VOWEL_SET.has(unit.phones[unit.phones.length - 2][0])
    ) {
      unit.phones = [...kept, ["ɾ", 0]];
    }
  }
}

export function groups(units: readonly SentenceUnit[]): Phones[] {
  const out: Phones[] = [];
  for (const unit of units) {
    if (unit.attach && out.length) out[out.length - 1] = [...out[out.length - 1], ...unit.phones];
    else out.push([...unit.phones]);
  }
  return out.filter((group) => group.length);
}
