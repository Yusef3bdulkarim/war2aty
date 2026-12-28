import { InferenceSession, Tensor } from "npm:onnxruntime-web@1.31.1/wasm";
import { loadDizione } from "../functions/_shared/speech/dizione-phonemizer.ts";
import { loadLexicon } from "../functions/_shared/speech/lexicon.ts";
import { loadPhonemizer } from "../functions/_shared/speech/phonemizer.ts";
import { createPageReader, type PageReader } from "../functions/_shared/speech/read-page.ts";
import type { Utterance } from "../functions/_shared/speech/read-passage.ts";

const LINES_TABLE = "docs/features/F37-voice-lines.md";
const MODEL = "assets/voice_model/tiny_voca.onnx";
const OUTPUT_DIRECTORY = "assets/voice_lines";
const SAMPLE_RATE = 24000;
const GAIN_TO_SPOKEN_LOUDNESS = 3;
const LIMITER_KNEE = 0.7;
const VOICES = { male: 0, female: 1 } as const;
const SPOKEN_FORMS: ReadonlyMap<string, string> = new Map([["واتسااب", "watsˈaːb"]]);

function flag(name: string): string | undefined {
  const prefix = `--${name}=`;
  return Deno.args.find((argument) => argument.startsWith(prefix))?.slice(prefix.length);
}

function linesOfTable(markdown: string): Map<string, string> {
  const lines = new Map<string, string>();
  for (const row of markdown.split(/\r?\n/)) {
    const cells = row.split("|").map((cell) => cell.trim());
    const id = cells[2]?.match(/^`([a-z0-9_]+)`$/)?.[1];
    if (id && cells.length >= 7) lines.set(id, cells[3]);
  }
  return lines;
}

async function loadLineReader(): Promise<PageReader> {
  const [lexicon, phonemizer, dizione] = await Promise.all([
    loadLexicon(),
    loadPhonemizer(),
    loadDizione(),
  ]);
  return createPageReader({
    lexicon,
    dizione,
    phonemizer: {
      ...phonemizer,
      phonemizeWord: (word) => SPOKEN_FORMS.get(word) ?? phonemizer.phonemizeWord(word),
    },
  });
}

async function speak(
  session: InferenceSession,
  { tokens, stress }: Utterance,
  voice: number,
): Promise<Float32Array> {
  const wholeNumbers = (values: readonly number[]) =>
    new Tensor("int64", BigInt64Array.from(values, BigInt), [1, values.length]);
  const { audio } = await session.run({
    tokens: wholeNumbers(tokens),
    stress: wholeNumbers(stress),
    voice: new Tensor("int64", BigInt64Array.of(BigInt(voice)), [1]),
    speed: new Tensor("float32", Float32Array.of(1), [1]),
  });
  return audio.data as Float32Array;
}

function softlyLimited(sample: number): number {
  const level = Math.abs(sample);
  if (level <= LIMITER_KNEE) return sample;
  const headroom = 1 - LIMITER_KNEE;
  return Math.sign(sample) *
    (LIMITER_KNEE + headroom * Math.tanh((level - LIMITER_KNEE) / headroom));
}

function pcm16(sentences: readonly Float32Array[]): Uint8Array {
  const samples = sentences.flatMap((sentence) => Array.from(sentence));
  return new Uint8Array(
    Int16Array.from(
      samples,
      (sample) => Math.round(softlyLimited(sample * GAIN_TO_SPOKEN_LOUDNESS) * 32767),
    ).buffer,
  );
}

async function encode(pcm: Uint8Array, path: string): Promise<void> {
  const ffmpeg = new Deno.Command("ffmpeg", {
    args: [
      ..."-hide_banner -loglevel error -y -f s16le -ac 1".split(" "),
      ...["-ar", `${SAMPLE_RATE}`, "-i", "pipe:0", "-c:a", "aac", "-b:a", "32k", path],
    ],
    stdin: "piped",
    stderr: "inherit",
  }).spawn();
  const input = ffmpeg.stdin.getWriter();
  await input.write(pcm);
  await input.close();
  if (!(await ffmpeg.status).success) throw new Error(`ffmpeg could not write ${path}`);
}

const only = flag("only")?.split(",");
const output = flag("out") ?? OUTPUT_DIRECTORY;
const lines = linesOfTable(await Deno.readTextFile(LINES_TABLE));
const unknown = only?.filter((id) => !lines.has(id)) ?? [];
if (lines.size === 0 || unknown.length > 0) {
  throw new Error(`no such line in ${LINES_TABLE}: ${unknown.join(", ")}`);
}

const readPage = await loadLineReader();
const session = await InferenceSession.create(await Deno.readFile(MODEL));

for (const [voiceName, voice] of Object.entries(VOICES)) {
  await Deno.mkdir(`${output}/${voiceName}`, { recursive: true });
  for (const [id, text] of lines) {
    if (only && !only.includes(id)) continue;
    const [{ sentences }] = readPage([{ id: "explain", text }]);
    if (sentences.length === 0) throw new Error(`${id} has nothing the voice can read`);
    const spoken: Float32Array[] = [];
    for (const sentence of sentences) spoken.push(await speak(session, sentence, voice));
    const pcm = pcm16(spoken);
    await encode(pcm, `${output}/${voiceName}/${id}.m4a`);
    console.log(`${voiceName}/${id} ${(pcm.length / 2 / SAMPLE_RATE).toFixed(1)}s`);
  }
}
