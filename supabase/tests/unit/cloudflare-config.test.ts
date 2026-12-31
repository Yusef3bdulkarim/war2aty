import { assert, assertEquals, assertRejects, assertThrows } from "jsr:@std/assert@1";

import { cloudflareOptionsFromEnv } from "../../functions/_shared/ai/cloudflare-config.ts";
import { createChatClient } from "../../functions/_shared/ai/openai-compatible-client.ts";
import { ProviderFailure } from "../../functions/_shared/ai/provider-failure.ts";

const ACCOUNT = "0123456789abcdef0123456789abcdef";
const COMPLETE = {
  CLOUDFLARE_ACCOUNT_ID: ACCOUNT,
  CLOUDFLARE_API_TOKEN: "secret-token",
  CLOUDFLARE_EXPLAIN_MODEL: "@cf/google/gemma-4-26b-a4b-it",
};

const env = (values: Record<string, string>) => ({ get: (key: string) => values[key] });

Deno.test("the account becomes part of the address, and thinking is off", () => {
  assertEquals(cloudflareOptionsFromEnv(env(COMPLETE)), {
    baseUrl: `https://api.cloudflare.com/client/v4/accounts/${ACCOUNT}/ai/v1`,
    apiKey: "secret-token",
    model: "@cf/google/gemma-4-26b-a4b-it",
    chatTemplateOptions: { enable_thinking: false },
  });
});

Deno.test("a missing or blank value fails by name", () => {
  for (const name of Object.keys(COMPLETE)) {
    for (const value of [undefined, "  "]) {
      const values = { ...COMPLETE, [name]: value } as Record<string, string>;
      assertThrows(() => cloudflareOptionsFromEnv(env(values)), Error, `${name} is not set.`);
    }
  }
});

Deno.test("something pasted in place of the account id is refused and not repeated", () => {
  const pasted = 'curl "https://api.cloudflare.com/client/v4/user/tokens/verify"';

  const error = assertThrows(
    () => cloudflareOptionsFromEnv(env({ ...COMPLETE, CLOUDFLARE_ACCOUNT_ID: pasted })),
    Error,
    "CLOUDFLARE_ACCOUNT_ID",
  );

  assert(!error.message.includes("curl"));
});

Deno.test("a used-up day is a rate limit, so the chain may move on", async () => {
  const client = createChatClient({
    ...cloudflareOptionsFromEnv(env(COMPLETE)),
    fetchImpl: () =>
      Promise.resolve(
        new Response(JSON.stringify({ success: false, errors: [{ code: 3036 }] }), { status: 429 }),
      ),
  });

  const failure = await assertRejects(
    () => client({ messages: [], signal: new AbortController().signal }),
    ProviderFailure,
  );

  assertEquals(failure.kind, "rate_limited");
});
