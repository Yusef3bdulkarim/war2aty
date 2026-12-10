const runDir = Deno.args[0];
const inputFile = Deno.args[1];
const outputFile = Deno.args[2];

const dataFiles = ["phontab", "phonindex", "phondata", "intonations", "arz_dict", "lang/sem/arz"];

const startedAt = performance.now();
const factory = (await import(`file:///${runDir}/espeak-ng.mjs`)).default;
const wasmBinary = await Deno.readFile(`${runDir}/espeak-ng.wasm`);
let captured: string[] = [];
const module = await factory({
  wasmBinary,
  print: (line: string) => captured.push(line),
  printErr: (line: string) => console.error(`espeak: ${line}`),
});
for (const name of dataFiles) {
  const target = `/espeak/espeak-ng-data/${name}`;
  module.FS.mkdirTree(target.slice(0, target.lastIndexOf("/")));
  module.FS.writeFile(target, await Deno.readFile(`${runDir}/espeak-ng-data/${name}`));
}
const loadedAt = performance.now();

function phonemize(records: string[]): string[] {
  captured = [];
  module.FS.writeFile("/in.txt", records.join("\n\n"));
  module.callMain(["-xq", "--ipa", "-v", "arz", "--path=/espeak", "-f", "/in.txt"]);
  return captured.map((line) => line.trim()).filter((line) => line.length > 0);
}

const words = (await Deno.readTextFile(inputFile)).split("\n").map((w) => w.trim()).filter((w) => w.length > 0);

const firstStarted = performance.now();
const first = phonemize(words.slice(0, 1));
const firstMs = performance.now() - firstStarted;

const timings: number[] = [];
let output: string[] = [];
for (let round = 0; round < 3; round++) {
  const started = performance.now();
  output = phonemize(words);
  timings.push(performance.now() - started);
}

await Deno.writeTextFile(outputFile, output.join("\n") + "\n");
console.log(JSON.stringify({
  loadMs: Math.round(loadedAt - startedAt),
  firstCallMs: Math.round(firstMs),
  firstOutput: first,
  words: words.length,
  lines: output.length,
  batchMs: timings.map(Math.round),
}));
