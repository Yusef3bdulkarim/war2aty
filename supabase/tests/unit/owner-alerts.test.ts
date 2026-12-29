import { assert, assertEquals } from "jsr:@std/assert@1";

import {
  createOwnerAlerts,
  type OwnerAlertKind,
  type OwnerAlertStore,
} from "../../functions/_shared/alerts/owner-alerts.ts";

const EVENING = new Date("2026-12-29T16:20:00Z");
const JUST_AFTER_CAIRO_MIDNIGHT = new Date("2026-12-29T22:05:00Z");

function setup(options: { explained?: number | null; refusals?: number; brokenStore?: boolean }) {
  const claimed = new Set<string>();
  const sent: string[] = [];
  const logged: { event: string; kind: unknown }[] = [];
  const running: Promise<void>[] = [];
  let explained = options.explained ?? null;
  let refusalsLeft = options.refusals ?? 0;
  let instant = EVENING;

  const store: OwnerAlertStore = {
    papersExplainedOn: () =>
      options.brokenStore
        ? Promise.reject(new Error("database is down"))
        : Promise.resolve(explained),
    claim: (day: string, kind: OwnerAlertKind) => {
      const key = `${day}/${kind}`;
      if (claimed.has(key)) return Promise.resolve(false);
      claimed.add(key);
      return Promise.resolve(true);
    },
    release: (day, kind) => {
      claimed.delete(`${day}/${kind}`);
      return Promise.resolve();
    },
  };
  const alerts = createOwnerAlerts({
    store,
    send: (text) => {
      if (refusalsLeft > 0) {
        refusalsLeft--;
        return Promise.reject(new Error("refused"));
      }
      sent.push(text);
      return Promise.resolve();
    },
    now: () => instant,
    runInBackground: (work) => running.push(work),
    log: (event, fields) => logged.push({ event, kind: fields?.kind }),
  });

  return {
    alerts,
    sent,
    logged,
    settle: () => Promise.all(running),
    explain: (count: number) => explained = count,
    moveTo: (next: Date) => instant = next,
  };
}

Deno.test("nothing is said before four fifths of the day are used", async () => {
  const test = setup({ explained: 399 });

  test.alerts.paperExplained(500);
  await test.settle();

  assertEquals(test.sent, []);
});

Deno.test("four fifths of the day used says how many papers are left", async () => {
  const test = setup({ explained: 400 });

  test.alerts.paperExplained(500);
  await test.settle();

  assertEquals(test.sent, ["ورقتي: اتشرح 400 ورقة من 500 النهارده. فاضل 100."]);
});

Deno.test("the near warning is sent once a day, however many papers follow", async () => {
  const test = setup({ explained: 400 });

  for (const count of [400, 401, 402]) {
    test.explain(count);
    test.alerts.paperExplained(500);
  }
  await test.settle();

  assertEquals(test.sent.length, 1);
});

Deno.test("a new Cairo day may warn again", async () => {
  const test = setup({ explained: 450 });

  test.alerts.paperExplained(500);
  await test.settle();
  test.moveTo(JUST_AFTER_CAIRO_MIDNIGHT);
  test.alerts.paperExplained(500);
  await test.settle();

  assertEquals(test.sent.length, 2);
});

Deno.test("with no cap there is no share of the day to warn about", async () => {
  const test = setup({ explained: 9_000 });

  test.alerts.paperExplained(null);
  await test.settle();

  assertEquals(test.sent, []);
});

Deno.test("our cap reached says when, after how many papers, and when it returns", async () => {
  const test = setup({ explained: 500 });

  test.alerts.serviceUsedUp("our_cap", 500);
  await test.settle();

  assertEquals(test.sent.length, 1);
  assert(/الساعة 6:20\s?م، بعد 500 ورقة/.test(test.sent[0]), test.sent[0]);
  assert(test.sent[0].includes("وصلنا للحد اللي إحنا حاطينه (500)"));
});

Deno.test("the models used up says that raising the cap will not help", async () => {
  const test = setup({ explained: 310 });

  test.alerts.serviceUsedUp("models", 500);
  await test.settle();

  assert(test.sent[0].includes("بعد 310 ورقة"));
  assert(test.sent[0].includes("الموديلات نفسها خلصت يومها"));
});

Deno.test("many refused people make one used-up alert, and the near one is separate", async () => {
  const test = setup({ explained: 500 });

  test.alerts.paperExplained(500);
  for (let person = 0; person < 5; person++) test.alerts.serviceUsedUp("our_cap", 500);
  await test.settle();

  assertEquals(test.sent.length, 2);
});

Deno.test("an alert that was refused is tried again by the next person", async () => {
  const test = setup({ explained: 500, refusals: 1 });

  test.alerts.serviceUsedUp("our_cap", 500);
  await test.settle();
  assertEquals(test.logged, [{ event: "owner_alert.failed", kind: "used_up" }]);

  test.alerts.serviceUsedUp("our_cap", 500);
  await test.settle();

  assertEquals(test.sent.length, 1);
});

Deno.test("a broken database never reaches the person's request", async () => {
  const test = setup({ brokenStore: true });

  test.alerts.paperExplained(500);
  test.alerts.serviceUsedUp("models", 500);
  await test.settle();

  assertEquals(test.sent, []);
  assertEquals(test.logged.map((line) => line.event), ["owner_alert.failed", "owner_alert.failed"]);
});
