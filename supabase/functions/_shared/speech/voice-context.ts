import type { Unit } from "./analyse.ts";
import { REL } from "./gender-tables.ts";
import {
  type Addressee,
  dativeLiHost,
  isKSuffix,
  kGenderWritten,
  plan,
  pronPerson,
  Target,
  verbPerson,
  wordSenses,
} from "./gender.ts";
import { senses, type SenseUnit } from "./homographs.ts";
import { type Feature, type Lexicon, NOUN, NPOSS } from "./lexicon.ts";
import { bare } from "./read-numbers.ts";
import { isAdjective, PARTNERS } from "./sandhi.ts";
import { NOUN_BEFORE, POSS_AFTER, POSS_BEFORE } from "./voice-tables.ts";

export type ContextUnit = Pick<Unit, "text" | "fixed" | "ipa" | "liHost" | "nounOf">;

export type ReadingJob = {
  unit: ContextUnit;
  word: string;
  target: Target;
  asks: "lexeme" | "form" | "person";
  mnemonic: string | null;
  feminineK: boolean;
  kDone: boolean;
};

const MALIK_WORDS = new Set(["مالك", "ومالك", "فمالك", "مالكش"]);
const MALIK_IPA = /maːlik(ʃ?)$/;
const FEMININE_LI = /[uiaɑ]ːli$/;
const FEMININE_K_ENDING = /(?:ki|ik)$/;
const TA_ENDING = /[ةه]$/;
const LOOK_BACK = 3;
const MASCULINE_K = "ك" + String.fromCodePoint(0x64E);
const FEMININE_K = "ك" + String.fromCodePoint(0x650);

class Sentence {
  readonly units: ContextUnit[] = [];
  readonly seq: SenseUnit[] = [];
  readonly sensed = new Set<number>();

  constructor(clauses: readonly (readonly ContextUnit[])[]) {
    clauses.forEach((clause, index) => {
      for (const unit of clause) {
        const isOneWord = !unit.fixed && unit.ipa.length === 1;
        this.seq.push([bare(unit.text), unit.text, isOneWord ? unit.ipa[0] : null, index]);
        this.units.push(unit);
      }
    });
  }

  say(k: number, ipa: string): void {
    const [word, text, , clause] = this.seq[k];
    this.units[k].ipa = [ipa];
    this.seq[k] = [word, text, ipa, clause];
  }

  wordBeside(k: number, offset: number): string | null {
    const beside = this.seq[k + offset];
    return beside?.[3] === this.seq[k][3] ? beside[0] : null;
  }
}

function applySenses(sentence: Sentence, lex: Lexicon): void {
  for (const [k, ipa] of wordSenses(sentence.seq)) sentence.say(k, ipa);
  for (const [k, ipa] of senses(sentence.seq, lex)) {
    sentence.say(k, ipa);
    sentence.sensed.add(k);
  }
}

function readMalik(sentence: Sentence): void {
  sentence.seq.forEach(([word, , ipa], k) => {
    if (!ipa || !MALIK_WORDS.has(word) || !MALIK_IPA.test(ipa)) return;
    if (sentence.wordBeside(k, 1)?.startsWith("ال")) return;
    sentence.say(k, ipa.replace(MALIK_IPA, "maːlak$1"));
  });
}

function markDativeLi({ units, seq }: Sentence, lex: Lexicon): void {
  if (seq.filter(([, , ipa]) => ipa).length < 2) return;
  seq.forEach(([word, , ipa], k) => {
    if (ipa && dativeLiHost(word, lex) && FEMININE_LI.test(ipa)) {
      units[k].liHost = word.slice(0, -1);
    }
  });
}

function markNouns(sentence: Sentence, lex: Lexicon): void {
  sentence.seq.forEach(([word, , ipa], k) => {
    if (!ipa || sentence.sensed.has(k)) return;
    if (!NOUN_BEFORE.has(sentence.wordBeside(k, -1) ?? "")) return;
    const kind = lex.defaultKind(word);
    if (kind?.[0] === "perf" && kind[1] === "3ms" && word.length >= 3) {
      sentence.units[k].nounOf = "ال" + word;
    }
  });
}

function isFeminineAdjective(word: string, lex: Lexicon): boolean {
  return TA_ENDING.test(word) && !word.startsWith("ال") && isAdjective(word, lex) &&
    !verbPerson(word, lex) && !(lex.tag(word) & (NOUN | NPOSS)) &&
    !PARTNERS.has(word) && word !== "حاجة";
}

