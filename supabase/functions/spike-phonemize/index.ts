const DATA_FILES = ["phontab", "phonindex", "phondata", "intonations", "lang/sem/arz"];

type EspeakModule = {
  FS: {
    mkdirTree(path: string): void;
    writeFile(path: string, data: Uint8Array | string): void;
  };
  callMain(args: string[]): void;
};

let printed: string[] = [];
let coldStartMs = 0;

async function gunzip(bytes: Uint8Array): Promise<Uint8Array> {
  const stream = new Blob([bytes]).stream().pipeThrough(new DecompressionStream("gzip"));
  return new Uint8Array(await new Response(stream).arrayBuffer());
}

async function loadEspeak(): Promise<EspeakModule> {
  const started = performance.now();
  const dataDir = new URL("./data/", import.meta.url);
  const { default: factory } = await import("./data/espeak-ng.mjs");
  const module: EspeakModule = await factory({
    wasmBinary: await Deno.readFile(new URL("espeak-ng.wasm", dataDir)),
    print: (line: string) => printed.push(line),
    printErr: () => {},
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
  coldStartMs = Math.round(performance.now() - started);
  return module;
}

const espeak = loadEspeak();

Deno.serve(async (request) => {
  const { words } = await request.json() as { words: string[] };
  const module = await espeak;
  const started = performance.now();
  printed = [];
  module.FS.writeFile("/in.txt", words.join("\n\n"));
  module.callMain(["-xq", "--ipa", "-v", "arz", "--path=/espeak", "-f", "/in.txt"]);
  const phonemes = printed.map((line) => line.trim()).filter((line) => line.length > 0);
  return Response.json({
    coldStartMs,
    phonemizeMs: Math.round(performance.now() - started),
    words: words.length,
    phonemes,
  });
});
