import { type Phone, type Phones, VOWEL_SET } from "./dizione-symbols.ts";

export type Lookup = (spelling: string) => Phones | null;
type Prefix = readonly [spelling: string, forms: readonly [plain: Phones, stressed: Phones]];

const SHORT_STEM = /(?:^|[^aeiou])[aeiou](?:[bcdfgklmnprstvz]|th)$/;
const SIBILANT: ReadonlySet<string> = new Set(["s", "z", "ʃ", "ʒ", "tʃ", "dʒ"]);
const VOICELESS: ReadonlySet<string> = new Set(["p", "t", "k", "f", "θ", "ʔ"]);
const SPLIT: ReadonlyMap<string, string> = new Map([
  ["ɑːɹ", "ɑː"],
  ["ɔːɹ", "ɔː"],
  ["oːɹ", "oː"],
  ["ɪɹ", "ɪ"],
  ["ɛɹ", "ɛ"],
]);
const RHOTIC: ReadonlySet<string> = new Set(["ɚ", "ɜː", "aɪɚ", "ʊɹ"]);
const CONSONANT_LETTERS = "bcdfghjklmnpqrstvwxz";

const plain = (...phones: string[]): Phones => phones.map((phone) => [phone, 0] as const);

const ENDINGS: readonly (readonly [string, Phones])[] = [
  ["fully", plain("f", "əl", "i")],
  ["lessly", plain("l", "ə", "s", "l", "i")],
  ["ness", plain("n", "ə", "s")],
  ["less", plain("l", "ə", "s")],
  ["ments", plain("m", "ə", "n", "t", "s")],
  ["ment", plain("m", "ə", "n", "t")],
  ["ful", plain("f", "əl")],
  ["ship", [["ʃ", 0], ["ɪ", 2], ["p", 0]]],
  ["hood", [["h", 0], ["ʊ", 2], ["d", 0]]],
  ["like", [["l", 0], ["aɪ", 2], ["k", 0]]],
  ["dom", plain("d", "ə", "m")],
  ["ish", plain("ɪ", "ʃ")],
  ["able", plain("ə", "b", "əl")],
  ["ism", plain("ɪ", "z", "ə", "m")],
  ["ist", plain("ɪ", "s", "t")],
  ["wards", plain("w", "ɚ", "d", "z")],
  ["ward", plain("w", "ɚ", "d")],
  ["age", plain("ɪ", "dʒ")],
  ["ers", plain("ɚ", "z")],
  ["er", plain("ɚ")],
  ["est", plain("ɪ", "s", "t")],
  ["y", plain("i")],
];

const both = (phones: Phones): readonly [Phones, Phones] => [phones, phones];

const PREFIXES: readonly Prefix[] = [
  ["under", both([["ʌ", 2], ["n", 0], ["d", 0], ["ɚ", 0]])],
  ["over", both([["oʊ", 2], ["v", 0], ["ɚ", 0]])],
  ["anti", both([["æ", 2], ["n", 0], ["t", 0], ["i", 0]])],
  ["semi", both([["s", 0], ["ɛ", 2], ["m", 0], ["i", 0]])],
  ["non", both([["n", 0], ["ɑː", 2], ["n", 0]])],
  ["out", both([["aʊ", 2], ["t", 0]])],
  ["dis", [plain("d", "ɪ", "s"), [["d", 0], ["ɪ", 2], ["s", 0]]]],
  ["mis", [plain("m", "ɪ", "s"), [["m", 0], ["ɪ", 2], ["s", 0]]]],
  ["un", [plain("ʌ", "n"), [["ʌ", 2], ["n", 0]]]],
  ["in", [plain("ɪ", "n"), [["ɪ", 2], ["n", 0]]]],
  ["re", [plain("ɹ", "ᵻ"), [["ɹ", 0], ["iː", 2]]]],
  ["pre", both([["p", 0], ["ɹ", 0], ["iː", 2]])],
];

const BRITISH: readonly (readonly [string, string])[] = [
  ["isation", "ization"],
  ["ising", "izing"],
  ["ised", "ized"],
  ["ises", "izes"],
  ["ise", "ize"],
  ["yse", "yze"],
  ["our", "or"],
  ["ourable", "orable"],
  ["ours", "ors"],
  ["oured", "ored"],
  ["ouring", "oring"],
  ["tre", "ter"],
  ["tres", "ters"],
  ["bre", "ber"],
  ["ence", "ense"],
  ["ogue", "og"],
  ["mme", "m"],
  ["lled", "led"],
  ["lling", "ling"],
  ["ller", "ler"],
  ["oul", "ol"],
  ["ae", "e"],
  ["enqui", "inqui"],
];

