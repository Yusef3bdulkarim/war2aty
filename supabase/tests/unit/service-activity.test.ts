import { assertEquals } from "jsr:@std/assert@1";

import {
  type AttemptRow,
  type ReportRow,
  STOPPED_HALFWAY,
  summariseActivity,
} from "../../functions/_shared/alerts/service-activity.ts";

const NOW = new Date("2026-12-29T12:00:00Z");

const attempt = (overrides: Partial<AttemptRow> = {}): AttemptRow => ({
  user_id: "mona",
  status: "failed",
  error_code: "ANALYSIS_FAILED",
  created_at: "2026-12-29T11:30:00Z",
  expires_at: "2026-12-29T11:31:00Z",
  ...overrides,
});

const report = (overrides: Partial<ReportRow> = {}): ReportRow => ({
  user_id: "mona",
  error_code: "ANALYSIS_SERVICE",
  stage: "analyze",
  app_version: null,
  reported_at: "2026-12-29T11:30:05Z",
  ...overrides,
});

const releasesAndCauses = (attempts: AttemptRow[], reports: ReportRow[]) =>
  summariseActivity(attempts, reports, NOW).failures.map((
    { release, cause },
  ) => [release, cause]);

Deno.test("explained papers and papers nobody could explain are not failures", () => {
  const activity = summariseActivity(
    [
      attempt({ status: "succeeded", error_code: null }),
      attempt({ error_code: null }),
    ],
    [],
    NOW,
  );
  assertEquals(activity, {
    explained: 1,
    unreadable: 1,
    failures: [],
    phonesWithoutAnAnswer: 0,
    crashes: 0,
  });
});

Deno.test("a failure and the phone's report of it are one failure, with its version", () => {
  assertEquals(releasesAndCauses([attempt()], [report()]), [[
    "old",
    "ANALYSIS_FAILED",
  ]]);
  assertEquals(
    releasesAndCauses([attempt()], [
      report({ stage: "explain", app_version: "1.1.0" }),
    ]),
    [["1.1.0", "ANALYSIS_FAILED"]],
  );
});

Deno.test("a failure no phone reported has an unknown version", () => {
  assertEquals(releasesAndCauses([attempt()], [report({ user_id: "samir" })]), [
    ["unknown", "ANALYSIS_FAILED"],
    ["old", "ANALYSIS_SERVICE"],
  ]);
});

Deno.test("a request refused before it became an attempt is still a failure", () => {
  assertEquals(
    releasesAndCauses([], [report({ app_version: "1.1.0", stage: "explain" })]),
    [
      ["1.1.0", "ANALYSIS_SERVICE"],
    ],
  );
});

Deno.test("the old version failing to read the photo is a failure", () => {
  assertEquals(
    releasesAndCauses([], [
      report({ stage: "ocr", error_code: "ONLINE_OCR_UNAVAILABLE" }),
    ]),
    [["old", "ONLINE_OCR_UNAVAILABLE"]],
  );
});

Deno.test("an attempt nobody finished is a failure once its time is over", () => {
  const abandoned = attempt({ status: "reserved", error_code: null });
  const stillRunning = attempt({
    status: "reserved",
    error_code: null,
    expires_at: "2026-12-29T12:00:30Z",
  });
  assertEquals(releasesAndCauses([abandoned, stillRunning], []), [[
    "unknown",
    STOPPED_HALFWAY,
  ]]);
  assertEquals(
    releasesAndCauses([attempt({ status: "expired", error_code: null })], []),
    [
      ["unknown", STOPPED_HALFWAY],
    ],
  );
});

Deno.test("a phone that waited in vain and a crash are counted apart from failures", () => {
  const activity = summariseActivity([], [
    report({ error_code: "REQUEST_TIMEOUT", stage: "ocr" }),
    report({ error_code: "UNCAUGHT_FLUTTER_ERROR", stage: null }),
    report({ error_code: "NO_INTERNET" }),
    report({ error_code: "CAMERA_PERMISSION" }),
  ], NOW);
  assertEquals(activity.failures, []);
  assertEquals(activity.phonesWithoutAnAnswer, 1);
  assertEquals(activity.crashes, 1);
});
