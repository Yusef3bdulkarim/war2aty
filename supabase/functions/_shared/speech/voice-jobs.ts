import { femInta, femK, femT, thirdF, tPerfect } from "./gender.ts";
import type { Lexicon } from "./lexicon.ts";
import { prepareWord } from "./postprocess.ts";
import { similarity } from "./similarity.ts";
import type { ContextUnit, ReadingJob } from "./voice-context.ts";
import type { SayWord } from "./voice-reading.ts";

type Candidate = { spelling: string; ipa: string; leading: string };

const CLOSE = 0.75;
const ARTICLE = /^ʔ?[ie](?:l(?=[^aeiouɑ])|([^aeiouɑː])(?=\1))/;
const SHORTEST_NOUN = 2;
const LEADING_WA_FA = /^[وف]/;
const SHORTEST_WITH_WA_FA = 4;
const OBJECT_NI = /ني$/;
const K_AFTER_EMPHATIC = /[صضطظ]كش?$/;

class Voice {
  constructor(private readonly say: SayWord) {}

  word(spelling: string): string {
    return prepareWord(this.say(spelling).split(" ")[0]);
  }

  row(mnemonic: string): string {
    return this.word(`[[${mnemonic}]]`);
  }
}

function isClose(reading: string, spoken: string): boolean {
  return similarity(reading, spoken) >= CLOSE;
}

function readDativeLi(unit: ContextUnit, voice: Voice): void {
  const host = voice.word(unit.liHost);
  if (host.endsWith("l")) unit.ipa = [host + "li"];
}

function readNoun(unit: ContextUnit, voice: Voice): void {
  const definite = voice.word(unit.nounOf);
  const noun = definite.replace(ARTICLE, "");
  if (noun !== definite && noun.length >= SHORTEST_NOUN) unit.ipa = [noun];
}

function isFormSpoken(job: ReadingJob, spoken: string, lex: Lexicon, voice: Voice): boolean {
  const { word, target } = job;
  const rows = lex.rows(word);
  const near = rows
    .filter(([, features]) => features !== "voice:default")
    .map(([mnemonic]) => mnemonic)
    .filter((mnemonic) => isClose(voice.row(mnemonic), spoken));
  if (target.form === "perf") return near.length > 0;
  if (lex.shaddaOnly.has(word)) return false;
  if (!near.length) return !(target.form === "imp" && OBJECT_NI.test(word));
  if (near.includes(rows[0][0])) return false;
  return !(lex.voiceIsOther(word) && near.includes(rows[1][0]));
}

function ambiguousCandidate(
  word: string,
  spoken: string,
  lex: Lexicon,
  voice: Voice,
): Candidate | "unreadable" | null {
  if (lex.isAmbiguous(word)) return { spelling: word, ipa: spoken, leading: "" };
  const host = word.slice(1);
  if (!LEADING_WA_FA.test(word) || word.length < SHORTEST_WITH_WA_FA || !lex.isAmbiguous(host)) {
    return null;
  }
  const ipa = voice.word(host);
  if (!ipa || !spoken.endsWith(ipa) || spoken.length === ipa.length) return "unreadable";
  return { spelling: host, ipa, leading: spoken.slice(0, -ipa.length) };
}

function closestBase(candidate: Candidate, lex: Lexicon, voice: Voice): string | null {
  let closest: string | null = null;
  let highest = -1;
  for (const base of lex.bases(candidate.spelling)) {
    const score = similarity(voice.row(base), candidate.ipa);
    if (score > highest) [closest, highest] = [base, score];
  }
  return closest;
}

function shapedForPerson(job: ReadingJob, spoken: string, lex: Lexicon): string {
  const { word, target } = job;
  if (target.person === "3fs") {
    return tPerfect(word, spoken, lex, true) || !word.endsWith("ت") ? thirdF(spoken) : spoken;
  }
  return tPerfect(word, spoken, lex) ? femT(spoken) : spoken;
}

function readForPerson(job: ReadingJob, spoken: string, lex: Lexicon, voice: Voice): string {
  const { person, form1 } = job.target;
  if (!person) return spoken;
  const candidate = ambiguousCandidate(job.word, spoken, lex, voice);
  if (candidate === null) return shapedForPerson(job, spoken, lex);
  if (candidate === "unreadable") return spoken;
  const { spelling, ipa, leading } = candidate;
  const closest = closestBase(candidate, lex, voice);
  if (closest === null) return spoken;
  if (!isClose(voice.row(closest), ipa)) return shapedForPerson(job, spoken, lex);
  const base = (form1 ? lex.classBase(spelling, "#I") : null) ?? closest;
  const mnemonic = lex.alternative(spelling, person, job.feminineK ? "f" : null, base);
  return mnemonic ? leading + voice.row(mnemonic) : spoken;
}

function applyJob(job: ReadingJob, lex: Lexicon, voice: Voice): void {
  const { unit, word, target, asks, mnemonic, feminineK, kDone } = job;
  const [spoken] = unit.ipa;
  const keepsReading = asks === "form" && isFormSpoken(job, spoken, lex, voice);
  const isRead = mnemonic !== null && !keepsReading;
  let ipa = isRead ? voice.row(mnemonic) : readForPerson(job, spoken, lex, voice);
  if (target.inti) ipa = femInta(ipa);
  if (feminineK && !(isRead && kDone)) ipa = femK(ipa, K_AFTER_EMPHATIC.test(word));
  unit.ipa = [ipa];
}

export function applyJobs(
  units: Iterable<ContextUnit>,
  jobs: readonly ReadingJob[],
  lex: Lexicon,
  say: SayWord,
): void {
  const voice = new Voice(say);
  for (const unit of units) {
    if (unit.liHost) readDativeLi(unit, voice);
    if (unit.nounOf) readNoun(unit, voice);
  }
  for (const job of jobs) applyJob(job, lex, voice);
}
