import type { ChatClientOptions } from "./openai-compatible-client.ts";

type Environment = { get(key: string): string | undefined };

const ACCOUNT_ID = /^[0-9a-f]{32}$/;

function requiredValue(environment: Environment, name: string): string {
  const value = environment.get(name)?.trim();
  if (!value) throw new Error(`${name} is not set.`);
  return value;
}

export function cloudflareOptionsFromEnv(
  environment: Environment = Deno.env,
): ChatClientOptions {
  const account = requiredValue(environment, "CLOUDFLARE_ACCOUNT_ID");
  if (!ACCOUNT_ID.test(account)) {
    throw new Error("CLOUDFLARE_ACCOUNT_ID must be the 32-character account id.");
  }

  return {
    baseUrl: `https://api.cloudflare.com/client/v4/accounts/${account}/ai/v1`,
    apiKey: requiredValue(environment, "CLOUDFLARE_API_TOKEN"),
    model: requiredValue(environment, "CLOUDFLARE_EXPLAIN_MODEL"),
    chatTemplateOptions: { enable_thinking: false },
  };
}
