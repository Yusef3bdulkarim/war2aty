import { requireUser, type TokenVerifier } from "../auth/require-user.ts";
import type { RuntimeConfig } from "../config/runtime-config.ts";
import { ApiError, apiErrorForAuthFailure } from "../errors/api-error.ts";
import type { EndpointHandler } from "../http/endpoint.ts";
import { jsonResponse } from "../http/response.ts";
import { logEvent } from "../observability/log.ts";
import type { PageReader, SpokenCard } from "./read-page.ts";
import { parseSpeechRequest, SPEECH_SCHEMA_VERSION } from "./speech-request.ts";

export interface SpeechTokensResponseBody {
  readonly speech_schema_version: typeof SPEECH_SCHEMA_VERSION;
  readonly cards: readonly SpokenCard[];
}

export interface SpeechTokensDependencies {
  readonly verifyToken: TokenVerifier;
  readonly loadConfig: () => Promise<RuntimeConfig>;
  readonly loadReader: () => Promise<PageReader>;
}

async function readJson(request: Request): Promise<unknown> {
  try {
    return await request.json();
  } catch {
    throw ApiError.invalidRequest();
  }
}

export function createSpeechTokensHandler(
  { verifyToken, loadConfig, loadReader }: SpeechTokensDependencies,
): EndpointHandler {
  return async ({ request, requestId }): Promise<Response> => {
    const auth = await requireUser(request, verifyToken);
    if (!auth.ok) throw apiErrorForAuthFailure(auth.reason);

    const config = await loadConfig();
    if (!config.analysisEnabled || !config.explainEnabled) throw ApiError.analysisDisabled();

    const written = parseSpeechRequest(await readJson(request));
    const readPage = await loadReader();
    const cards = readPage(written);

    const sentences = cards.flatMap((card) => card.sentences);
    logEvent("speech-tokens.read", {
      request_id: requestId,
      cards: cards.length,
      sentences: sentences.length,
      tokens: sentences.reduce((total, { tokens }) => total + tokens.length, 0),
    });

    const body: SpeechTokensResponseBody = { speech_schema_version: SPEECH_SCHEMA_VERSION, cards };
    return jsonResponse(body, { requestId });
  };
}
