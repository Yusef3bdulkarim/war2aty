import { assertEquals } from "jsr:@std/assert@1";

import type {
  PaperFailure,
  ServiceActivity,
} from "../../functions/_shared/alerts/service-activity.ts";
import { createServiceWatch } from "../../functions/_shared/alerts/service-watch.ts";

const AFTERNOON = new Date("2026-12-29T10:30:00Z");
const NINE_IN_THE_EVENING = new Date("2026-12-29T19:03:00Z");
const MINUTE_MS = 60_000;

const failure = (overrides: Partial<PaperFailure> = {}): PaperFailure => ({
  cause: "ANALYSIS_FAILED",
  release: "old",
  userId: "mona",
  at: new Date("2026-12-29T10:22:57Z"),
  ...overrides,
});

const QUIET: ServiceActivity = {
  explained: 0,
  unreadable: 0,
  failures: [],
  phonesWithoutAnAnswer: 0,
  crashes: 0,
};

interface Situation {
  readonly at?: Date;
  readonly activity?: Partial<ServiceActivity>;
  readonly analysisEnabled?: boolean;
  readonly explainEnabled?: boolean;
  readonly refusals?: number;
  readonly brokenActivity?: boolean;
}

function setup(situation: Situation) {
  const claimed = new Map<string, Date>();
  const sent: string[] = [];
  const failedChecks: unknown[] = [];
  let refusalsLeft = situation.refusals ?? 0;
  let instant = situation.at ?? AFTERNOON;

  const watch = createServiceWatch({
    store: {
      claim: (day, kind) => {
        const key = `${day}/${kind}`;
        if (claimed.has(key)) return Promise.resolve(false);
        claimed.set(key, instant);
        return Promise.resolve(true);
      },
      release: (day, kind) => {
        claimed.delete(`${day}/${kind}`);
        return Promise.resolve();
      },
      activitySince: () =>
        situation.brokenActivity
          ? Promise.reject(new Error("database is down"))
          : Promise.resolve({ ...QUIET, ...situation.activity }),
      lastFailureAlertAt: () => {
        const alerts = [...claimed].filter(([key]) =>
          key.includes("papers_failing_")
        );
        return Promise.resolve(alerts.at(-1)?.[1] ?? null);
      },
    },
    send: (text) => {
      if (refusalsLeft > 0) {
        refusalsLeft--;
        return Promise.reject(new Error("refused"));
      }
      sent.push(text);
      return Promise.resolve();
    },
    loadConfig: () =>
      Promise.resolve({
        analysisEnabled: situation.analysisEnabled ?? true,
        explainEnabled: situation.explainEnabled ?? true,
      }),
    now: () => instant,
    log: (event, fields) => {
      if (event === "service_watch.failed") failedChecks.push(fields?.check);
    },
  });

  return {
    watch,
    sent,
    failedChecks,
    minutesPass: (minutes: number) => {
      instant = new Date(instant.getTime() + minutes * MINUTE_MS);
    },
  };
}

const THREE_FAILURES = {
  failures: [
    failure(),
    failure(),
    failure({ cause: "TIMEOUT", release: "1.1.0" }),
  ],
};

Deno.test("two failures in an hour say nothing", async () => {
  const test = setup({ activity: { failures: [failure(), failure()] } });
  await test.watch();
  assertEquals(test.sent, []);
});

Deno.test("three failures in an hour say how many, who, when, why and in which version", async () => {
  const test = setup({ activity: THREE_FAILURES });
  await test.watch();
  assertEquals(test.sent, [
    [
      "ورقتي: 3 ورقات وقعوا في آخر ساعة، كلهم من شخص واحد.",
      "آخر واحدة الساعة 12:22 م.",
      "السبب:",
      "- الموديل ما طلعش شرح ينفع: 2",
      "- الشرح اتأخر عن وقته: 1",
      "النسخة:",
      "- النسخة القديمة: 2",
      "- نسخة 1.1.0: 1",
    ].join("\n"),
  ]);
});

Deno.test("failures that go on are told once an hour, not every check", async () => {
  const test = setup({ activity: THREE_FAILURES });
  await test.watch();
  test.minutesPass(40);
  await test.watch();
  assertEquals(test.sent.length, 1);
  test.minutesPass(20);
  await test.watch();
  assertEquals(test.sent.length, 2);
});

Deno.test("an alert Telegram refused is tried again at the next check", async () => {
  const test = setup({ activity: THREE_FAILURES, refusals: 1 });
  await test.watch();
  assertEquals([test.sent.length, test.failedChecks], [0, [
    "alertAboutFailures",
  ]]);
  test.minutesPass(10);
  await test.watch();
  assertEquals(test.sent.length, 1);
});

Deno.test("the daily report waits for nine in the evening and is sent once", async () => {
  const early = setup({ at: new Date("2026-12-29T18:59:00Z") });
  await early.watch();
  assertEquals(early.sent, []);

  const test = setup({ at: NINE_IN_THE_EVENING, activity: { explained: 5 } });
  await test.watch();
  test.minutesPass(10);
  await test.watch();
  assertEquals(test.sent, [
    "ورقتي: تقرير آخر 24 ساعة، الثلاثاء، 29 ديسمبر.\nاتشرح: 5\nوقع: 0",
  ]);
});

Deno.test("the daily report names everything that went wrong", async () => {
  const test = setup({
    at: NINE_IN_THE_EVENING,
    activity: {
      explained: 7,
      failures: [failure({ at: NINE_IN_THE_EVENING })],
      unreadable: 2,
      phonesWithoutAnAnswer: 3,
      crashes: 1,
    },
  });
  await test.watch();
  assertEquals(test.sent[0].split("\n").slice(1), [
    "اتشرح: 7",
    "وقع: 1",
    "السبب:",
    "- الموديل ما طلعش شرح ينفع: 1",
    "النسخة:",
    "- النسخة القديمة: 1",
    "ورق ما ينفعش يتشرح: 2",
    "موبايلات ما وصلهاش رد (غالبا النت): 3",
    "التطبيق نفسه وقع: 1",
  ]);
});

Deno.test("a closed service is told once a day, with which versions it stops", async () => {
  const newOnly = setup({ explainEnabled: false });
  await newOnly.watch();
  newOnly.minutesPass(10);
  await newOnly.watch();
  assertEquals(newOnly.sent, [
    "ورقتي: الشرح مقفول في النسخة الجديدة (explain_enabled). النسخة القديمة شغالة.",
  ]);

  const everything = setup({ analysisEnabled: false });
  await everything.watch();
  assertEquals(everything.sent, [
    "ورقتي: الشرح مقفول في كل النسخ (analysis_enabled). محدش يقدر يشرح ورقة لحد ما يتفتح.",
  ]);
});

Deno.test("one check that breaks does not silence the others", async () => {
  const test = setup({ brokenActivity: true, explainEnabled: false });
  await test.watch();
  assertEquals(test.sent.length, 1);
  assertEquals(test.failedChecks, ["alertAboutFailures"]);
});
