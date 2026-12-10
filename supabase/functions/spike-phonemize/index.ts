const DATA_FILES = ["phontab", "phonindex", "phondata", "intonations", "lang/sem/arz"];

type PhonemizerModule = {
  FS: {
    mkdirTree(path: string): void;
    writeFile(path: string, data: Uint8Array | string): void;
  };
  cwrap(name: string, returnType: string, argumentTypes: string[]): (...args: unknown[]) => unknown;
};

type Phonemizer = (word: string) => string;

let coldStartMs = 0;

async function gunzip(bytes: Uint8Array): Promise<Uint8Array> {
  const stream = new Blob([bytes]).stream().pipeThrough(new DecompressionStream("gzip"));
  return new Uint8Array(await new Response(stream).arrayBuffer());
}

async function loadPhonemizer(): Promise<Phonemizer> {
  const started = performance.now();
  const dataDir = new URL("./data/", import.meta.url);
  const { default: factory } = await import("./data/phonemizer.mjs");
  const module: PhonemizerModule = await factory({
    wasmBinary: await Deno.readFile(new URL("phonemizer.wasm", dataDir)),
  });
  for (const name of DATA_FILES) {
    const target = `/espeak/espeak-ng-data/${name}`;
    module.FS.mkdirTree(target.slice(0, target.lastIndexOf("/")));
    module.FS.writeFile(target, await Deno.readFile(new URL(name.replaceAll("/", "_"), dataDir)));
  }
  module.FS.writeFile(
    "/espeak/espeak-ng-data/arz_dict",
    await gunzip(await Deno.readFile(new URL("arz_dict.gz", dataDir))),
  );
  const status = module.cwrap("war2aty_init", "number", ["string"])("/espeak");
  if (status !== 0) throw new Error(`phonemizer init failed: ${status}`);
  const fast = module.cwrap("war2aty_phonemize", "string", ["string"]) as Phonemizer;
  const traced = module.cwrap("war2aty_phonemize_trace", "string", ["string"]) as Phonemizer;
  coldStartMs = Math.round(performance.now() - started);
  return (word) => (word.includes("[[") ? traced(word) : fast(word)).trim();
}

const phonemizer = loadPhonemizer();

Deno.serve(async (request) => {
  const { words } = await request.json() as { words: string[] };
  const phonemize = await phonemizer;
  const started = performance.now();
  const phonemes = words.map(phonemize);
  return Response.json({
    coldStartMs,
    phonemizeMs: Math.round(performance.now() - started),
    words: words.length,
    phonemes,
  });
});
