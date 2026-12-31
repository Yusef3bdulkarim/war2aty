import { logEvent } from "../observability/log.ts";
import { CAIRO_TIME_ZONE, type CairoDay, cairoDayOf } from "../time/cairo-day.ts";

const NEARLY_USED_UP_SHARE = 0.8;

export type OwnerAlertKind =
  | "nearly_used_up"
  | "used_up"
  | "daily_report"
  | "service_closed"
  | `papers_failing_${string}`;

export type UsedUpCause = "our_cap" | "models";

export interface AlertClaims {
  readonly claim: (day: CairoDay, kind: OwnerAlertKind) => Promise<boolean>;
  readonly release: (day: CairoDay, kind: OwnerAlertKind) => Promise<void>;
}

export interface OwnerAlertStore extends AlertClaims {
  readonly papersExplainedOn: (day: CairoDay) => Promise<number | null>;
}

export type SendToOwner = (text: string) => Promise<void>;

export interface OwnerAlerts {
  readonly paperExplained: (dailyCap: number | null) => void;
  readonly serviceUsedUp: (cause: UsedUpCause, dailyCap: number | null) => void;
}

export interface OwnerAlertsOptions {
  readonly store: OwnerAlertStore;
  readonly send: SendToOwner;
  readonly now: () => Date;
  readonly runInBackground: (work: Promise<void>) => void;
  readonly log?: typeof logEvent;
}

export const SILENT_OWNER_ALERTS: OwnerAlerts = {
  paperExplained: () => {},
  serviceUsedUp: () => {},
};

export const CAIRO_CLOCK = new Intl.DateTimeFormat("ar-EG-u-nu-latn", {
  timeZone: CAIRO_TIME_ZONE,
  hour: "numeric",
  minute: "2-digit",
});

function nearlyUsedUpText(explained: number, dailyCap: number): string {
  return `ورقتي: اتشرح ${explained} ورقة من ${dailyCap} النهارده. ` +
    `فاضل ${Math.max(0, dailyCap - explained)}.`;
}

function usedUpText(
  instant: Date,
  explained: number | null,
  cause: UsedUpCause,
  dailyCap: number | null,
): string {
  const after = explained === null ? "" : `، بعد ${explained} ورقة`;
  const why = cause === "our_cap"
    ? `وصلنا للحد اللي إحنا حاطينه (${dailyCap}). هترجع تشتغل بعد نص الليل.`
    : "الموديلات نفسها خلصت يومها، مش الحد بتاعنا. زيادة الحد مش هتفيد.";
  return `ورقتي: الخدمة خلصت شغل النهارده الساعة ${CAIRO_CLOCK.format(instant)}${after}.\n` +
    `السبب: ${why}`;
}

export interface AlertDelivery {
  readonly claims: AlertClaims;
  readonly send: SendToOwner;
  readonly log: typeof logEvent;
}

export async function sendOnceADay(
  { claims, send, log }: AlertDelivery,
  day: CairoDay,
  kind: OwnerAlertKind,
  text: string,
): Promise<void> {
  if (!await claims.claim(day, kind)) return;
  try {
    await send(text);
  } catch (thrown) {
    await claims.release(day, kind);
    throw thrown;
  }
  log("owner_alert.sent", { kind });
}

export function createOwnerAlerts(options: OwnerAlertsOptions): OwnerAlerts {
  const { store, send, now, runInBackground, log = logEvent } = options;
  const delivery: AlertDelivery = { claims: store, send, log };

  function inBackground(kind: OwnerAlertKind, work: () => Promise<void>): void {
    runInBackground(work().catch(() => log("owner_alert.failed", { kind })));
  }

  return {
    paperExplained: (dailyCap) => {
      if (dailyCap === null) return;
      const day = cairoDayOf(now());
      inBackground("nearly_used_up", async () => {
        const explained = await store.papersExplainedOn(day);
        if (explained === null || explained < dailyCap * NEARLY_USED_UP_SHARE) return;
        await sendOnceADay(delivery, day, "nearly_used_up", nearlyUsedUpText(explained, dailyCap));
      });
    },
    serviceUsedUp: (cause, dailyCap) => {
      const instant = now();
      const day = cairoDayOf(instant);
      inBackground("used_up", async () => {
        const explained = await store.papersExplainedOn(day);
        await sendOnceADay(
          delivery,
          day,
          "used_up",
          usedUpText(instant, explained, cause, dailyCap),
        );
      });
    },
  };
}
