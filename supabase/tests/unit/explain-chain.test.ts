/**
 * F36-T11 · Tests for the explaining chain.
 *
 * Driven through fake `ChatClient`s, one per leg, so what is pinned is the
 * wiring on top of `createLegChain` (whose routing `leg-chain.test.ts` already
 * covers): the order of the legs, what each is sent, what counts as a usable
 * answer, and the §31 codes this stage can end on. Entirely offline.
 */

import { assert, assertEquals, assertRejects, assertThrows } from "jsr:@std/assert@1";

import { ApiError } from "../../functions/_shared/errors/api-error.ts";
import {
  assertModelExplanation,
  createExplainChain,
  DEFAULT_EXPLAIN_MIN_FALLBACK_MS,
  DEFAULT_EXPLAIN_STAGE_SECONDS,
  EXPLAIN_EVENT,
  EXPLAIN_LEG_CAPS_MS,
} from "../../functions/_shared/ai/explain-chain.ts";
import type {
  ChatClient,
  ChatCompletionRequest,
} from "../../functions/_shared/ai/openai-compatible-client.ts";
import { ProviderFailure } from "../../functions/_shared/ai/provider-failure.ts";
import { EXPLAIN_SYSTEM_PROMPT } from "../../functions/_shared/prompts/explain-prompt.ts";
import { EXPLAIN_RESPONSE_FORMAT } from "../../functions/_shared/schemas/explain-output.schema.ts";
import type { ModelExplanation } from "../../functions/_shared/schemas/explain-output.schema.ts";

const REQUEST_ID = "3f2504e0-4f89-41d3-9a0c-0305e82c3301";
const READING = "مدرسة النور اجتماع أولياء الأمور 2026/11/20";

const EXPLANATION: ModelExplanation = {
  status: "success",
  paper: { title: "جواب من مدرسة النور" },
  explain: ["دي ورقة من مدرسة النور."],
  todo: { required: true, text: "روح الاجتماع." },
  date: { date: "2026-11-20", time: null, text: "اجتماع أولياء الأمور" },
  caution: null,
  contact: null,
  place: null,
};

/** What a fake leg does when called. */
type Behaviour =
  | { readonly answers: unknown }
  | { readonly rawContent: string }
  | { readonly fails: ProviderFailure["kind"] };

function fakeClient(behaviour: Behaviour, seen: ChatCompletionRequest[]): ChatClient {
  return (request) => {
    seen.push(request);
    if ("fails" in behaviour) return Promise.reject(new ProviderFailure(behaviour.fails));
    const content = "rawContent" in behaviour
      ? behaviour.rawContent
      : JSON.stringify(behaviour.answers);
    return Promise.resolve({ content, model: "fake" });
  };
}

type LegName = "gemini" | "groq" | "cloudflare";

const MODELS: Readonly<Record<LegName, string>> = {
  gemini: "gemini-3.5-flash-lite",
  groq: "openai/gpt-oss-120b",
  cloudflare: "@cf/google/gemma-4-26b-a4b-it",
};

const FAILS: Behaviour = { fails: "network" };

function setup(
  behaviours: Partial<Record<LegName, Behaviour>>,
  overrides: Partial<Parameters<typeof createExplainChain>[0]> = {},
) {
  const seen: Record<LegName, ChatCompletionRequest[]> = { gemini: [], groq: [], cloudflare: [] };
  const lines: { event: string; fields: Record<string, unknown> }[] = [];
  const leg = (name: LegName) => ({
    client: fakeClient(behaviours[name] ?? FAILS, seen[name]),
    model: MODELS[name],
  });
  const chain = createExplainChain({
    gemini: leg("gemini"),
    groq: { ...leg("groq"), reasoningEffort: "low" },
    cloudflare: leg("cloudflare"),
    requestId: REQUEST_ID,
    log: (event, fields) => lines.push({ event, fields: fields as Record<string, unknown> }),
    ...overrides,
  });
  const asked = () => [seen.gemini.length, seen.groq.length, seen.cloudflare.length];
  return { chain, seen, asked, lines };
}

