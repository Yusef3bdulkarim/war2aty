import { createSupabaseTokenVerifier } from "../_shared/auth/supabase-token-verifier.ts";
import { loadRuntimeConfig } from "../_shared/config/supabase-runtime-config.ts";
import { createEndpoint } from "../_shared/http/endpoint.ts";
import { loadPageReader } from "../_shared/speech/read-page.ts";
import { createSpeechTokensHandler } from "../_shared/speech/speech-tokens-handler.ts";
import { createServiceRoleClient } from "../_shared/usage/supabase-usage-store.ts";

const serviceClient = createServiceRoleClient();

Deno.serve(
  createEndpoint({
    name: "speech-tokens",
    method: "POST",
    handle: createSpeechTokensHandler({
      verifyToken: createSupabaseTokenVerifier(),
      loadConfig: () => loadRuntimeConfig(serviceClient),
      loadReader: loadPageReader,
    }),
  }),
);