function rulesOutVerb(sentence: Sentence, k: number, lex: Lexicon): boolean {
  const previous = sentence.wordBeside(k, -1) ?? "";
  const next = sentence.wordBeside(k, 1) ?? "";
  if (pronPerson(previous)) return false;
  for (let back = 1; back <= LOOK_BACK; back++) {
    if (REL.has(sentence.wordBeside(k, -back) ?? "")) return false;
  }
  return POSS_BEFORE.has(previous) || POSS_AFTER.has(next) || isFeminineAdjective(next, lex);
}

function possessedNoun(
  sentence: Sentence,
  k: number,
  addressee: Addressee,
  lex: Lexicon,
): string | null {
  const [word] = sentence.seq[k];
  const kind = lex.defaultKind(word);
  if (kind?.[0] !== "perf" || kind[1] === "2fs") return null;
  const nouns = lex.formRows(word).filter(([, features]) =>
    features.some((f) => f.clitics.some((c) => c.startsWith("poss.")))
  );
  if (!nouns.length || !rulesOutVerb(sentence, k, lex)) return null;
  if (!word.endsWith("ك")) return nouns[0][0];
  const owner = addressee === "f" ? "poss.2fs" : "poss.2ms";
  const owned = nouns.find(([, features]) => features.some((f) => f.clitics.includes(owner)));
  return owned?.[0] ?? null;
}

function rowWith(word: string, lex: Lexicon, holds: (f: Feature) => boolean): string | null {
  return lex.formRows(word).find(([, features]) => features.some(holds))?.[0] ?? null;
}

function imperative(word: string, person: "fs" | "ms", lex: Lexicon): string | null {
  return lex.alternativeForm(word, "imp", [person]) ??
    (lex.shaddaOnly.has(word)
      ? rowWith(word, lex, (f) => f.tense === "imp" && f.person === person)
      : null);
}

function formReading(
  word: string,
  form: string,
  addressee: Addressee,
  lex: Lexicon,
): string | null {
  if (form === "perf") {
    return rowWith(
      word,
      lex,
      (f) => f.tense === "perf" && f.person === "3ms" && !f.clitics.length,
    );
  }
  if (form !== "imp") return lex.alternativeForm(word, "impf", ["1s"]);
  return (addressee === "f" ? imperative(word, "fs", lex) : null) ?? imperative(word, "ms", lex);
}

function asksFeminineK(word: string, text: string, addressee: Addressee, lex: Lexicon): boolean {
  const isFeminine = text.endsWith(FEMININE_K) ||
    addressee === "f" && !text.endsWith(MASCULINE_K) && !kGenderWritten(word, lex);
  return isFeminine && isKSuffix(word, lex);
}

function jobOf(
  sentence: Sentence,
  k: number,
  target: Target,
  addressee: Addressee,
  lex: Lexicon,
): ReadingJob | null {
  const [word, text] = sentence.seq[k];
  const feminineK = asksFeminineK(word, text, addressee, lex);
  const job = { unit: sentence.units[k], word, target, feminineK };
  const { form } = target;
  if (form && !target.person && !sentence.sensed.has(k)) {
    if (form === "formI" || form === "passive") {
      const mnemonic = lex.classAlternative(word, form);
      if (mnemonic) return { ...job, asks: "lexeme", mnemonic, kDone: false };
    } else {
      const mnemonic = formReading(word, form, addressee, lex);
      if (mnemonic) {
        const kDone = feminineK && FEMININE_K_ENDING.test(mnemonic);
        return { ...job, asks: "form", mnemonic, kDone };
      }
    }
  }
  if (!target.person && !feminineK && !target.inti) return null;
  return { ...job, asks: "person", mnemonic: null, kDone: false };
}

export function readInContext(
  clauses: readonly (readonly ContextUnit[])[],
  addressee: Addressee,
  lex: Lexicon,
): ReadingJob[] {
  const sentence = new Sentence(clauses);
  applySenses(sentence, lex);
  readMalik(sentence);
  if (addressee !== "f") markDativeLi(sentence, lex);
  markNouns(sentence, lex);
  const targets = plan(sentence.seq, addressee, lex);
  const possessed: ReadingJob[] = [];
  const asked: ReadingJob[] = [];
  sentence.seq.forEach(([word, , ipa], k) => {
    if (ipa === null) return;
    const mnemonic = possessedNoun(sentence, k, addressee, lex);
    if (mnemonic) {
      possessed.push({
        unit: sentence.units[k],
        word,
        target: new Target(),
        asks: "lexeme",
        mnemonic,
        feminineK: false,
        kDone: true,
      });
      return;
    }
    const job = jobOf(sentence, k, targets[k], addressee, lex);
    if (job) asked.push(job);
  });
  return [...possessed, ...asked];
}
