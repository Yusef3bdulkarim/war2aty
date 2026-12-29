import type { RuntimeConfig } from "../config/runtime-config.ts";
import { logEvent } from "../observability/log.ts";
import { cairoDayOf, toCairoIsoString } from "../time/cairo-day.ts";
import {
  type AlertClaims,
  type AlertDelivery,
  sendOnceADay,
  type SendToOwner,
} from "./owner-alerts.ts";
import type { ServiceActivity } from "./service-activity.ts";
import { dailyReportText, papersFailingText, serviceClosedText } from "./service-messages.ts";

const HOUR_MS = 3_600_000;
const FAILURES_WORTH_AN_ALERT = 3;
const DAILY_REPORT_HOUR = 21;

export interface ServiceWatchStore extends AlertClaims {
  readonly activitySince: (since: Date, now: Date) => Promise<ServiceActivity>;
  readonly lastFailureAlertAt: () => Promise<Date | null>;
}

export interface ServiceWatchOptions {
  readonly store: ServiceWatchStore;
  readonly send: SendToOwner;
  readonly loadConfig: () => Promise<Pick<RuntimeConfig, "analysisEnabled" | "explainEnabled">>;
  readonly now: () => Date;
  readonly log?: typeof logEvent;
}

export function createServiceWatch(options: ServiceWatchOptions): () => Promise<void> {
  const { store, send, loadConfig, now, log = logEvent } = options;
  const delivery: AlertDelivery = { claims: store, send, log };

  async function alertAboutFailures(instant: Date): Promise<void> {
    const anHourAgo = new Date(instant.getTime() - HOUR_MS);
    const { failures } = await store.activitySince(anHourAgo, instant);
    if (failures.length < FAILURES_WORTH_AN_ALERT) return;

    const lastAlert = await store.lastFailureAlertAt();
    if (lastAlert !== null && lastAlert > anHourAgo) return;

    await sendOnceADay(
      delivery,
      cairoDayOf(instant),
      `papers_failing_${cairoHourOf(instant)}`,
      papersFailingText(failures),
    );
  }

  async function alertAboutClosedService(instant: Date): Promise<void> {
    const { analysisEnabled, explainEnabled } = await loadConfig();
    if (analysisEnabled && explainEnabled) return;
    await sendOnceADay(
      delivery,
      cairoDayOf(instant),
      "service_closed",
      serviceClosedText(analysisEnabled ? "new version" : "everything"),
    );
  }

  async function sendDailyReport(instant: Date): Promise<void> {
    if (Number(cairoHourOf(instant)) < DAILY_REPORT_HOUR) return;
    const aDayAgo = new Date(instant.getTime() - 24 * HOUR_MS);
    await sendOnceADay(
      delivery,
      cairoDayOf(instant),
      "daily_report",
      dailyReportText(await store.activitySince(aDayAgo, instant), instant),
    );
  }

  return async () => {
    const instant = now();
    const checks = { alertAboutFailures, alertAboutClosedService, sendDailyReport };
    await Promise.all(
      Object.entries(checks).map(([check, run]) =>
        run(instant).catch(() => log("service_watch.failed", { check }))
      ),
    );
  };
}

function cairoHourOf(instant: Date): string {
  return toCairoIsoString(instant).slice(11, 13);
}