export function isFound(phones: Phones | null | undefined): phones is Phones {
  return phones !== null && phones !== undefined && phones.length > 0;
}

function lastPhone(phones: Phones): string {
  return phones[phones.length - 1][0];
}

function isConsonantLetter(letter: string | undefined): boolean {
  return letter !== undefined && letter.length === 1 && CONSONANT_LETTERS.includes(letter);
}

function endsWithAny(text: string, endings: readonly string[]): boolean {
  return endings.some((ending) => text.endsWith(ending));
}

export function join(stem: Phones, ending: Phones): Phones {
  const out: Phone[] = [...stem];
  if (!out.length || !ending.length) return [...out, ...ending];
  const [last, stress] = out[out.length - 1];
  const [first, firstStress] = ending[0];
  if (VOWEL_SET.has(first)) {
    if (SPLIT.has(last)) {
      out.splice(-1, 1, [SPLIT.get(last)!, stress], ["ɹ", 0]);
    } else if (RHOTIC.has(last)) {
      out.push(["ɹ", 0]);
    } else if (
      last === "t" && out.length > 1 &&
      (VOWEL_SET.has(out[out.length - 2][0]) || out[out.length - 2][0] === "ɹ") && !firstStress &&
      !(first === "ə" && ending.length > 1 && ending[1][0] === "n")
    ) {
      out[out.length - 1] = ["ɾ", 0];
    } else if (last === "i") {
      out[out.length - 1] = first !== "ɪ" ? ["ɪ", stress] : ["i", stress];
    }
  } else if (last === "i" && ["n", "l", "f", "m"].includes(first)) {
    out[out.length - 1] = ["ɪ", stress];
  } else if (last === "n" && (first === "k" || first === "ɡ")) {
    out[out.length - 1] = ["ŋ", 0];
  }
  return [...out, ...ending];
}

export function plural(stem: Phones): Phones {
  const last = lastPhone(stem);
  return join(
    stem,
    SIBILANT.has(last) ? plain("ᵻ", "z") : VOICELESS.has(last) ? plain("s") : plain("z"),
  );
}

export function past(stem: Phones): Phones {
  const last = lastPhone(stem);
  if (last === "t" || last === "d" || last === "ɾ") return join(stem, plain("ᵻ", "d"));
  return join(
    stem,
    VOICELESS.has(last) || ["s", "ʃ", "tʃ"].includes(last) ? plain("t") : plain("d"),
  );
}

export function adverb(stem: Phones): Phones {
  const last = lastPhone(stem);
  return join(stem, last === "əl" || last === "l" ? plain("i") : plain("l", "i"));
}

function stems(body: string): string[] {
  const out = [body];
  if (body.length > 2 && body.at(-1) === body.at(-2) && isConsonantLetter(body.at(-1))) {
    out.push(body.slice(0, -1));
  }
  if (body && (isConsonantLetter(body.at(-1)) || body.at(-1) === "u")) {
    const single = SHORT_STEM.test(body);
    out.splice(single ? 0 : out.length, 0, body + "e");
  }
  if (body.endsWith("i") && body.length > 2) out.push(body.slice(0, -1) + "y");
  return out;
}

function secondary(phones: Phones): Phones {
  return phones.map(([phone, stress]) => [phone, stress === 1 ? 2 : stress] as const);
}

export function compound(first: Phones, second: Phones): Phones {
  return join(first, secondary(second));
}