const run = (chain: ReturnType<typeof setup>["chain"]) => chain({ readingText: READING });

// ── routing ───────────────────────────────────────────────────────────────

Deno.test("Gemini answering ends the chain", async () => {
  const { chain, asked, lines } = setup({ gemini: { answers: EXPLANATION } });

  assertEquals(await run(chain), EXPLANATION);
  assertEquals(asked(), [1, 0, 0]);
  assertEquals(lines.length, 1);
  assertEquals(lines[0].event, EXPLAIN_EVENT);
  assertEquals(lines[0].fields.provider, "gemini_explain");
  assertEquals(lines[0].fields.failed_over, false);
});

Deno.test("Gemini's day used up falls to Groq", async () => {
  const { chain, asked, lines } = setup({
    gemini: { fails: "rate_limited" },
    groq: { answers: EXPLANATION },
  });

  assertEquals(await run(chain), EXPLANATION);
  assertEquals(asked(), [1, 1, 0]);
  assertEquals(lines[0].fields.provider, "groq");
  assertEquals(lines[0].fields.primary_failure, "rate_limited");
});

Deno.test("both days used up reach Cloudflare", async () => {
  const { chain, asked, lines } = setup({
    gemini: { fails: "rate_limited" },
    groq: { fails: "rate_limited" },
    cloudflare: { answers: EXPLANATION },
  });

  assertEquals(await run(chain), EXPLANATION);
  assertEquals(asked(), [1, 1, 1]);
  assertEquals(lines[0].fields.provider, "cloudflare");
});

Deno.test("a leg that answers the wrong shape falls through like any failure", async () => {
  const { chain, asked } = setup({
    gemini: { answers: { status: "success" } },
    groq: { rawContent: "```json\n{}\n```" },
    cloudflare: { answers: EXPLANATION },
  });

  assertEquals(await run(chain), EXPLANATION);
  assertEquals(asked(), [1, 1, 1]);
});

Deno.test("a retired model or a refused key hands over to the next, and the log says so", async () => {
  for (const kind of ["bad_request", "auth"] as const) {
    const { chain, asked, lines } = setup({
      gemini: { fails: kind },
      groq: { answers: EXPLANATION },
    });

    assertEquals(await run(chain), EXPLANATION, kind);
    assertEquals(asked(), [1, 1, 0], kind);
    assertEquals(lines[0].fields.primary_failure, kind);
  }
});

Deno.test("the last leg's failure is the one the request ends on", async () => {
  const codeFor = async (kind: ProviderFailure["kind"]) => {
    const { chain } = setup({
      gemini: { fails: "rate_limited" },
      groq: { fails: "rate_limited" },
      cloudflare: { fails: kind },
    });
    return (await assertRejects(() => run(chain), ApiError)).code;
  };

  assertEquals(await codeFor("invalid_output"), "ANALYSIS_FAILED");
  assertEquals(await codeFor("rate_limited"), "AI_RATE_LIMITED");
  assertEquals(await codeFor("timeout"), "TIMEOUT");
  assertEquals(await codeFor("auth"), "INTERNAL_ERROR");
});

// ── what each leg is sent ─────────────────────────────────────────────────

Deno.test("every leg is sent the explain prompt, the strict schema and its own model", async () => {
  const { chain, seen } = setup({ cloudflare: { answers: EXPLANATION } });
  await run(chain);

  for (const name of ["gemini", "groq", "cloudflare"] as const) {
    const [request] = seen[name];
    assertEquals(request.model, MODELS[name]);
    assertEquals(request.messages[0].content, EXPLAIN_SYSTEM_PROMPT);
    assert(request.messages[1].content.includes(READING));
    assertEquals(request.responseFormat, EXPLAIN_RESPONSE_FORMAT);
    assertEquals(request.temperature, 0);
  }
});

Deno.test("reasoning effort reaches Groq and nobody else", async () => {
  const { chain, seen } = setup({ cloudflare: { answers: EXPLANATION } });
  await run(chain);

  assertEquals(seen.gemini[0].reasoningEffort, undefined);
  assertEquals(seen.groq[0].reasoningEffort, "low");
  assertEquals(seen.cloudflare[0].reasoningEffort, undefined);
});

