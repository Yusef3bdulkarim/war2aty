import { createExplainLeg, type ExplainLeg } from "../../functions/_shared/ai/explain-chain.ts";
import { gemmaOptionsFromEnv } from "../../functions/_shared/ai/gemma-config.ts";
import { createGemmaNativeClient } from "../../functions/_shared/ai/gemma-native-client.ts";
import {
  GROQ_REASONING_EFFORT,
  groqOptionsFromEnv,
} from "../../functions/_shared/ai/groq-config.ts";
import { mistralOptionsFromEnv } from "../../functions/_shared/ai/mistral-config.ts";
import { createChatClient } from "../../functions/_shared/ai/openai-compatible-client.ts";

export type ExplainerName = "gemini" | "groq" | "cloudflare" | "mistral" | "gemma";

export const EXPLAINERS: readonly ExplainerName[] = [
  "gemini",
  "groq",
  "cloudflare",
  "mistral",
  "gemma",
];

export interface Pace {
  readonly parallel: number;
  readonly delayMs: number;
}

export const DEFAULT_PACE: Readonly<Record<ExplainerName, Pace>> = {
  gemini: { parallel: 1, delayMs: 3_000 },
  groq: { parallel: 1, delayMs: 30_000 },
  cloudflare: { parallel: 4, delayMs: 0 },
  mistral: { parallel: 1, delayMs: 2_000 },
  gemma: { parallel: 1, delayMs: 20_000 },
};

export const KEY_VARIABLES: Readonly<Record<ExplainerName, string>> = {
  gemini: "GEMINI_API_KEY",
  groq: "GROQ_API_KEY",
  cloudflare: "CLOUDFLARE_API_TOKEN",
  mistral: "MISTRAL_API_KEY",
  gemma: "GEMINI_API_KEY",
};

type Environment = { get(key: string): string | undefined };

function required(environment: Environment, name: string): string {
  const value = environment.get(name)?.trim();
  if (!value) throw new Error(`${name} is not set.`);
  return value;
}

function optional(environment: Environment, name: string, fallback: string): string {
  return environment.get(name)?.trim() || fallback;
}

export function withoutThinking(inner: typeof fetch): typeof fetch {
  return (input, init) => {
    const body = JSON.parse(String(init?.body));
    return inner(input, {
      ...init,
      body: JSON.stringify({ ...body, chat_template_kwargs: { enable_thinking: false } }),
    });
  };
}

export function explainLeg(
  name: ExplainerName,
  fetchImpl: typeof fetch = fetch,
  environment: Environment = Deno.env,
): ExplainLeg {
  switch (name) {
    case "gemini":
      return createExplainLeg({
        client: createGemmaNativeClient({
          apiKey: required(environment, "GEMINI_API_KEY"),
          model: optional(environment, "GEMINI_EXPLAIN_MODEL", "gemini-3.5-flash-lite"),
          fetchImpl,
        }),
      });
    case "groq":
      return createExplainLeg({
        client: createChatClient({ ...groqOptionsFromEnv(environment), fetchImpl }),
        reasoningEffort: GROQ_REASONING_EFFORT,
      });
    case "cloudflare": {
      const account = required(environment, "CLOUDFLARE_ACCOUNT_ID");
      return createExplainLeg({
        client: createChatClient({
          baseUrl: `https://api.cloudflare.com/client/v4/accounts/${account}/ai/v1`,
          apiKey: required(environment, "CLOUDFLARE_API_TOKEN"),
          model: optional(
            environment,
            "CLOUDFLARE_EXPLAIN_MODEL",
            "@cf/google/gemma-4-26b-a4b-it",
          ),
          fetchImpl: withoutThinking(fetchImpl),
        }),
      });
    }
    case "mistral":
      return createExplainLeg({
        client: createChatClient({ ...mistralOptionsFromEnv(environment), fetchImpl }),
      });
    case "gemma": {
      const options = gemmaOptionsFromEnv(environment);
      const native = environment.get("GEMMA_ENDPOINT")?.trim() === "native";
      return createExplainLeg({
        client: native
          ? createGemmaNativeClient({ apiKey: options.apiKey, model: options.model, fetchImpl })
          : createChatClient({ ...options, fetchImpl }),
      });
    }
  }
}
