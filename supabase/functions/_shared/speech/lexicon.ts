import { brotliDecompressSync } from "node:zlib";

import { pythonStrip } from "./python-text.ts";

export const P3FS = 1;
export const P2FS = 2;
export const P1S = 4;
export const P3MS = 8;
export const ADJF = 16;
export const ADJM = 32;
export const ADJP = 64;
export const K2FS = 128;
export const P23 = 256;
export const PPL = 512;
export const NPOSS = 1024;
export const NOUN = 2048;
export const IMPMS = 4096;

export type Reading = readonly [mnemonic: string, features: string];
export type FormRow = readonly [mnemonic: string, features: readonly Feature[]];
export type Kind = readonly [tense: string, person: string];

const VOICE = "voice:";
const TOKEN = /s\[|t\[|z\[|dH|gH|a\.|i\.|u\.|[^\n]/gu;
const EMPHATIC = new Set(["s[", "t[", "z[", "dH"]);
const SKIPPED = new Set([":", "'", "|", ","]);
const BRACKETED_TAIL = /\(.*\)$/;
const SECOND_PERSON_CLITIC = /^(obj|dat|poss)\.2(ms|fs)$/;
const PERFECT_PERSONS = [".1s", ".3fs", ".2fs", ".2ms"];
const SPEAKER_PERSONS = ["1s", "2ms"];
const FIELD = "\x1f";
const ROW = "\x1e";
const ASSET = new URL("./assets/arz-lexicon.tsv.br", import.meta.url);

export function spread(mnemonic: string): string {
  const tokens = mnemonic.match(TOKEN) ?? [];
  if (!tokens.some((token) => EMPHATIC.has(token))) return mnemonic;
  const out = [...tokens];
  tokens.forEach((token, k) => {
    if (token === "a") {
      out[k] = "a.";
    } else if (token === "i" || token === "u") {
      let next = k + 1;
      while (next < tokens.length && SKIPPED.has(tokens[next])) next++;
      let previous = k - 1;
      while (previous >= 0 && SKIPPED.has(tokens[previous])) previous--;
      if (
        (next < tokens.length && EMPHATIC.has(tokens[next])) ||
        (previous >= 0 && EMPHATIC.has(tokens[previous]))
      ) {
        out[k] = token + ".";
      }
    }
  });
  return out.join("");
}

function partition(text: string, separator: string): [string, string] {
  const at = text.indexOf(separator);
  return at < 0 ? [text, ""] : [text.slice(0, at), text.slice(at + separator.length)];
}

export class Feature {
  readonly lemma: string;
  readonly tense: string;
  readonly person: string;
  readonly clitics: readonly string[];
  readonly wa: boolean;
  readonly neg: boolean;

  constructor(readonly raw: string) {
    const [lemma, form] = partition(raw, ":");
    this.lemma = lemma;
    let parts = form.split("+");
    this.wa = parts[0] === "wa";
    if (this.wa) parts = parts.slice(1);
    const head = parts.length ? parts[0] : "";
    this.clitics = parts.slice(1).filter((part) => part !== "neg");
    this.neg = parts.slice(1).includes("neg");
    const bits = head.split(".");
    this.tense = bits[0];
    let person = bits.length > 1 ? bits[bits.length - 1] : "";
    if (this.tense === "adj" || this.tense === "ap" || this.tense === "pp") {
      person = person.replace(BRACKETED_TAIL, "");
    }
    this.person = person;
  }

  withPerson(person?: string | null, addressee?: string | null): string {
    const [lemma, form] = partition(this.raw, ":");
    const out = form.split("+").map((part) => {
      if (
        person && part.startsWith("perf.") &&
        PERFECT_PERSONS.some((ending) => part.endsWith(ending))
      ) {
        return part.slice(0, part.lastIndexOf(".")) + "." + person;
      }
      if (addressee && SECOND_PERSON_CLITIC.test(part)) {
        return part.slice(0, -2) + (addressee === "f" ? "fs" : "ms");
      }
      return part;
    });
    return lemma + ":" + out.join("+");
  }
}

function sameClitics(f: Feature, g: Feature): boolean {
  return f.neg === g.neg && f.clitics.length === g.clitics.length &&
    f.clitics.every((clitic, i) => clitic === g.clitics[i]);
}

function commonPrefix(a: string, b: string): number {
  const left = Array.from(a);
  const right = Array.from(b);
  let n = 0;
  while (n < left.length && n < right.length && left[n] === right[n]) n++;
  return n;
}

function paradigmFeatures(features: string): Feature[] {
  return features.split(",")
    .filter((part) => part.includes(":") && !pythonStrip(part).startsWith(VOICE))
    .map((part) => new Feature(pythonStrip(part)));
}

const TAB = 0x09;
const NEWLINE = 0x0a;
const DIGIT_ZERO = 0x30;
const DIGIT_NINE = 0x39;
const AMBIGUOUS_FLAG = 0x61;
const SHADDA_ONLY_FLAG = 0x73;
const HEADER_LINES = ["adjectives", "verbs", "k_stem", "t_noun", "t_verb"];
const encoder = new TextEncoder();
const decoder = new TextDecoder("utf-8", { fatal: true });

export type WordSets = readonly [readonly string[], readonly string[], readonly string[]];

type LexiconHeader = {
  readonly shaddaOnly: ReadonlySet<string>;
  readonly adjectives: ReadonlySet<string>;
  readonly verbs: ReadonlySet<string>;
  readonly wordSets: WordSets;
};

class SpellingTable {
  constructor(private readonly bytes: Uint8Array, private readonly starts: Uint32Array) {}

  find(spelling: string): number {
    const key = encoder.encode(spelling);
    let low = 0;
    let high = this.starts.length - 1;
    while (low < high) {
      const middle = (low + high) >>> 1;
      const order = this.compareKey(middle, key);
      if (order === 0) return middle;
      if (order < 0) low = middle + 1;
      else high = middle;
    }
    return -1;
  }

  field(entry: number, index: number): Uint8Array {
    const end = this.starts[entry + 1] - 1;
    let start = this.starts[entry];
    for (let k = 0; k < index; k++) start = this.bytes.indexOf(TAB, start) + 1;
    const tab = index < 3 ? this.bytes.indexOf(TAB, start) : end;
    return this.bytes.subarray(start, tab);
  }

  private compareKey(entry: number, key: Uint8Array): number {
    const start = this.starts[entry];
    for (let k = 0;; k++) {
      const byte = this.bytes[start + k];
      if (k === key.length) return byte === TAB ? 0 : 1;
      if (byte === TAB) return -1;
      if (byte !== key[k]) return byte - key[k];
    }
  }
}

export class Lexicon {
  readonly shaddaOnly: ReadonlySet<string>;
  readonly adjectives: ReadonlySet<string>;
  readonly verbs: ReadonlySet<string>;
  readonly wordSets: WordSets;

  constructor(private readonly table: SpellingTable, header: LexiconHeader) {
    this.shaddaOnly = header.shaddaOnly;
    this.adjectives = header.adjectives;
    this.verbs = header.verbs;
    this.wordSets = header.wordSets;
  }

  tag(spelling: string): number {
    let mask = this.storedTag(spelling);
    if (
      !mask && (spelling.startsWith("و") || spelling.startsWith("ف")) &&
      Array.from(spelling).length > 3
    ) {
      mask = this.storedTag(spelling.slice(1));
    }
    return mask;
  }

  rows(spelling: string): Reading[] {
    const entry = this.table.find(spelling);
    if (entry < 0) return [];
    const packed = this.table.field(entry, 3);
    if (!packed.length) return [];
    return decoder.decode(packed).split(ROW).map((row) => partition(row, FIELD));
  }

  isAmbiguous(spelling: string): boolean {
    const entry = this.table.find(spelling);
    return entry >= 0 && this.table.field(entry, 2).includes(AMBIGUOUS_FLAG);
  }

  private storedTag(spelling: string): number {
    const entry = this.table.find(spelling);
    if (entry < 0) return 0;
    let mask = 0;
    for (const digit of this.table.field(entry, 1)) mask = mask * 10 + digit - DIGIT_ZERO;
    return mask;
  }

  formRows(spelling: string): FormRow[] {
    return this.rows(spelling).map(([mnemonic, features]) => [
      mnemonic,
      paradigmFeatures(features),
    ]);
  }

  defaultKind(spelling: string): Kind | null {
    const rows = this.formRows(spelling);
    if (!rows.length) return null;
    if (!rows[0][1].length) {
      return this.rows(spelling)[0][1].includes("voice:default") ? ["voice", ""] : null;
    }
    const first = rows[0][1][0];
    return [first.tense, first.person];
  }

  voiceIsOther(spelling: string): boolean {
    const kind = this.defaultKind(spelling);
    return kind !== null && kind[0] === "voice" && kind[1] === "";
  }

  alternativeForm(
    spelling: string,
    tense: string | null,
    persons: readonly string[],
    base?: string | null,
  ): string | null {
    const rows = this.formRows(spelling);
    if (!rows.length) return null;
    const row = base ? rows.find((r) => r[0] === base) ?? rows[0] : rows[0];
    let reference: Feature;
    if (!row[1].length) {
      const first = rows.find((r) => r[1].length);
      if (first === undefined) return null;
      reference = first[1][0];
    } else {
      reference = row[1][0];
      if (row[1].some((f) => f.tense === tense && persons.includes(f.person))) return null;
    }
    for (const [mnemonic, features] of rows) {
      for (const f of features) {
        if (
          f.tense === tense && persons.includes(f.person) && sameClitics(f, reference) &&
          mnemonic !== row[0]
        ) {
          return mnemonic;
        }
      }
    }
    return null;
  }

  classAlternative(spelling: string, kind: string): string | null {
    const rows = this.formRows(spelling);
    if (!rows.length) return null;
    if (kind === "formI") {
      const reference = rows.find(([, fl]) => fl.length && !fl[0].lemma.endsWith("#I"))?.[1][0];
      for (const [mnemonic, features] of rows) {
        for (const f of features) {
          if (
            f.lemma.endsWith("#I") &&
            (reference === undefined ||
              (f.tense === reference.tense && f.person === reference.person &&
                sameClitics(f, reference)))
          ) {
            return mnemonic;
          }
        }
      }
      return null;
    }
    const passive = rows.find(([, fl]) => fl.some((f) => f.tense === "pp"));
    return passive ? passive[0] : null;
  }

  classBase(spelling: string, lemmaClass: string): string | null {
    for (const [mnemonic, features] of this.formRows(spelling)) {
      if (
        features.some((f) =>
          f.lemma.endsWith(lemmaClass) && f.tense === "perf" && SPEAKER_PERSONS.includes(f.person)
        )
      ) {
        return mnemonic;
      }
    }
    return null;
  }

  bases(spelling: string): string[] {
    const out: string[] = [];
    for (const [mnemonic, features] of this.rows(spelling)) {
      for (const part of features.split(",")) {
        const f = new Feature(pythonStrip(part));
        if (f.tense === "perf" && SPEAKER_PERSONS.includes(f.person) && !out.includes(mnemonic)) {
          out.push(mnemonic);
        }
      }
    }
    return out;
  }

  alternative(
    spelling: string,
    person?: string | null,
    addressee?: string | null,
    base?: string | null,
  ): string | null {
    const rows = this.rows(spelling);
    if (!rows.length) return null;
    const row = base ? rows.find((r) => r[0] === base) ?? rows[0] : rows[0];
    const wants = paradigmFeatures(row[1])
      .filter((f) => !person || (f.tense === "perf" && SPEAKER_PERSONS.includes(f.person)))
      .map((f) => f.withPerson(person, addressee));
    if (!wants.length) return null;
    const hits: string[] = [];
    for (const want of wants) {
      for (const [mnemonic, features] of rows) {
        if (
          mnemonic !== row[0] && features.split(",").some((part) => pythonStrip(part) === want)
        ) {
          hits.push(mnemonic);
        }
      }
    }
    if (hits.length) {
      hits.sort((a, b) => commonPrefix(b, row[0]) - commonPrefix(a, row[0]));
      return hits[0];
    }
    if (person && addressee) return this.alternative(spelling, person, null, base);
    return null;
  }
}

function wordList(line: string | undefined, name: string): string[] {
  const [head, words] = partition(line ?? "", "\t");
  if (head !== "\x00" + name) throw new Error(`arz lexicon: expected ${name}`);
  return words ? words.split(" ") : [];
}

function readHeader(bytes: Uint8Array): [lists: string[][], end: number] {
  const lists: string[][] = [];
  let start = 0;
  for (const name of HEADER_LINES) {
    const newline = start < bytes.length ? bytes.indexOf(NEWLINE, start) : -1;
    const line = newline < 0 ? undefined : decoder.decode(bytes.subarray(start, newline));
    lists.push(wordList(line, name));
    start = newline + 1;
  }
  return [lists, start];
}

function keyOrder(bytes: Uint8Array, left: number, right: number): number {
  for (let k = 0;; k++) {
    const a = bytes[left + k];
    const b = bytes[right + k];
    if (a === TAB || b === TAB) return (a === TAB ? 0 : 1) - (b === TAB ? 0 : 1);
    if (a !== b) return a - b;
  }
}

function isDigits(bytes: Uint8Array, start: number, end: number): boolean {
  for (let k = start; k < end; k++) {
    if (bytes[k] < DIGIT_ZERO || bytes[k] > DIGIT_NINE) return false;
  }
  return true;
}

function hasByte(bytes: Uint8Array, start: number, end: number, wanted: number): boolean {
  for (let k = start; k < end; k++) {
    if (bytes[k] === wanted) return true;
  }
  return false;
}

function withoutNodeBuffer({ buffer, byteOffset, byteLength }: Uint8Array): Uint8Array {
  return new Uint8Array(buffer, byteOffset, byteLength);
}

export function parseLexicon(file: Uint8Array): Lexicon {
  const bytes = withoutNodeBuffer(file);
  if (bytes[bytes.length - 1] !== NEWLINE) throw new Error("arz lexicon: cut short");
  const [[adjectives, verbs, kStem, tNoun, tVerb], body] = readHeader(bytes);
  const starts: number[] = [];
  const shaddaOnly = new Set<string>();
  for (let start = body; start < bytes.length;) {
    const end = bytes.indexOf(NEWLINE, start);
    const keyEnd = bytes.indexOf(TAB, start);
    const tagEnd = bytes.indexOf(TAB, keyEnd + 1);
    const flagsEnd = bytes.indexOf(TAB, tagEnd + 1);
    const extra = bytes.indexOf(TAB, flagsEnd + 1);
    if (
      !(start < keyEnd && keyEnd < tagEnd && tagEnd < flagsEnd && flagsEnd < end) ||
      (extra >= 0 && extra < end) || !isDigits(bytes, keyEnd + 1, tagEnd)
    ) {
      throw new Error("arz lexicon: malformed line");
    }
    if (starts.length && keyOrder(bytes, starts[starts.length - 1], start) >= 0) {
      throw new Error("arz lexicon: spellings out of order");
    }
    if (hasByte(bytes, tagEnd + 1, flagsEnd, SHADDA_ONLY_FLAG)) {
      shaddaOnly.add(decoder.decode(bytes.subarray(start, keyEnd)));
    }
    starts.push(start);
    start = end + 1;
  }
  starts.push(bytes.length);
  return new Lexicon(new SpellingTable(bytes, Uint32Array.from(starts)), {
    shaddaOnly,
    adjectives: new Set(adjectives),
    verbs: new Set(verbs),
    wordSets: [kStem, tNoun, tVerb],
  });
}

let loading: Promise<Lexicon> | undefined;

export function loadLexicon(): Promise<Lexicon> {
  loading ??= Deno.readFile(ASSET).then((packed) => parseLexicon(brotliDecompressSync(packed)));
  return loading;
}
