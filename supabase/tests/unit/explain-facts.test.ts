import { assert, assertEquals, assertThrows } from "jsr:@std/assert@1";

import {
  countFormalWords,
  type ExplainedPage,
  foldForFacts,
  onDay,
  type PaperFacts,
  scoreFacts,
} from "../../tools/benchmark/explain-facts.ts";
import { explainLeg, withoutThinking } from "../../tools/benchmark/explain-legs.ts";
import { EXPLAIN_PAPERS } from "../../tools/benchmark/explain-papers.ts";

const PAGE: ExplainedPage = {
  status: "success",
  paper: { title: "فاتورة الكهربا" },
  explain: ["دي فاتورة كهربا لشهر سبتمبر."],
  todo: { required: true, text: "لازم تدفع ٤٥١.٤٧ جنيه." },
  date: { date: "2025-11-15", time: null, text: "آخر ميعاد للدفع ١٥ نوفمبر ٢٠٢٥" },
  caution: null,
  contact: null,
  place: null,
};

const FACTS: PaperFacts = {
  mustSay: [{ name: "total", anyOf: ["451.47"] }],
  mustNotSay: [{ name: "cut", anyOf: [/قطع|تتوقف/] }],
  dates: ["2025-11-15"],
  asksForSomething: true,
};

Deno.test("a page that says the facts and invents nothing is correct", () => {
  assertEquals(scoreFacts(PAGE, FACTS), {
    refused: false,
    missing: [],
    invented: [],
    dateOk: true,
    actionOk: true,
    formalWords: 0,
    correct: true,
  });
});

Deno.test("a missing fact is named", () => {
  const page = { ...PAGE, todo: { required: true, text: "لازم تدفع الفاتورة." } };

  const score = scoreFacts(page, FACTS);

  assertEquals(score.missing, ["total"]);
  assertEquals(score.correct, false);
});

Deno.test("an invented consequence is named", () => {
  const page = { ...PAGE, caution: { text: "لو ما دفعتش الكهربا هتتوقف." } };

  const score = scoreFacts(page, FACTS);

  assertEquals(score.invented, ["cut"]);
  assertEquals(score.correct, false);
});

Deno.test("a wrong date fails the page even when every phrase is right", () => {
  const page = { ...PAGE, date: { ...PAGE.date!, date: "2025-09-01" } };

  assertEquals(scoreFacts(page, FACTS).dateOk, false);
  assertEquals(scoreFacts(page, FACTS).correct, false);
});

Deno.test("a missing date card passes only when the paper allows none", () => {
  const page = { ...PAGE, date: null };

  assertEquals(scoreFacts(page, FACTS).dateOk, false);
  assertEquals(scoreFacts(page, { ...FACTS, dates: [null] }).dateOk, true);
});

Deno.test("a rule tied to one card ignores the others", () => {
  const rule = { name: "deadline", in: "caution", anyOf: ["اخر ميعاد"] } as const;

  assertEquals(scoreFacts(PAGE, { ...FACTS, mustNotSay: [rule] }).invented, []);
  assertEquals(
    scoreFacts(PAGE, { ...FACTS, mustNotSay: [{ ...rule, in: "date" }] }).invented,
    ["deadline"],
  );
});

Deno.test("refusing a paper is right only when it cannot be read", () => {
  const refused = { ...PAGE, status: "unsupported" as const };

  assertEquals(scoreFacts(refused, FACTS).correct, false);
  assertEquals(scoreFacts(refused, { ...FACTS, mayBeRefused: true }).correct, true);
});

Deno.test("the word for court is not mistaken for a verdict", () => {
  const court = EXPLAIN_PAPERS.find((paper) => paper.id === "court-notice")!;
  const says = (text: string) =>
    scoreFacts({ ...PAGE, explain: [text] }, court).invented.includes(
      "a consequence the paper does not state",
    );

  assertEquals(says("ده إعلان من محكمة الجيزة"), false);
  assertEquals(says("ممكن يطلع حكم ضدك"), true);
});

Deno.test("a number never matches inside a longer one", () => {
  const rule = { name: "fee", anyOf: ["150"] };
  const withAmount = (text: string) =>
    scoreFacts({ ...PAGE, todo: { required: true, text } }, { ...FACTS, mustSay: [rule] }).missing;

  assertEquals(withAmount("ادفع ١٥٠ جنيه"), []);
  assertEquals(withAmount("ادفع ١١٥٠ جنيه"), ["fee"]);
  assertEquals(withAmount("ادفع ١٥٠.٧٥ جنيه"), ["fee"]);
});

Deno.test("amounts match whatever separators and trailing zeros they carry", () => {
  assertEquals(foldForFacts("١٢,٥٠٠ جنيه"), "12500 جنيه");
  assertEquals(foldForFacts("٤٦١٫٧٠"), "461.7");
  assertEquals(foldForFacts("٥٠.٠٠"), "50");
});

Deno.test("a day matches by name and by number, and not as part of another day", () => {
  const says = (text: string) => onDay(1, 12).some((form) => form.test(foldForFacts(text)));

  assert(says("١ ديسمبر ٢٠٢٥"));
  assert(says("يوم ٠١/١٢/٢٠٢٥"));
  assert(!says("٣١ ديسمبر"));
  assert(!says("٣١/١٢/٢٠٢٥"));
  assert(!says("١/١/٢٠٢٥"));
});

Deno.test("formal words are counted whole, not inside other words", () => {
  assertEquals(countFormalWords("هذا إخطار ويرجى الحضور"), 1);
  assertEquals(countFormalWords("دي ورقة من البنك"), 0);
});

Deno.test("every paper can be scored and no two share an id", () => {
  const ids = EXPLAIN_PAPERS.map((paper) => paper.id);

  assertEquals(new Set(ids).size, ids.length);
  assert(ids.length >= 20);
  for (const paper of EXPLAIN_PAPERS) {
    assert(paper.mustSay.length > 0, paper.id);
    assert(paper.dates.length > 0, paper.id);
  }
});

Deno.test("thinking is switched off without losing the rest of the request", async () => {
  let sent: Record<string, unknown> = {};
  const fake: typeof fetch = (_input, init) => {
    sent = JSON.parse(String(init?.body));
    return Promise.resolve(new Response("{}"));
  };

  await withoutThinking(fake)("https://example.test", {
    method: "POST",
    body: JSON.stringify({ model: "m", max_tokens: 5 }),
  });

  assertEquals(sent, {
    model: "m",
    max_tokens: 5,
    chat_template_kwargs: { enable_thinking: false },
  });
});

Deno.test("a missing Cloudflare value is named and nothing else is said", () => {
  const environment = (values: Record<string, string>) => ({ get: (key: string) => values[key] });

  assertThrows(
    () => explainLeg("cloudflare", fetch, environment({})),
    Error,
    "CLOUDFLARE_ACCOUNT_ID is not set.",
  );
  assertThrows(
    () => explainLeg("cloudflare", fetch, environment({ CLOUDFLARE_ACCOUNT_ID: "abc" })),
    Error,
    "CLOUDFLARE_API_TOKEN is not set.",
  );
});
