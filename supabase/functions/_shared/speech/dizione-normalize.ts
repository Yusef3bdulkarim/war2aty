import {
  CAPITAL_WORDS,
  DizioneFigures,
  END,
  identifier,
  MONTH_NUMBER,
  SENTENCE_STARTERS,
  shortNumber,
  SPELL,
  spelled,
  sub,
  words,
} from "./dizione-figures.ts";
import {
  cardinal,
  digits,
  numberWords,
  ONES,
  ordinal,
  pairs,
  TENS,
  year,
} from "./dizione-number-words.ts";
import { type Phones, PUNCTUATION } from "./dizione-symbols.ts";
import { ABBREVIATIONS, CHAT, REPLIES } from "./dizione-tables.ts";
import {
  isPythonAlnum,
  isPythonAlpha,
  isPythonDigit,
  isPythonLower,
  isPythonUpper,
  PYTHON_WHITESPACE,
  pythonStrip,
} from "./python-text.ts";

export type DizioneWord = {
  readonly kind: "word";
  readonly text: string;
  readonly attach: boolean;
  readonly raw: string;
  readonly spell: boolean;
  readonly phones: Phones | null;
};
export type DizionePunct = { readonly kind: "punct"; readonly mark: string };
export type DizioneToken = DizioneWord | DizionePunct;

const NUMBER_WORDS: ReadonlySet<string> = new Set([...ONES, ...TENS, "hundred"]);
const INITIALISMS = words(
  "US IT AI ID UN EU UK LA AD BC AM PM OS PE PA MA LED SAT RIP ER RAF SAS UPS",
);
const PAGE_LIKE = words("p pp fig vol ch sec");
const CAPITAL_PAIRS = words("OK OH HI YO UH UM AH HA OW OX EH OI HM MM SH EX");
const SOUNDS = words("sh shh ss zz hm hmm mm tsk psst pfft hmph psh pssh");
const YEAR_CONTEXT = words(
  "in since by from until till before after during around circa of year early late mid summer winter " +
    "spring fall autumn class",
);
const CARDINAL_AFTER = words(
  "war chapter part book volume act scene section phase type class level stage title article " +
    "appendix world",
);
const LABELLED = words(
  "plan vitamin grade type option class section part team group exhibit appendix point model series " +
    "hepatitis level",
);
const ROMAN: ReadonlyMap<string, number> = new Map([
  ["II", 2],
  ["III", 3],
  ["IV", 4],
  ["VI", 6],
  ["VII", 7],
  ["VIII", 8],
  ["IX", 9],
  ["XI", 11],
  ["XII", 12],
  ["XIII", 13],
  ["XIV", 14],
  ["XV", 15],
  ["XVI", 16],
  ["XVII", 17],
  ["XVIII", 18],
  ["XIX", 19],
  ["XX", 20],
  ["XXI", 21],
  ["XXII", 22],
  ["XXIII", 23],
  ["XXIV", 24],
  ["XXV", 25],
]);
const LEADING_APOSTROPHE: ReadonlySet<string> = new Set([
  "'em",
  "'tis",
  "'twas",
  "'til",
  "'cause",
  "'bout",
  "'round",
  "'n",
]);
const NUMBERED = words(
  "ref reference serial account order invoice tracking part model phone tel fax id room flight case " +
    "ticket policy licence license booking customer vat tax reg registration",
);
const REFERENCE_LIMITS: ReadonlyMap<string | null, number> = new Map([
  ["phone", 3],
  ["pin", 3],
  ["strong", 4],
  ["enter", 4],
  ["weak", 5],
]);
const ALSO_WORDS = ["mar", "sun", "sat", "jan", "dec", "max", "min", "est", "no"];
const HISS_SPELLINGS = ["Ss", "ss", "Zz", "zz"];

