const LONGEST_WAIT_FOR_A_REPORT_MS = 10 * 60_000;

export interface AttemptRow {
  readonly user_id: string;
  readonly status: "reserved" | "succeeded" | "failed" | "expired";
  readonly error_code: string | null;
  readonly created_at: string;
  readonly expires_at: string;
}

export interface ReportRow {
  readonly user_id: string;
  readonly error_code: string;
  readonly stage: string | null;
  readonly app_version: string | null;
  readonly reported_at: string;
}

export type AppRelease = "old" | "unknown" | `${number}.${number}.${number}`;

export interface PaperFailure {
  readonly cause: string;
  readonly release: AppRelease;
  readonly userId: string;
  readonly at: Date;
}

export interface ServiceActivity {
  readonly explained: number;
  readonly unreadable: number;
  readonly failures: readonly PaperFailure[];
  readonly phonesWithoutAnAnswer: number;
  readonly crashes: number;
}

export const STOPPED_HALFWAY = "STOPPED_HALFWAY";

const SERVICE_FAILURE_CODES: ReadonlySet<string> = new Set([
  "ANALYSIS_SERVICE",
  "INVALID_ANALYSIS_RESPONSE",
  "AI_PROVIDER_RATE_LIMIT",
  "ONLINE_OCR_UNAVAILABLE",
  "GLOBAL_CAPACITY_REACHED",
  "INVALID_REQUEST",
]);
const NO_ANSWER_CODE = "REQUEST_TIMEOUT";
const CRASH_CODES: ReadonlySet<string> = new Set([
  "UNCAUGHT_FLUTTER_ERROR",
  "UNCAUGHT_PLATFORM_ERROR",
]);

function releaseOf(report: ReportRow): AppRelease {
  return report.app_version === null ? "old" : report.app_version as AppRelease;
}

function causeOf(attempt: AttemptRow, now: Date): string | null {
  if (attempt.status === "failed") return attempt.error_code;
  const isAbandoned = attempt.status === "expired" ||
    (attempt.status === "reserved" && new Date(attempt.expires_at) < now);
  return isAbandoned ? STOPPED_HALFWAY : null;
}

export function summariseActivity(
  attempts: readonly AttemptRow[],
  reports: readonly ReportRow[],
  now: Date,
): ServiceActivity {
  const unclaimedReports = reports
    .filter(({ error_code }) =>
      SERVICE_FAILURE_CODES.has(error_code) || error_code === NO_ANSWER_CODE
    )
    .toSorted((a, b) => Date.parse(a.reported_at) - Date.parse(b.reported_at));

  const takeReportOf = (attempt: AttemptRow): ReportRow | undefined => {
    const startedAt = Date.parse(attempt.created_at);
    const index = unclaimedReports.findIndex((report) => {
      const waited = Date.parse(report.reported_at) - startedAt;
      return report.user_id === attempt.user_id && waited >= 0 &&
        waited <= LONGEST_WAIT_FOR_A_REPORT_MS;
    });
    return index === -1 ? undefined : unclaimedReports.splice(index, 1)[0];
  };

  const failedAttempts = attempts
    .toSorted((a, b) => Date.parse(a.created_at) - Date.parse(b.created_at))
    .flatMap((attempt): PaperFailure[] => {
      const cause = causeOf(attempt, now);
      if (cause === null) return [];
      const report = takeReportOf(attempt);
      return [{
        cause,
        release: report === undefined ? "unknown" : releaseOf(report),
        userId: attempt.user_id,
        at: new Date(attempt.created_at),
      }];
    });

  const refusedBeforeAnAttempt = unclaimedReports
    .filter(({ error_code }) => error_code !== NO_ANSWER_CODE)
    .map((report): PaperFailure => ({
      cause: report.error_code,
      release: releaseOf(report),
      userId: report.user_id,
      at: new Date(report.reported_at),
    }));

  return {
    explained: attempts.filter(({ status }) => status === "succeeded").length,
    unreadable:
      attempts.filter(({ status, error_code }) => status === "failed" && error_code === null)
        .length,
    failures: [...failedAttempts, ...refusedBeforeAnAttempt]
      .toSorted((a, b) => a.at.getTime() - b.at.getTime()),
    phonesWithoutAnAnswer: unclaimedReports
      .filter(({ error_code }) => error_code === NO_ANSWER_CODE).length,
    crashes: reports.filter(({ error_code }) => CRASH_CODES.has(error_code)).length,
  };
}
