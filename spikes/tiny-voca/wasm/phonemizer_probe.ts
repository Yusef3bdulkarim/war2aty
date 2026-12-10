const runDir = Deno.args[0];
const inputFile = Deno.args[1];
const outputFile = Deno.args[2];

const dataFiles = ["phontab", "phonindex", "phondata", "intonations", "arz_dict", "lang/sem/arz"];

const startedAt = performance.now();
const factory = (await import(`file:///${runDir}/phonemizer.mjs`)).default;
const module = await factory({ wasmBinary: await Deno.readFile(`${runDir}/phonemizer.wasm`) });
for (const name of dataFiles) {
  const target = `/espeak/espeak-ng-data/${name}`;
  module.FS.mkdirTree(target.slice(0, target.lastIndexOf("/")));
  module.FS.writeFile(target, await Deno.readFile(`${runDir}/espeak-ng-data/${name}`));
}
const init = module.cwrap("war2aty_init", "number", ["string"]);
const entryPoint = Deno.args[3] ?? "fast";
const fast = module.cwrap("war2aty_phonemize", "string", ["string"]);
const traced = module.cwrap("war2aty_phonemize_trace", "string", ["string"]);
const phonemize = (word: string): string => {
  if (entryPoint === "trace") return traced(word);
  if (entryPoint === "hybrid" && word.includes("[[")) return traced(word);
  return fast(word);
};
const initStarted = performance.now();
const status = init("/espeak");
const initMs = performance.now() - initStarted;
const loadedAt = performance.now();

const words = (await Deno.readTextFile(inputFile)).split("\n").map((w) => w.trim()).filter((w) => w.length > 0);

const timings: number[] = [];
let output: string[] = [];
for (let round = 0; round < 3; round++) {
  const started = performance.now();
  output = words.map((word) => phonemize(word).trim());
  timings.push(performance.now() - started);
}

await Deno.writeTextFile(outputFile, output.join("\n") + "\n");
console.log(JSON.stringify({
  entryPoint,
  status,
  loadMs: Math.round(loadedAt - startedAt),
  initMs: Math.round(initMs),
  words: words.length,
  batchMs: timings.map(Math.round),
}));