const SPACE = new RegExp(`^[${PYTHON_WHITESPACE}]$`, "u");
const TI = /(?<=\d) Ti\b/g;
const ABBREVIATION = /\b([A-Za-z]{1,6})\b(\.?)(?![A-Za-z'’])/g;
const GLUED = /(?<![\w'.])(?=[A-Za-z0-9]*[A-Za-z])(?=[A-Za-z0-9]*\d)[A-Za-z0-9]+(?![\w']|\.\d)/g;
const NUMBER = /(?<![\w.])\d{1,3}(?:,\d{3})+(?:\.\d+)?|\d+(?:\.\d+)?|(?<![\w.])\.\d+/g;
const TOKEN = new RegExp(
  `${SPELL}([A-Za-z ]+)${END}|('?[A-Za-z]+(?:'[A-Za-z]+)*)|(\\d+)|(-)|(\\S)`,
  "g",
);
const CAMEL_CAPITALS = /^[a-z]+(?:[A-Z][a-z]+)*[A-Z]{2,}(?:'s)?$/;
const WORD_PARTS = /[A-Z]?[a-z']+|[A-Z]+(?![a-z])/g;
const HISS_AFTER = /^[.!?…,;:—"')]*(?:\s|$)/;
const REPLY_AFTER = /^(?:[.?…,;—]*["']?(?:\s|$)|!+["']?\s*$)/;

function word(text: string, fields: Partial<Omit<DizioneWord, "kind" | "text">> = {}): DizioneWord {
  return { kind: "word", text, attach: false, raw: "", spell: false, phones: null, ...fields };
}

function punct(mark: string): DizionePunct {
  return { kind: "punct", mark };
}

function isSpace(char: string): boolean {
  return SPACE.test(char);
}

function isAlphaText(text: string): boolean {
  return text.length > 0 && [...text].every(isPythonAlpha);
}

function splitWords(text: string): string[] {
  return text.split(/\s+/).filter(Boolean);
}

function matchEnd(match: RegExpExecArray): number {
  return match.index + match[0].length;
}

function unstretched(word: string): string[] {
  if (!/(.)\1\1/.test(word)) return [];
  const cut = (doubleInside: boolean, doubleFinal: boolean) =>
    word.replace(/(.)\1{2,}/g, (whole: string, char: string, offset: number) => {
      const final = offset + whole.length === word.length;
      return char.repeat((final ? doubleFinal : doubleInside) ? 2 : 1);
    });
  const liked = /([lfsz])\1\1+$/.test(word) || new Set(word).size === 1 && word[0] === "m" ||
    word.replace(/(.)\1{2,}$/, "$1") === "to";
  return [...new Set([cut(true, liked), cut(true, !liked), cut(false, liked), cut(false, !liked)])];
}

function chatWords(chat: string, raw: string): DizioneWord[] {
  if (chat === "-") return [];
  return splitWords(chat).map((part) =>
    part.startsWith("*")
      ? word(part.slice(1).toLowerCase(), { raw, spell: true })
      : word(part.toLowerCase(), { raw: part })
  );
}

function isQuoteOrBracket(token: DizioneToken): boolean {
  return token.kind === "punct" && "\"'()".includes(token.mark);
}

function standsAsReply(out: readonly DizioneToken[], place: number): boolean {
  const marks: string[] = [];
  for (const step of [-1, 1]) {
    let index = place + step;
    while (index >= 0 && index < out.length && isQuoteOrBracket(out[index])) index += step;
    if (index < 0 || index >= out.length) {
      marks.push("");
      continue;
    }
    const token = out[index];
    if (token.kind === "word") return false;
    marks.push(token.mark);
    const beyond = out[index + step];
    if (
      token.mark === "," && beyond?.kind === "word" && beyond.text.length === 1 &&
      beyond.text !== "i"
    ) {
      return false;
    }
  }
  return !(marks[0] === "," && marks[1] === ",");
}

export class DizioneNormalizer {
  readonly #figures: DizioneFigures;

  constructor(private readonly isWord: (word: string) => boolean) {
    this.#figures = new DizioneFigures(isWord);
  }

  rewrite(text: string): string {
    text = text.replaceAll("'n'", " 'n ");
    if (/\d/.test(text)) text = this.#figures.figures(text);
    return this.#signs(text);
  }

  tokens(text: string): DizioneToken[] {
    text = this.rewrite(text);
    const runs = text.match(/[A-Za-z]{2,}/g) ?? [];
    const allCaps = runs.length >= 3 && runs.filter(isPythonUpper).length >= 0.6 * runs.length;
    const out: DizioneToken[] = [];
    let attach = false;
    let previous = "";
    let fresh = true;
    const hisses: number[] = [];
    const replies: number[] = [];
    for (const match of text.matchAll(TOKEN)) {
      const [, spelledLetters, written, number, hyphen, other] = match;
      const end = matchEnd(match);
      const rest = text.slice(end);
      const before = match.index ? text[match.index - 1] : " ";
      if (hyphen) {
        attach = out.at(-1)?.kind === "word" && !isSpace(before) && end < text.length &&
          isPythonAlnum(text[end]);
        continue;
      }
      let added: DizioneWord[] = [];
      if (spelledLetters !== undefined) {
        added = [
          word(spelledLetters.replaceAll(" ", "").toLowerCase(), {
            raw: spelledLetters,
            spell: true,
          }),
        ];
      } else if (written !== undefined) {
        let current = written;
        if (current.startsWith("'") && !LEADING_APOSTROPHE.has(current.toLowerCase())) {
          out.push(punct("'"));
          current = current.slice(1);
        } else if (current.startsWith("'") && !this.isWord(current.toLowerCase())) {
          current = current.slice(1);
        }
        added = this.#wordTokens(current, allCaps, previous, /^\s*[A-Za-z]/.test(rest), fresh);
        previous = current;
        if (
          HISS_SPELLINGS.includes(current) && added.length === 1 &&
          (isSpace(before) || "\"'(".includes(before)) && HISS_AFTER.test(rest)
        ) {
          hisses.push(out.length);
        }
        if (
          REPLIES.has(current.toLowerCase()) && (current.length > 1 || isPythonLower(current)) &&
          added.length === 1 && (isSpace(before) || "\"'".includes(before)) &&
          REPLY_AFTER.test(rest)
        ) {
          replies.push(out.length);
        }
      } else if (number !== undefined) {
        added = splitWords(numberWords(number)).map((part) => word(part, { raw: number }));
      } else if (PUNCTUATION.has(other)) {
        if (
          !(other === "'" && isPythonAlnum(before) && end < text.length && isPythonAlnum(text[end]))
        ) {
          out.push(punct(other));
        }
        if (".!?;…".includes(other)) fresh = true;
        attach = false;
        continue;
      }
      if (added.length && attach) added[0] = { ...added[0], attach: true };
      out.push(...added);
      attach = false;
      fresh = fresh && !added.length;
    }
    for (const place of hisses) this.#markHiss(out, place);
    for (const place of replies.reverse()) {
      if (!standsAsReply(out, place)) continue;
      const raw = (out[place] as DizioneWord).raw;
      out.splice(place, 1, ...chatWords(CHAT.get(raw.toLowerCase())!, raw));
    }
    return out;
  }

  #markHiss(out: DizioneToken[], place: number): void {
    const joined = (token: DizioneToken) => token.kind === "word" || isQuoteOrBracket(token);
    let first = place;
    let last = place + 1;
    while (first && joined(out[first - 1])) first--;
    while (last < out.length && joined(out[last])) last++;
    const sounds = out.slice(first, last).every((token) =>
      token.kind !== "word" || SOUNDS.has(token.text) ||
      (token.phones !== null && new Set(token.text).size === 1)
    );
    if (!sounds) return;
    const hiss = out[place] as DizioneWord;
    out[place] = { ...hiss, phones: [[hiss.text[0], 0]] };
  }

  #signs(text: string): string {
    text = text.replace(TI, ` ${spelled("TI")}`);
    text = sub(text, ABBREVIATION, (match) => this.#abbreviation(match, text));
    if (/\d/.test(text)) {
      text = sub(text, GLUED, (match) => this.#glued(match));
      text = sub(text, NUMBER, (match) => this.#number(match, text));
    }
    return text;
  }

  #abbreviation(match: RegExpExecArray, text: string): string {
    const [whole, token, stop] = match;
    const key = token.toLowerCase();
    const following = text.slice(matchEnd(match));
    const nextWord = /^\s*([A-Za-z]+|\d)/.exec(following);
    const capitalNext = nextWord !== null && isPythonUpper(nextWord[1][0]);
    const capitalBefore = /[A-Z][a-z]+\s+$/.test(text.slice(0, match.index));
    if ((key === "st" || key === "dr") && isPythonUpper(token[0])) {
      if (capitalNext && (stop || key === "dr" || !capitalBefore)) {
        return key === "st" ? " saint " : " doctor ";
      }
      if (capitalBefore && stop) {
        return (key === "st" ? " street" : " drive") + (pythonStrip(following) ? " " : " .");
      }
      return whole;
    }
    const entry = ABBREVIATIONS.get(key);
    if (!entry) return whole;
    const [when, spoken] = entry;
    const numberNext = nextWord !== null &&
      (isPythonDigit(nextWord[1]) ||
        (PAGE_LIKE.has(key) && NUMBER_WORDS.has(nextWord[1].toLowerCase())));
    if (when === "title") {
      if (!(isPythonUpper(token[0]) && (capitalNext || stop))) return whole;
    } else if (when === "number") {
      const previous = /([A-Za-z]+)\.?\s+$/.exec(text.slice(0, match.index));
      const numbered = key === "no" && previous !== null && NUMBERED.has(previous[1].toLowerCase());
      if (!(stop && (numberNext || numbered))) return whole;
    } else if (!stop || (when === "small" && isPythonUpper(token))) {
      return whole;
    } else if (ALSO_WORDS.includes(key) && !isPythonUpper(token[0]) && !numberNext) {
      const smallNext = nextWord !== null && isPythonLower(nextWord[1][0]);
      if (!(["max", "min", "est"].includes(key) && smallNext)) return whole;
    }
    const said = key === "est" && !numberNext ? "estimated" : spoken;
    const endsSentence = when !== "title" &&
      (!pythonStrip(following) ||
        (capitalNext && SENTENCE_STARTERS.has(nextWord![1].toLowerCase())));
    return ` ${said}${endsSentence ? " ." : ""} `;
  }

  #readsAsWord(letters: string): boolean {
    const lower = letters.toLowerCase();
    if (lower.length < 3 || !this.isWord(lower)) return false;
    return lower.length > 3 ||
      ["s", "es", "ed", "ing"].some((ending) => this.isWord(lower + ending));
  }

  #glued(match: RegExpExecArray): string {
    const out = (match[0].match(/[A-Za-z]+|\d+/g) ?? []).map((run) => {
      if (/^\d+$/.test(run)) return shortNumber(run) ? cardinal(BigInt(run)) : digits(run);
      if (
        run.length === 1 || ((isPythonUpper(run) || run.length <= 3) && !this.#readsAsWord(run))
      ) {
        return spelled(run);
      }
      return run;
    });
    return " " + out.join(" ") + " ";
  }

  #number(match: RegExpExecArray, text: string): string {
    const value = match[0];
    const plain = value.replaceAll(",", "");
    const end = matchEnd(match);
    const whole = !plain.includes(".") && !value.includes(",");
    if (whole && !plain.startsWith("0") && plain.length > 2) {
      const kind = identifier(text, match.index);
      const limit = REFERENCE_LIMITS.get(kind) ?? 7;
      const enteredYear = kind === "enter" && plain.length === 4 && Number(plain) >= 1900 &&
        Number(plain) <= 2099;
      const counted = (kind === null || kind === "phone" || kind === "weak") &&
        this.#figures.counted(text, end);
      if (
        plain.length >= limit && !(kind === null && plain.endsWith("000")) && !enteredYear &&
        !counted
      ) {
        return ` ${digits(plain, kind === "phone" ? "oh" : "zero")} `;
      }
    }
    if (whole && plain.length === 4 && !plain.startsWith("0")) {
      const number = Number(plain);
      const before = text.slice(0, match.index).slice(-24).match(/[A-Za-z]+/g) ?? [];
      const after = /^\s*([A-Za-z]+)/.exec(text.slice(end));
      const counted = after !== null &&
        /(?:[^s]s|people|men|women|children|feet|miles)$/.test(after[1].toLowerCase());
      const last = before.at(-1)?.toLowerCase();
      const dated = last !== undefined &&
        (YEAR_CONTEXT.has(last) || MONTH_NUMBER.has(last.slice(0, 3)));
      const model = /(?<![A-Za-z])([A-Z]{2,5}) $/.exec(text.slice(0, match.index));
      if (model && !CAPITAL_WORDS.has(model[1]) && !counted) return ` ${pairs(number)} `;
      if (
        (number >= 1100 && number <= 1999) ||
        (number >= 2000 && number <= 2099 && (dated || !counted)) ||
        (number > 1000 && number < 1100 && dated && !counted)
      ) {
        return ` ${year(number)} `;
      }
    }
    return ` ${numberWords(value)} `;
  }

  #wordTokens(
    raw: string,
    allCaps: boolean,
    previous: string,
    following: boolean,
    fresh: boolean,
  ): DizioneWord[] {
    const lower = raw.toLowerCase();
    const chat = CHAT.get(lower);
    const name = isPythonUpper(raw.slice(0, 1)) && isPythonLower(raw.slice(1)) && !fresh;
    if (
      chat !== undefined && (raw.length > 1 || isPythonLower(raw)) && !REPLIES.has(lower) && !name
    ) {
      return chatWords(chat, raw);
    }
    const [roman, owner] = raw.endsWith("'s") ? [raw.slice(0, -2), "'s"] : [raw, ""];
    const romanNumber = ROMAN.get(roman);
    const capitalBefore = previous !== "" && isPythonUpper(previous[0]);
    if (romanNumber !== undefined && capitalBefore) {
      const spoken = CARDINAL_AFTER.has(previous.toLowerCase())
        ? cardinal(romanNumber)
        : "the " + ordinal(romanNumber);
      return splitWords(spoken + owner).map((part) => word(part, { raw }));
    }
    if (
      raw === "I" && capitalBefore && CARDINAL_AFTER.has(previous.toLowerCase()) &&
      previous.toLowerCase() !== "world"
    ) {
      return [word("one", { raw })];
    }
    const letters = raw.replaceAll("'", "");
    const possessive = lower.endsWith("'s");
    const stem = possessive ? raw.slice(0, -2) : raw;
    if (stem.length === 1 && isAlphaText(stem)) {
      const label = stem === "A" && previous !== "" &&
        (!following || (!fresh && LABELLED.has(previous.toLowerCase())));
      if (["a", "A", "I", "i"].includes(stem) && !possessive && !label) {
        return [word(stem.toLowerCase(), { raw })];
      }
      return [word(lower, { raw, spell: true })];
    }
    if (
      stem.length > 2 && "SsZz".includes(stem[0]) && new Set(lower).size === 1 &&
      (allCaps || !isPythonUpper(stem))
    ) {
      return [word(lower, { raw, phones: [[lower[0], 0]] })];
    }
    if (
      isPythonUpper(stem) && isAlphaText(stem) && stem.length >= 2 && stem.length <= 5 &&
      (!allCaps || !this.isWord(stem.toLowerCase()))
    ) {
      if (
        INITIALISMS.has(stem) || !this.isWord(stem.toLowerCase()) ||
        (stem.length === 2 && !CAPITAL_WORDS.has(stem) && !CAPITAL_PAIRS.has(stem))
      ) {
        return [word(lower, { raw, spell: true })];
      }
    }
    if (!isAlphaText(letters)) return [];
    const capitals = CAMEL_CAPITALS.test(raw);
    if (capitals || !this.isWord(lower)) {
      for (const candidate of capitals ? [] : unstretched(lower)) {
        if (this.isWord(candidate)) return [word(candidate, { raw })];
      }
      const parts = raw.match(WORD_PARTS) ?? [];
      if (parts.length > 1 && parts.join("") === raw) return this.#parts(parts, capitals);
    }
    return [word(lower, { raw })];
  }

  #parts(parts: string[], capitals: boolean): DizioneWord[] {
    const out: DizioneWord[] = [];
    for (const part of parts) {
      const named = capitals && isPythonUpper(part) ? INITIALISMS.has(part) : false;
      const isSpelled = part.length === 1 || named ||
        (isPythonUpper(part) && !this.isWord(part.toLowerCase()));
      const last = out.at(-1);
      if (capitals && last?.spell && (isSpelled || part === "'s")) {
        out[out.length - 1] = {
          ...last,
          text: last.text + part.toLowerCase(),
          raw: last.raw + part,
        };
      } else {
        out.push(word(part.toLowerCase(), { attach: out.length > 0, raw: part, spell: isSpelled }));
      }
    }
    return out;
  }
}