// ── time ──────────────────────────────────────────────────────────────────

Deno.test("each leg gets its own time, and Cloudflare its twelve seconds", async () => {
  const budgets: number[] = [];
  const { chain } = setup({ cloudflare: { answers: EXPLANATION } }, {
    now: () => 0,
    timeoutSignal: (ms) => {
      budgets.push(ms);
      return new AbortController().signal;
    },
  });

  await run(chain);

  assertEquals(budgets, [6_000, 4_000, 12_000]);
});

Deno.test("two hung legs still leave Cloudflare a real chance", () => {
  const left = DEFAULT_EXPLAIN_STAGE_SECONDS * 1000 -
    EXPLAIN_LEG_CAPS_MS.gemini - EXPLAIN_LEG_CAPS_MS.groq;

  assertEquals(left, 10_000);
  assert(left >= DEFAULT_EXPLAIN_MIN_FALLBACK_MS);
});

// ── privacy ───────────────────────────────────────────────────────────────

Deno.test("the log line names providers and kinds, never the reading or the answer", async () => {
  const { chain, lines } = setup({
    gemini: { fails: "rate_limited" },
    groq: { answers: EXPLANATION },
  });
  await run(chain);
  const logged = JSON.stringify(lines);
  assert(!logged.includes("النور"));
  assert(!logged.includes("اجتماع"));
});

Deno.test("an unparseable answer fails without carrying its content", async () => {
  const { chain } = setup({
    gemini: { rawContent: "سر المستخدم {" },
    groq: { rawContent: "سر المستخدم {" },
  });
  const error = await assertRejects(() => run(chain), ApiError);
  assert(!JSON.stringify(error).includes("سر المستخدم"));
});

// ── assertModelExplanation ────────────────────────────────────────────────

Deno.test("a well-formed explanation passes through unchanged", () => {
  assertEquals(assertModelExplanation(EXPLANATION), EXPLANATION);
});

Deno.test("every card may be null; a filled card passes", () => {
  const full: ModelExplanation = {
    ...EXPLANATION,
    caution: { text: "بلّغ المدرسة." },
    contact: { name: "مدرسة النور", phone: "0453312244" },
    place: { text: "شارع الجمهورية" },
  };
  assertEquals(assertModelExplanation(full), full);
});

Deno.test("each malformed answer is invalid_output", () => {
  const bad: [string, unknown][] = [
    ["not an object", "text"],
    ["an array", []],
    ["partial status, which is the server's", { ...EXPLANATION, status: "partial" }],
    ["no status", { ...EXPLANATION, status: undefined }],
    ["title not a string", { ...EXPLANATION, paper: { title: 3 } }],
    ["explain not an array", { ...EXPLANATION, explain: "x" }],
    ["explain holds a non-string", { ...EXPLANATION, explain: ["x", 4] }],
    ["todo.required a string", { ...EXPLANATION, todo: { required: "yes", text: "x" } }],
    ["todo null", { ...EXPLANATION, todo: null }],
    ["date missing text", { ...EXPLANATION, date: { date: "2026-11-20", time: null } }],
    ["date time undefined", { ...EXPLANATION, date: { date: "2026-11-20", text: "x" } }],
    ["caution not an object", { ...EXPLANATION, caution: "warn" }],
    ["contact without phone", { ...EXPLANATION, contact: { name: "x" } }],
    ["place a number", { ...EXPLANATION, place: 5 }],
    ["a card absent rather than null", { ...EXPLANATION, place: undefined }],
  ];
  for (const [label, value] of bad) {
    const thrown = assertThrows(() => assertModelExplanation(value), ProviderFailure, "", label);
    assertEquals((thrown as ProviderFailure).kind, "invalid_output", label);
  }
});

Deno.test("length is not this check's job: an over-long answer still passes", () => {
  // §33's caps are T12's; checking them here would need no reading but would
  // fail a leg whose answer T12 could simply trim.
  const long = { ...EXPLANATION, explain: ["ا".repeat(5000)] };
  assertEquals(assertModelExplanation(long), long);
});
