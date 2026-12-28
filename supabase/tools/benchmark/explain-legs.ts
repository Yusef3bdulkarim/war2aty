import { cloudflareOptionsFromEnv } from "../../functions/_shared/ai/cloudflare-config.ts";
import { createExplainLeg, type ExplainLeg } from "../../functions/_shared/ai/explain-chain.ts";
import { createGeminiChatClient } from "../../functions/_shared/ai/gemini-chat-client.ts";
import {
  GEMINI_BASE_URL,
  geminiExplainOptionsFromEnv,
} from "../../functions/_shared/ai/gemini-config.ts";
import { gemmaOptionsFromEnv } from "../../functions/_shared/ai/gemma-config.ts";
import {
  GROQ_REASONING_EFFORT,
  groqOptionsFromEnv,
} from "../../functions/_shared/ai/groq-config.ts";
import { mistralOptionsFromEnv } from "../../functions/_shared/ai/mistral-config.ts";
import { createChatClient } from "../../functions/_shared/ai/openai-compatible-client.ts";
import { EXPLAIN_RESPONSE_FORMAT_WITH_SHORT_TITLE } from "../../functions/_shared/schemas/explain-output.schema.ts";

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

export function explainLeg(
  name: ExplainerName,
  fetchImpl: typeof fetch = fetch,
  environment: Environment = Deno.env,
): ExplainLeg {
  switch (name) {
    case "gemini":
      return createExplainLeg({
        client: createGeminiChatClient({
          ...geminiExplainOptionsFromEnv(environment),
          fetchImpl,
        }),
      });
    case "groq":
      return createExplainLeg({
        client: createChatClient({ ...groqOptionsFromEnv(environment), fetchImpl }),
        reasoningEffort: GROQ_REASONING_EFFORT,
      });
    case "cloudflare":
      return createExplainLeg({
        client: createChatClient({ ...cloudflareOptionsFromEnv(environment), fetchImpl }),
        responseFormat: EXPLAIN_RESPONSE_FORMAT_WITH_SHORT_TITLE,
      });
    case "mistral":
      return createExplainLeg({
        client: createChatClient({ ...mistralOptionsFromEnv(environment), fetchImpl }),
      });
    case "gemma": {
      const options = gemmaOptionsFromEnv(environment);
      const native = environment.get("GEMMA_ENDPOINT")?.trim() === "native";
      return createExplainLeg({
        client: native
          ? createGeminiChatClient({
            baseUrl: GEMINI_BASE_URL,
            apiKey: options.apiKey,
            model: options.model,
            fetchImpl,
          })
          : createChatClient({ ...options, fetchImpl }),
      });
    }
  }
}