export function derive(
  word: string,
  lookup: Lookup,
  part: Lookup = lookup,
  depth = 0,
): Phones | null {
  const stem = (spelling: string): Phones | null => {
    if (spelling.length < 2) return null;
    const found = lookup(spelling);
    if (isFound(found)) return found;
    return depth < 2 ? derive(spelling, lookup, part, depth + 1) : null;
  };

  const first = (candidates: readonly string[], build: (found: Phones) => Phones | null) => {
    for (const spelling of candidates) {
      const found = stem(spelling);
      if (isFound(found)) return build(found);
    }
    return null;
  };

  if (word.endsWith("'s")) return first([word.slice(0, -2)], plural);
  if (word.endsWith("s'")) return first([word.slice(0, -1)], (found) => found);
  if (word.endsWith("ies") && word.length > 4) {
    const found = first([word.slice(0, -3) + "y"], plural);
    if (isFound(found)) return found;
  }
  if (word.endsWith("ves") && word.length > 4) {
    const body = word.slice(0, -3);
    const found = first(
      [body + "f", body + "fe"],
      (f) => lastPhone(f) === "f" ? join([...f.slice(0, -1), ["v", 0]], plain("z")) : null,
    );
    if (isFound(found)) return found;
  }
  if (word.endsWith("es") && word.length > 3) {
    const found = first("sxzh".includes(word.at(-3)!) ? [word.slice(0, -2)] : [], plural);
    if (isFound(found)) return found;
  }
  if (word.endsWith("s") && !endsWithAny(word, ["ss", "us", "is"]) && word.length > 3) {
    const found = first([word.slice(0, -1)], plural);
    if (isFound(found)) return found;
  }
  if (word.endsWith("ied") && word.length > 4) {
    const found = first([word.slice(0, -3) + "y"], past);
    if (isFound(found)) return found;
  }
  if (word.endsWith("ed") && word.length > 3) {
    const found = first(stems(word.slice(0, -2)), past);
    if (isFound(found)) return found;
  }
  if (word.endsWith("ing") && word.length > 4) {
    const found = first(stems(word.slice(0, -3)), (f) => join(f, plain("ɪ", "ŋ")));
    if (isFound(found)) return found;
  }
  if (word.endsWith("ily") && word.length > 4) {
    const found = first([word.slice(0, -3) + "y"], adverb);
    if (isFound(found)) return found;
  }
  if (word.endsWith("ly") && word.length > 3) {
    const found = first(
      word.endsWith("bly") || word.endsWith("ply")
        ? [word.slice(0, -2), word.slice(0, -2) + "le", word.slice(0, -1) + "e"]
        : [word.slice(0, -2)],
      adverb,
    );
    if (isFound(found)) return found;
  }
  for (const [spelling, phones] of ENDINGS) {
    if (!word.endsWith(spelling) || word.length - spelling.length <= 2) continue;
    const body = word.slice(0, -spelling.length);
    if (spelling === "y" && !isConsonantLetter(body.at(-1))) continue;
    const vowelFirst = VOWEL_SET.has(phones[0][0]);
    const candidates = vowelFirst
      ? stems(body)
      : body.endsWith("i")
      ? [body.slice(0, -1) + "y", body]
      : [body];
    const found = first(candidates, (f) => join(f, phones));
    if (isFound(found)) return found;
  }
  for (const [spelling, [plainForm, stressedForm]] of PREFIXES) {
    if (!word.startsWith(spelling) || word.length - spelling.length <= 2) continue;
    const found = stem(word.slice(spelling.length));
    if (isFound(found)) {
      const vowels = found.filter(([phone]) => VOWEL_SET.has(phone)).map(([, stress]) => stress);
      return join(vowels.length && vowels[0] === 1 ? plainForm : stressedForm, found);
    }
  }
  for (const [old, replacement] of BRITISH) {
    if (!word.includes(old)) continue;
    const found = stem(word.replace(old, replacement));
    if (isFound(found)) return found;
  }
  if (depth === 0) {
    const tail = (spelling: string): Phones | null => {
      const found = part(spelling);
      if (found !== null) return found;
      if (
        spelling.endsWith("s") && !endsWithAny(spelling, ["ss", "us", "is"]) && spelling.length > 3
      ) {
        const single = part(spelling.slice(0, -1));
        if (!isFound(single)) return single;
        const own = lookup(spelling);
        return isFound(own) ? own : plural(single);
      }
      return null;
    };
    let best: { score: number; left: Phones; right: Phones } | null = null;
    for (let cut = 4; cut < word.length - 3; cut++) {
      const left = part(word.slice(0, cut));
      const right = tail(word.slice(cut));
      if (isFound(left) && isFound(right)) {
        const score = Math.min(cut, word.length - cut);
        if (best === null || score > best.score) best = { score, left, right };
      }
    }
    if (best) return compound(best.left, best.right);
  }
  return null;
}
