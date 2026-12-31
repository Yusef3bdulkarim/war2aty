/**
 * F36-T16 · `POST /functions/v1/explain-document` — the one-call endpoint.
 *
 * Wiring only; the sequence lives in `explain-handler.ts` and every rule lives
 * a layer below that. Keeping this file free of logic is what lets the whole
 * flow be tested with fakes, without Docker, a network, or a provider bill.
 *
 * The two chain factories are called per request because their time budgets
 * come from runtime config, which an operator can change without a redeploy.
 * Everything else is built once per worker so a missing environment variable
 * fails at startup.
 */

import {
  createOwnerAlerts,
  type OwnerAlerts,
  SILENT_OWNER_ALERTS,
} from "../_shared/alerts/owner-alerts.ts";
import { createSupabaseOwnerAlertStore } from "../_shared/alerts/supabase-owner-alert-store.ts";
import { createTelegramSender, telegramOptionsFromEnv } from "../_shared/alerts/telegram-sender.ts";
import { createExplainHandler } from "../_shared/explain/explain-handler.ts";
import { createSupabaseTokenVerifier } from "../_shared/auth/supabase-token-verifier.ts";
import { loadRuntimeConfig } from "../_shared/config/supabase-runtime-config.ts";
import { createChatClient } from "../_shared/ai/openai-compatible-client.ts";
import { GROQ_REASONING_EFFORT, groqOptionsFromEnv } from "../_shared/ai/groq-config.ts";
import { cloudflareOptionsFromEnv } from "../_shared/ai/cloudflare-config.ts";
import { createGeminiChatClient } from "../_shared/ai/gemini-chat-client.ts";
import {
  geminiExplainOptionsFromEnv,
  geminiReadingOptionsFromEnv,
} from "../_shared/ai/gemini-config.ts";
import { createReadingChain } from "../_shared/ai/reading-chain.ts";
import { createExplainChain } from "../_shared/ai/explain-chain.ts";
import { EXPLAIN_RESPONSE_FORMAT_WITH_SHORT_TITLE } from "../_shared/schemas/explain-output.schema.ts";
import { createEndpoint } from "../_shared/http/endpoint.ts";
import { logEvent } from "../_shared/observability/log.ts";
import { installationHasherFromEnv } from "../_shared/usage/installation-hash.ts";
import {
  createServiceRoleClient,
  createSupabaseSlotStore,
} from "../_shared/usage/supabase-usage-store.ts";

declare const EdgeRuntime: { waitUntil(work: Promise<unknown>): void };

const serviceClient = createServiceRoleClient();

function ownerAlertsFromEnv(): OwnerAlerts {
  const telegram = telegramOptionsFromEnv();
  if (telegram === null) {
    logEvent("owner_alert.not_configured");
    return SILENT_OWNER_ALERTS;
  }
  return createOwnerAlerts({
    store: createSupabaseOwnerAlertStore(serviceClient),
    send: createTelegramSender(telegram),
    now: () => new Date(),
    runInBackground: (work) => EdgeRuntime.waitUntil(work),
  });
}

/**
 * Builds the reading chain for one request.
 *
 * Credentials and model ids are read HERE, eagerly, so a deploy fault
 * (missing key or missing `GEMINI_OCR_MODELS`) throws before the handler
 * reserves a slot (matrix row A8).
 */
function createReader(stageSeconds: number, requestId: string) {
  const { gemini, models } = geminiReadingOptionsFromEnv();
  return createReadingChain({
    gemini,
    models,
    totalSeconds: stageSeconds,
    requestId,
  });
}

function createExplainer(stageSeconds: number, requestId: string) {
  return createExplainChain({
    gemini: { client: createGeminiChatClient(geminiExplainOptionsFromEnv()) },
    groq: {
      client: createChatClient(groqOptionsFromEnv()),
      reasoningEffort: GROQ_REASONING_EFFORT,
    },
    cloudflare: {
      client: createChatClient(cloudflareOptionsFromEnv()),
      responseFormat: EXPLAIN_RESPONSE_FORMAT_WITH_SHORT_TITLE,
    },
    totalSeconds: stageSeconds,
    requestId,
  });
}

Deno.serve(
  createEndpoint({
    name: "explain-document",
    method: "POST",
    handle: createExplainHandler({
      verifyToken: createSupabaseTokenVerifier(),
      loadConfig: () => loadRuntimeConfig(serviceClient),
      slots: createSupabaseSlotStore(serviceClient),
      createReader,
      createExplainer,
      hashInstallation: installationHasherFromEnv(),
      ownerAlerts: ownerAlertsFromEnv(),
      now: () => new Date(),
    }),
  }),
);
