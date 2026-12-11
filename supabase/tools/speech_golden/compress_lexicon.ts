import { brotliCompressSync, constants } from "node:zlib";

const source = new URL("./out/lexicon.tsv", import.meta.url);
const target = new URL(
  "../../functions/_shared/speech/assets/dizione/lexicon.tsv.br",
  import.meta.url,
);

const raw = await Deno.readFile(source);
const packed = brotliCompressSync(raw, {
  params: {
    [constants.BROTLI_PARAM_QUALITY]: 11,
    [constants.BROTLI_PARAM_LGWIN]: 24,
    [constants.BROTLI_PARAM_SIZE_HINT]: raw.length,
  },
});
await Deno.writeFile(target, packed);
console.log(`lexicon.tsv ${raw.length} B -> lexicon.tsv.br ${packed.length} B`);
