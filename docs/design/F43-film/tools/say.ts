import { InferenceSession, Tensor } from "npm:onnxruntime-web@1.31.1/wasm";
import { loadPageReader } from "file:///F:/work/war2aty/supabase/functions/_shared/speech/read-page.ts";
import type { Utterance } from "file:///F:/work/war2aty/supabase/functions/_shared/speech/read-passage.ts";

const LINES_TABLE = "docs/features/F37-voice-lines.md";
const MODEL = "F:/work/war2aty/assets/voice_model/tiny_voca.onnx";
const OUTPUT_DIRECTORY = "assets/voice_lines";
const SAMPLE_RATE = 24000;
const GAIN_TO_SPOKEN_LOUDNESS = 3;
const LIMITER_KNEE = 0.7;
const VOICES = { male: 0, female: 1 } as const;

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


import { SYMBOLS, tokenizeIpa } from "file:///F:/work/war2aty/supabase/functions/_shared/speech/tokens.ts";
const jobs = JSON.parse(await Deno.readTextFile(Deno.args[0])) as { out: string; text: string; ipa?: string }[];
const readPage = await loadPageReader();
const session = await InferenceSession.create(await Deno.readFile(MODEL));
const id = (p: string) => { const n = SYMBOLS.indexOf(p); if (n < 0) throw new Error("no phone " + p); return n; };
for (const { out, text, ipa } of jobs) {
  const [{ sentences }] = readPage([{ id: "explain", text }]);
  for (const [voiceName, voice] of Object.entries(VOICES)) {
    const spoken: Float32Array[] = [];
    for (const u of sentences) {
      let { tokens, stress } = u as { tokens: number[]; stress: number[] };
      if (ipa) {
        const from = ["w", "ɑ", "t", "s", "ɑː", "b"].map(id);
        const plain = tokens.map((t) => SYMBOLS[t]).join(" ");
        for (let at = 0; at + from.length <= tokens.length; at++) {
          if (!from.every((t, k) => tokens[at + k] === t)) continue;
          const words = tokenizeIpa(ipa);
          const ph = words.flatMap((w, k) => [...(k ? [["<sp>", 0]] : []), ...w.map(([p, st]) => [p, st])]) as [string, number][];
          tokens = [...tokens.slice(0, at), ...ph.map(([p]) => id(p)), ...tokens.slice(at + from.length)];
          stress = [...stress.slice(0, at), ...ph.map(([, st]) => st), ...stress.slice(at + from.length)];
          break;
        }
        if (voiceName === "male") console.log(out, plain, "=>", tokens.map((t) => SYMBOLS[t]).join(""), stress.join(""));
      }
      spoken.push(await speak(session, { tokens, stress }, voice));
    }
    await Deno.mkdir(`say/${voiceName}`, { recursive: true });
    await encode(pcm16(spoken), `say/${voiceName}/${out}.m4a`);
  }
}
