import { createServiceWatch } from "../_shared/alerts/service-watch.ts";
import { createSupabaseServiceWatchStore } from "../_shared/alerts/supabase-service-watch-store.ts";
import { createTelegramSender, telegramOptionsFromEnv } from "../_shared/alerts/telegram-sender.ts";
import { loadRuntimeConfig } from "../_shared/config/supabase-runtime-config.ts";
import { createEndpoint } from "../_shared/http/endpoint.ts";
import { jsonResponse } from "../_shared/http/response.ts";
import { logEvent } from "../_shared/observability/log.ts";
import { createServiceRoleClient } from "../_shared/usage/supabase-usage-store.ts";

const serviceClient = createServiceRoleClient();

function serviceWatchFromEnv(): () => Promise<void> {
  const telegram = telegramOptionsFromEnv();
  if (telegram === null) {
    logEvent("owner_alert.not_configured");
    return () => Promise.resolve();
  }
  return createServiceWatch({
    store: createSupabaseServiceWatchStore(serviceClient),
    send: createTelegramSender(telegram),
    loadConfig: () => loadRuntimeConfig(serviceClient),
    now: () => new Date(),
  });
}

const watchTheService = serviceWatchFromEnv();

Deno.serve(
  createEndpoint({
    name: "service-watch",
    method: "POST",
    handle: async ({ requestId }) => {
      await watchTheService();
      return jsonResponse({ status: "ok" }, { requestId });
    },
  }),
);
