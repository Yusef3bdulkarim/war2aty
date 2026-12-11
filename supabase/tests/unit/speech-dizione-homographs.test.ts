import { assert, assertEquals } from "jsr:@std/assert@1";

import {
  DizioneHomographs,
  type HomographData,
} from "../../functions/_shared/speech/dizione-homographs.ts";
import { HOMOGRAPH_RULES } from "../../functions/_shared/speech/dizione-tables.ts";

const FIXTURES = new URL("../fixtures/speech/", import.meta.url);
const ASSET = new URL(
  "../../functions/_shared/speech/assets/dizione/homographs.json",
  import.meta.url,
);

type HomographCase = {
  word: string;
  tokens: string[];
  index: number;
  joined: boolean;
  phones: string;
  ending: boolean;
  base: string;
  sense: string;
  scores: number[];
};
type Fixture = {
  meta: { homographs_sha256: string };
  rules: Record<string, [string, [string, string[]][]][]>;
  corpus: HomographCase[];
  extra: HomographCase[];
};

async function gunzipJson<T>(name: string): Promise<T> {
  const file = await Deno.open(new URL(name, FIXTURES));
  const text = await new Response(
    file.readable.pipeThrough(new DecompressionStream("gzip")),
  ).text();
  return JSON.parse(text) as T;
}

async function sha256(bytes: Uint8Array<ArrayBuffer>): Promise<string> {
  const digest = new Uint8Array(await crypto.subtle.digest("SHA-256", bytes));
  return [...digest].map((byte) => byte.toString(16).padStart(2, "0")).join("");
}

const fixture = await gunzipJson<Fixture>("dizione_homographs.json.gz");
const asset = await Deno.readFile(ASSET);
const data = JSON.parse(new TextDecoder().decode(asset)) as HomographData;
const homographs = new DizioneHomographs(data);

function mismatches(cases: HomographCase[]) {
  return cases.flatMap((expected) => {
    const { word, tokens, index, joined, base } = expected;
    const [phones, ending] = homographs.pronounce(word, tokens, index, joined);
    const actual = {
      ...expected,
      phones,
      ending,
      sense: homographs.choose(base, tokens, index, joined).id,
      scores: homographs.scores(base, tokens, index),
    };
    return JSON.stringify(actual) === JSON.stringify(expected) ? [] : [{ expected, actual }];
  });
}

Deno.test("every homograph the corpus sends dizione, none today, gets the reference's reading", () => {
  assertEquals(mismatches(fixture.corpus), []);
});

Deno.test("seeded sentences around every homograph get the reference's reading and scores", () => {
  assert(fixture.extra.length > 0);
  assertEquals(mismatches(fixture.extra), []);
});

Deno.test("the shipped weights and the hand rules equal the reference's", async () => {
  assertEquals(await sha256(asset), fixture.meta.homographs_sha256);
  assertEquals(Object.fromEntries(HOMOGRAPH_RULES), fixture.rules);
});

Deno.test("read after have is the past and after to the present", () => {
  assertEquals(homographs.choose("read", ["I", "have", "read", "it"], 2).id, "past");
  assertEquals(homographs.choose("read", ["I", "want", "to", "read", "it"], 3).id, "present");
});

Deno.test("the plural of a base whose noun is an adjective is always the verb", () => {
  const [phones, ending] = homographs.pronounce("deliberates", ["he", "deliberates"], 1);
  assertEquals(ending, true);
  const verb = data.words.deliberate.senses.find((sense) => sense.role === "v");
  assertEquals(phones, verb?.phones);
});

Deno.test("a homograph and the -s form of a plural base are covered, other words are not", () => {
  assertEquals(
    ["read", "deliberates", "reads", "constructor", "cats"].map((word) => homographs.covers(word)),
    [true, true, false, false, false],
  );
});
