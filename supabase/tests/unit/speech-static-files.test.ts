import { assertEquals } from "jsr:@std/assert@1";

import { loadPageReader } from "../../functions/_shared/speech/read-page.ts";

const SUPABASE_DIRECTORY = new URL("../../", import.meta.url);

async function filesOpenedWhile(run: () => Promise<unknown>): Promise<string[]> {
  const { readFile, readTextFile } = Deno;
  const opened: string[] = [];
  Deno.readFile = (path, options) => {
    opened.push(String(path));
    return readFile(path, options);
  };
  Deno.readTextFile = (path, options) => {
    opened.push(String(path));
    return readTextFile(path, options);
  };
  try {
    await run();
  } finally {
    Object.assign(Deno, { readFile, readTextFile });
  }
  return opened;
}

async function deployedStaticFiles(): Promise<string[]> {
  const config = await Deno.readTextFile(new URL("config.toml", SUPABASE_DIRECTORY));
  const section = config.split("[functions.speech-tokens]")[1].split("\n[")[0];
  const list = section.split("static_files = [")[1].split("]")[0];
  return [...list.matchAll(/"([^"]+)"/g)].map(([, path]) => new URL(path, SUPABASE_DIRECTORY).href);
}

Deno.test("config.toml deploys every file the voice opens, and no other", async () => {
  const opened = await filesOpenedWhile(loadPageReader);
  assertEquals((await deployedStaticFiles()).toSorted(), opened.toSorted());
});
