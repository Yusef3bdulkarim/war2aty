import { assertEquals, assertRejects } from "jsr:@std/assert@1";

import { createGeminiChatClient } from "../../functions/_shared/ai/gemini-chat-client.ts";
import type { ChatCompletionRequest } from "../../functions/_shared/ai/openai-compatible-client.ts";
import { ProviderFailure } from "../../functions/_shared/ai/provider-failure.ts";

const SCHEMA = { type: "object", required: ["status"] };

const REQUEST: ChatCompletionRequest = {
  messages: [{ role: "system", content: "القواعد" }, { role: "user", content: "الورقة" }],
  signal: new AbortController().signal,
  maxTokens: 1500,
  responseFormat: { type: "json_schema", json_schema: { name: "x", strict: true, schema: SCHEMA } },
};

function answering(status: number, body: unknown) {
  const calls: { url: string; init: RequestInit }[] = [];
  const client = createGeminiChatClient({
    baseUrl: "https://gemini.test/v1beta",
    apiKey: "test-key",
    model: "gemini-3.5-flash-lite",
    fetchImpl: (url, init) => {
      calls.push({ url: String(url), init: init ?? {} });
      return Promise.resolve(new Response(JSON.stringify(body), { status }));
    },
  });
  return { client, calls };
}

const answer = (parts: unknown[], finishReason = "STOP") => ({
  candidates: [{ content: { parts }, finishReason }],
  usageMetadata: { promptTokenCount: 10, candidatesTokenCount: 5 },
});

async function failureKind(status: number, body: unknown) {
  const { client } = answering(status, body);
  return (await assertRejects(() => client(REQUEST), ProviderFailure)).kind;
}

Deno.test("the model is asked for our schema, with the key in a header", async () => {
  const { client, calls } = answering(200, answer([{ text: "{}" }]));

  await client(REQUEST);

  const sent = JSON.parse(String(calls[0].init.body));
  assertEquals(
    calls[0].url,
    "https://gemini.test/v1beta/models/gemini-3.5-flash-lite:generateContent",
  );
  assertEquals((calls[0].init.headers as Record<string, string>)["x-goog-api-key"], "test-key");
  assertEquals(sent.generationConfig.responseJsonSchema, SCHEMA);
  assertEquals(sent.generationConfig.responseMimeType, "application/json");
  assertEquals(sent.generationConfig.maxOutputTokens, 1500);
});

Deno.test("thinking is left out of the answer", async () => {
  const { client } = answering(
    200,
    answer([{ text: "بفكر", thought: true }, { text: '{"a":' }, { text: "1}" }]),
  );

  const completion = await client(REQUEST);

  assertEquals(completion.content, '{"a":1}');
  assertEquals(completion.promptTokens, 10);
  assertEquals(completion.completionTokens, 5);
});

Deno.test("each failure keeps its kind", async () => {
  assertEquals(await failureKind(429, {}), "rate_limited");
  assertEquals(await failureKind(503, {}), "upstream_unavailable");
  assertEquals(await failureKind(404, {}), "bad_request");
  assertEquals(await failureKind(403, {}), "auth");
});

Deno.test("a cut-off, blocked or empty answer is not an answer", async () => {
  assertEquals(await failureKind(200, answer([{ text: "{" }], "MAX_TOKENS")), "invalid_output");
  assertEquals(await failureKind(200, { promptFeedback: { blockReason: "X" } }), "invalid_output");
  assertEquals(await failureKind(200, { candidates: [] }), "invalid_output");
});
