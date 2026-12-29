/**
 * F06-T13 · The get-usage handler.
 *
 * Answers "how many analyses do I have left today?" so the Home screen can say
 * so before the user photographs anything, and so the app's local counter can
 * be corrected after a re-install or a second device.
 *
 * Read-only by design. It deliberately does NOT sweep expired reservations:
 * that is a write, and doing it on a read path would let an unauthenticated-ish
 * poll drive database work. A crashed request can therefore make
 * `remaining_today` look one lower than it will be, for at most the reservation
 * TTL (~35s) — the next `reserve_analysis_slot` sweeps the user's stale rows
 * anyway (F06-T07).
 */

import { apiErrorForAuthFailure } from "../errors/api-error.ts";
import { requireUser, type TokenVerifier } from "../auth/require-user.ts";
import type { RuntimeConfig } from "../config/runtime-config.ts";
import type { EndpointHandler } from "../http/endpoint.ts";
import { jsonResponse } from "../http/response.ts";
import { logEvent } from "../observability/log.ts";
import { cairoDayOf } from "../time/cairo-day.ts";
import { evaluateDailyLimit, type UsageReader } from "./usage-service.ts";

/**
 * The get-usage body. Field names mirror `DailyUsage` in
 * `lib/core/usage/daily_usage.dart` so F06-T14 maps one to one.
 */
export interface UsageResponseBody {
  readonly schema_version: string;
  /** The Africa/Cairo day these numbers describe, `YYYY-MM-DD` (§27). */
  readonly usage_date: string;
  readonly daily_limit: number;
  /** Analyses actually consumed. Excludes anything still in flight. */
  readonly used_today: number;
  /**
   * How many may be STARTED right now. This does subtract in-flight
   * reservations, so it can briefly be lower than `daily_limit - used_today`.
   */
  readonly remaining_today: number;
  /** Cairo-day rollover, ISO-8601 with the real offset (+02 or +03). */
  readonly resets_at: string;
  /** The kill switch, so the app can explain a disabled service before it tries. */
  readonly analysis_enabled: boolean;
  /**
   * Whether the online reading is live (F20-T14; was `azure_ocr_enabled`).
   * Read by the app's `DecideAnalysisRoute` before routing a capture online:
   * connectivity alone is not a safe signal, since the server turns every
   * online read away while the flag is off (its default). An app built
   * before F20-T17 looks for the old name, finds nothing, and reads `false`,
   * so it stays on the on-device route.
   */
  readonly online_ocr_enabled: boolean;
  /**
   * Whether `explain-document` is live (F35-T04's key, put on the wire by
   * F36-T05). Read by the app's capture gate (F39) off the usage sync Home
   * already performs, so a disabled service shows the "our problem" screen
   * instead of the dishonest "no internet" one (owner's Q14 decision).
   *
   * Opt-in in the same direction as {@link online_ocr_enabled}: absent,
   * unreadable and "off" all parse to `false` in `parseRuntimeConfig`, so an
   * unverified chain is never advertised as available merely because a deploy
   * happened.
   *
   * Additive on the wire. The published 1.0.2 app builds `DailyUsageDto` from
   * named keys and ignores anything it does not know, exactly as it ignored
   * `online_ocr_enabled` before F20-T17 taught it the name — which is why this
   * field can ship to production before any client reads it.
   */
  readonly explain_enabled: boolean;
  readonly explain_daily_limit: number;
  readonly explain_remaining_today: number;
  readonly minimum_app_version: string;
}

export interface UsageDependencies {
  readonly verifyToken: TokenVerifier;
  readonly loadConfig: () => Promise<RuntimeConfig>;
  readonly readUsage: UsageReader;
  readonly now: () => Date;
}

export function createUsageHandler(
  dependencies: UsageDependencies,
): EndpointHandler {
  const { verifyToken, loadConfig, readUsage, now } = dependencies;

  return async ({ request, requestId }): Promise<Response> => {
    const auth = await requireUser(request, verifyToken);
    if (!auth.ok) throw apiErrorForAuthFailure(auth.reason);

    const config = await loadConfig();
    const instant = now();

    // The user id comes from the verified token, never from the request — a
    // caller must not be able to read someone else's quota by asking.
    const usage = await readUsage(auth.user.id, cairoDayOf(instant));
    const decision = evaluateDailyLimit(usage, config.dailyLimit, instant);
    const explainDecision = evaluateDailyLimit(usage, config.explainDailyLimit, instant);

    const body: UsageResponseBody = {
      schema_version: config.schemaVersion,
      usage_date: decision.day,
      daily_limit: decision.dailyLimit,
      used_today: decision.usedToday,
      remaining_today: decision.remainingToday,
      resets_at: decision.resetsAt,
      analysis_enabled: config.analysisEnabled,
      online_ocr_enabled: config.onlineOcrEnabled,
      explain_enabled: config.explainEnabled,
      explain_daily_limit: explainDecision.dailyLimit,
      explain_remaining_today: explainDecision.remainingToday,
      minimum_app_version: config.minimumAppVersion,
    };

    logEvent("usage.read", {
      request_id: requestId,
      usage_date: body.usage_date,
      used_today: body.used_today,
      remaining_today: body.remaining_today,
    });

    return jsonResponse(body, { requestId });
  };
}
