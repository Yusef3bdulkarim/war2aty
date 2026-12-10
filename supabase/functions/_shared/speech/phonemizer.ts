import { brotliDecompressSync } from "node:zlib";

import createPhonemizerModule from "./assets/phonemizer.mjs";

export interface Phonemizer {
  phonemizeWord(word: string): string;
}

interface PhonemizerModule {
  FS: {
    mkdirTree(path: string): void;
    writeFile(path: string, data: Uint8Array): void;
  };
  cwrap(name: string, returnType: string, argumentTypes: string[]): (...args: unknown[]) => unknown;
}

type PhonemizerModuleFactory = (options: { wasmBinary: Uint8Array }) => Promise<PhonemizerModule>;

export class PhonemizerInitError extends Error {
  constructor(readonly status: number) {
    super(`phonemizer init failed with status ${status}`);
    this.name = "PhonemizerInitError";
  }
}

const ASSETS_URL = new URL("./assets/", import.meta.url);
const DATA_ROOT = "/espeak";
const DATA_DIR = `${DATA_ROOT}/espeak-ng-data`;
const PLAIN_DATA_FILES = ["phontab", "phonindex", "phondata", "intonations", "lang/sem/arz"];
const COMPRESSED_DICTIONARY = { source: "arz_dict.br", target: "arz_dict" };
const PHONEME_INPUT_MARK = "[[";

let loading: Promise<Phonemizer> | undefined;

export function loadPhonemizer(): Promise<Phonemizer> {
  loading ??= createPhonemizer();
  return loading;
}

async function createPhonemizer(): Promise<Phonemizer> {
  const factory = createPhonemizerModule as unknown as PhonemizerModuleFactory;
  const module = await factory({ wasmBinary: await readAsset("phonemizer.wasm") });

  for (const name of PLAIN_DATA_FILES) {
    writeDataFile(module, name, await readAsset(`espeak-ng-data/${name}`));
  }
  const compressedDictionary = await readAsset(`espeak-ng-data/${COMPRESSED_DICTIONARY.source}`);
  writeDataFile(module, COMPRESSED_DICTIONARY.target, brotliDecompressSync(compressedDictionary));

  const init = module.cwrap("war2aty_init", "number", ["string"]);
  const status = init(DATA_ROOT) as number;
  if (status !== 0) throw new PhonemizerInitError(status);

  const phonemizeText = module.cwrap("war2aty_phonemize", "string", ["string"]);
  const phonemizeThroughSynth = module.cwrap("war2aty_phonemize_trace", "string", ["string"]);

  return {
    phonemizeWord(word: string): string {
      const phonemes = word.includes(PHONEME_INPUT_MARK)
        ? phonemizeThroughSynth(word)
        : phonemizeText(word);
      return (phonemes as string).trim();
    },
  };
}

function readAsset(path: string): Promise<Uint8Array> {
  return Deno.readFile(new URL(path, ASSETS_URL));
}

function writeDataFile(module: PhonemizerModule, name: string, data: Uint8Array): void {
  const target = `${DATA_DIR}/${name}`;
  module.FS.mkdirTree(target.slice(0, target.lastIndexOf("/")));
  module.FS.writeFile(target, data);
}
