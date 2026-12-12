import { brotliCompressSync, constants } from "node:zlib";

const ASSETS = "../../functions/_shared/speech/assets/";
const LEXICONS = [
  ["./out/lexicon.tsv", `${ASSETS}dizione/lexicon.tsv.br`],
  ["./out/arz_lexicon.tsv", `${ASSETS}arz-lexicon.tsv.br`],
];

for (const [from, to] of LEXICONS) {
  const raw = await Deno.readFile(new URL(from, import.meta.url));
  const packed = brotliCompressSync(raw, {
    params: {
      [constants.BROTLI_PARAM_QUALITY]: 11,
      [constants.BROTLI_PARAM_LGWIN]: 24,
      [constants.BROTLI_PARAM_SIZE_HINT]: raw.length,
    },
  });
  await Deno.writeFile(new URL(to, import.meta.url), packed);
  console.log(`${from} ${raw.length} B -> ${to} ${packed.length} B`);
}
