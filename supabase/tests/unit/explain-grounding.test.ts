/**
 * F36-T12 · Tests for grounding, dedupe and the page cap.
 *
 * Every test drives `groundExplanation` with a reading and a model answer and
 * asserts what survives. The reading is the only source of truth, exactly as
 * in production.
 */

import { assert, assertEquals, assertStringIncludes } from "jsr:@std/assert@1";

import {
  EMPTY_EXPLAIN_TEXT,
  EMPTY_TODO_TEXT,
  groundExplanation,
  pageLength,
} from "../../functions/_shared/validators/explain-grounding.ts";
import {
  EXPLAIN_PAGE_MAX_CHARS,
  type ModelExplanation,
} from "../../functions/_shared/schemas/explain-output.schema.ts";

const READING = [
  "مدرسة النور",
  "دعوة اجتماع أولياء الأمور",
  "يوم 20/11/2026 الساعة 10:00 صباحاً",
  "للاستفسار اتصل على ٠٤٥٣٣١٢٢٤٤",
  "رسوم الكتب 150 جنيه",
  "شارع الجمهورية - دمنهور",
].join("\n");

const BASE: ModelExplanation = {
  status: "success",
  paper: { title: "جواب من مدرسة النور" },
  explain: ["دي ورقة من مدرسة النور لولي أمر الطالب."],
  todo: { required: true, text: "روح الاجتماع وخد معاك بطاقتك." },
  date: { date: "2026-11-20", time: "10:00", text: "اجتماع أولياء الأمور يوم 20/11/2026" },
  caution: null,
  contact: { name: "مدرسة النور", phone: "0453312244" },
  place: { text: "شارع الجمهورية، دمنهور" },
};

const ground = (overrides: Partial<ModelExplanation> = {}, reading = READING) =>
  groundExplanation({ ...BASE, ...overrides }, reading);

// ── a clean answer is left alone ──────────────────────────────────────────

Deno.test("a fully grounded explanation passes through as success", () => {
  const { explanation, report } = ground();
  assertEquals(explanation, BASE);
  assertEquals(report, {
    ungroundedPhones: 0,
    ungroundedAmounts: 0,
    ungroundedDates: 0,
    ungroundedTimes: 0,
    duplicateSentences: 0,
    labelsCleaned: 0,
    medicalClaimsRemoved: 0,
    referralsAdded: 0,
    dateTextsRebuilt: 0,
    paragraphsTrimmed: 0,
    fitsPage: true,
  });
});

Deno.test("unsupported is returned untouched", () => {
  const model = { ...BASE, status: "unsupported" as const };
  assertEquals(groundExplanation(model, "").explanation, model);
});

// ── phone ─────────────────────────────────────────────────────────────────

Deno.test("an invented phone number is dropped and the status becomes partial", () => {
  const { explanation, report } = ground({ contact: { name: "المدرسة", phone: "0199999999" } });
  assertEquals(explanation.contact, null);
  assertEquals(explanation.status, "partial");
  assertEquals(report.ungroundedPhones, 1);
});

Deno.test("a phone printed in Arabic-Indic digits is grounded", () => {
  // The page prints ٠٤٥٣٣١٢٢٤٤; the model wrote ASCII.
  assertEquals(ground().explanation.contact?.phone, "0453312244");
});

Deno.test("a phone the model wrote in Arabic-Indic digits is normalised to ASCII", () => {
  const { explanation } = ground({ contact: { name: "المدرسة", phone: "٠٤٥٣٣١٢٢٤٤" } });
  assertEquals(explanation.contact?.phone, "0453312244");
  assertEquals(explanation.status, "success");
});

Deno.test("an invented phone inside a sentence drops that sentence", () => {
  const { explanation, report } = ground({
    explain: ["دي ورقة من المدرسة.", "كلم المدرسة على 01012345678 لو محتاج."],
  });
  assertEquals(explanation.explain, ["دي ورقة من المدرسة."]);
  assertEquals(report.ungroundedPhones, 1);
  assertEquals(explanation.status, "partial");
});

// ── amount ────────────────────────────────────────────────────────────────

Deno.test("an invented amount in todo is dropped by sentence", () => {
  const { explanation, report } = ground({
    todo: { required: true, text: "ادفع 900 جنيه. وخد بطاقتك معاك." },
  });
  assertEquals(explanation.todo.text, "وخد بطاقتك معاك.");
  assertEquals(report.ungroundedAmounts, 1);
  assertEquals(explanation.status, "partial");
});

Deno.test("an amount that is on the page survives", () => {
  const { explanation, report } = ground({
    todo: { required: true, text: "ادفع 150 جنيه رسوم الكتب." },
  });
  assertEquals(explanation.todo.text, "ادفع 150 جنيه رسوم الكتب.");
  assertEquals(report.ungroundedAmounts, 0);
  assertEquals(explanation.status, "success");
});

Deno.test("an amount written before its currency word is checked too", () => {
  const { report } = ground({ todo: { required: true, text: "ادفع جنيه 700 للمدرسة." } });
  assertEquals(report.ungroundedAmounts, 1);
});

Deno.test("a bare count is not an amount", () => {
  // «وفيها 4 أدوية» is the approved prescription line and must survive.
  const { explanation } = ground({ explain: ["دي روشتة وفيها 4 أدوية."] }, "روشتة طبية");
  assertEquals(explanation.explain, ["دي روشتة وفيها 4 أدوية."]);
});

Deno.test("when grounding empties todo a fixed line stands in", () => {
  const { explanation } = ground({ todo: { required: true, text: "ادفع 900 جنيه." } });
  assertEquals(explanation.todo.text, EMPTY_TODO_TEXT);
  assertEquals(explanation.todo.required, true);
});

Deno.test("when grounding empties explain a fixed line stands in", () => {
  const { explanation } = ground({ explain: ["ادفع 900 جنيه."] });
  assertEquals(explanation.explain, [EMPTY_EXPLAIN_TEXT]);
});

// ── date ──────────────────────────────────────────────────────────────────

Deno.test("a date that is on the page survives, printed day-first", () => {
  const { explanation, report } = ground();
  assertEquals(explanation.date, BASE.date);
  assertEquals(report.ungroundedDates, 0);
});

Deno.test("an invented date drops the whole card", () => {
  const { explanation, report } = ground({
    date: { date: "2026-12-25", time: null, text: "اجتماع" },
  });
  assertEquals(explanation.date, null);
  assertEquals(report.ungroundedDates, 1);
  assertEquals(explanation.status, "partial");
});

Deno.test("a missing year is not assumed: the date must be present with its year", () => {
  const { explanation } = ground({ date: { date: "2027-11-20", time: null, text: "اجتماع" } });
  assertEquals(explanation.date, null);
});

Deno.test("a time the page does not print is dropped, the date stays", () => {
  const { explanation, report } = ground({
    date: { date: "2026-11-20", time: "17:45", text: "اجتماع" },
  });
  assertEquals(explanation.date?.date, "2026-11-20");
  assertEquals(explanation.date?.time, null);
  assertEquals(report.ungroundedTimes, 1);
  assertEquals(explanation.status, "partial");
});

Deno.test("a date card whose text is only a label is rebuilt from the grounded date", () => {
  const { explanation } = ground({ date: { date: "2026-11-20", time: null, text: "التاريخ" } });
  assertEquals(explanation.date, {
    date: "2026-11-20",
    time: null,
    text: "التاريخ: ٢٠ نوفمبر ٢٠٢٦",
  });
});

Deno.test("a rebuilt date text is counted in the report and does not make the status partial", () => {
  const { explanation, report } = ground({
    date: { date: "2026-11-20", time: null, text: "التاريخ" },
  });
  assertEquals(report.dateTextsRebuilt, 1);
  assertEquals(explanation.status, "success");
});

Deno.test("a rebuilt date text carries the grounded time with its part of the day", () => {
  const { explanation } = ground({
    date: { date: "2026-11-20", time: "10:00", text: "اجتماع أولياء الأمور" },
  });
  assertEquals(explanation.date?.text, "اجتماع أولياء الأمور: ٢٠ نوفمبر ٢٠٢٦ الساعة ١٠ الصبح");
});

Deno.test("a rebuilt time keeps its minutes after a colon", () => {
  const reading = "ميعاد الكشف 20/11/2026 الساعة 16:30";
  const { explanation } = ground(
    { date: { date: "2026-11-20", time: "16:30", text: "ميعاد الكشف" } },
    reading,
  );
  assertEquals(explanation.date?.text, "ميعاد الكشف: ٢٠ نوفمبر ٢٠٢٦ الساعة ٤:٣٠ العصر");
});

for (
  const [time, words] of [
    ["05:00", "الساعة ٥ الصبح"],
    ["11:59", "الساعة ١١:٥٩ الصبح"],
    ["12:00", "الساعة ١٢ الضهر"],
    ["14:59", "الساعة ٢:٥٩ الضهر"],
    ["15:00", "الساعة ٣ العصر"],
    ["17:59", "الساعة ٥:٥٩ العصر"],
    ["18:00", "الساعة ٦ بالليل"],
    ["00:00", "الساعة ١٢ بالليل"],
    ["04:59", "الساعة ٤:٥٩ بالليل"],
  ]
) {
  Deno.test(`a rebuilt ${time} is spoken as «${words}»`, () => {
    const reading = `ميعاد 20/11/2026 الساعة ${time}`;
    const { explanation } = ground(
      { date: { date: "2026-11-20", time, text: "الميعاد:" } },
      reading,
    );
    assertEquals(explanation.date?.text, `٢٠ نوفمبر ٢٠٢٦ ${words}`);
  });
}

Deno.test("a label ending in a colon is not given a second one", () => {
  const { explanation } = ground({
    date: { date: "2026-11-20", time: null, text: "تاريخ الخطاب:" },
  });
  assertEquals(explanation.date?.text, "تاريخ الخطاب: ٢٠ نوفمبر ٢٠٢٦");
});

Deno.test("a date text that names the month is left as written", () => {
  const { explanation, report } = ground({
    date: { date: "2026-11-20", time: null, text: "الاجتماع يوم عشرين نوفمبر" },
  });
  assertEquals(explanation.date?.text, "الاجتماع يوم عشرين نوفمبر");
  assertEquals(report.dateTextsRebuilt, 0);
});

Deno.test("a date text written in Arabic-Indic digits is left as written", () => {
  const { explanation } = ground({
    date: { date: "2026-11-20", time: null, text: "الاجتماع يوم ٢٠ / ١١" },
  });
  assertEquals(explanation.date?.text, "الاجتماع يوم ٢٠ / ١١");
});

for (
  const [what, text] of [
    ["day", "آخر ميعاد ٢١ نوفمبر ٢٠٢٦"],
    ["month", "آخر ميعاد ٢٠ أكتوبر ٢٠٢٦"],
    ["year", "آخر ميعاد ٢٠ نوفمبر ٢٠٢٥"],
  ]
) {
  Deno.test(`a date text whose ${what} contradicts the grounded date is rebuilt from it`, () => {
    const { explanation, report } = ground({
      date: { date: "2026-11-20", time: null, text },
    });
    assertEquals(explanation.date?.text, "٢٠ نوفمبر ٢٠٢٦");
    assertEquals(report.dateTextsRebuilt, 1);
  });
}

Deno.test("a date text that agrees with the grounded date keeps its own words", () => {
  const text = "الاجتماع يوم ٢٠ نوفمبر ٢٠٢٦ الساعة ١٠ الصبح";
  const { explanation, report } = ground({
    date: { date: "2026-11-20", time: "10:00", text },
  });
  assertEquals(explanation.date?.text, text);
  assertEquals(report.dateTextsRebuilt, 0);
});

for (
  const printed of ["3:00 م", "٣:٠٠ مساءً", "3 العصر", "الساعة:3 عصراً", "3:00 PM", "15:00"]
) {
  Deno.test(`15:00 stands on a paper that prints «${printed}»`, () => {
    const { explanation } = ground(
      { date: { date: "2026-11-20", time: "15:00", text: "الاجتماع ٢٠ نوفمبر الساعة ٣ العصر" } },
      `اجتماع يوم 20/11/2026 ${printed}\nللاستفسار ٠٤٥٣٣١٢٢٤٤`,
    );
    assertEquals(explanation.date, {
      date: "2026-11-20",
      time: "15:00",
      text: "الاجتماع ٢٠ نوفمبر الساعة ٣ العصر",
    });
    assertEquals(explanation.status, "success");
  });
}

for (const printed of ["3:00 ص", "3:00 صباحاً", "الساعة 3", "3:00", "13:00"]) {
  Deno.test(`15:00 is dropped on a paper that prints «${printed}»`, () => {
    const { explanation, report } = ground(
      { date: { date: "2026-11-20", time: "15:00", text: "الاجتماع ٢٠ نوفمبر" } },
      `اجتماع يوم 20/11/2026 ${printed}`,
    );
    assertEquals(explanation.date?.time, null);
    assertEquals(report.ungroundedTimes, 1);
  });
}

Deno.test("an hour in the date text goes with the time that was dropped", () => {
  const { explanation } = ground({
    date: { date: "2026-11-20", time: "18:00", text: "الاجتماع ٢٠ نوفمبر الساعة ٦ بالليل" },
  });
  assertEquals(explanation.date?.text, "٢٠ نوفمبر ٢٠٢٦");
});

Deno.test("an hour in the date text that contradicts the grounded time is rebuilt from it", () => {
  const { explanation } = ground({
    date: { date: "2026-11-20", time: "10:00", text: "الاجتماع ٢٠ نوفمبر الساعة ١٠ بالليل" },
  });
  assertEquals(explanation.date?.text, "٢٠ نوفمبر ٢٠٢٦ الساعة ١٠ الصبح");
});

Deno.test("an hour the page does not print is removed even when the model gave no time", () => {
  const { explanation } = ground({
    date: { date: "2026-11-20", time: null, text: "الاجتماع ٢٠ نوفمبر الساعة ٤" },
  });
  assertEquals(explanation.date?.text, "٢٠ نوفمبر ٢٠٢٦");
});

Deno.test("the end of a printed time range keeps the date text as written", () => {
  const text = "الاجتماع ٢٠ نوفمبر من الساعة ١٠ الصبح لحد الساعة ١٢ الضهر";
  const { explanation } = ground(
    { date: { date: "2026-11-20", time: "10:00", text } },
    "اجتماع 20/11/2026 من 10:00 ص الى 12:00 م",
  );
  assertEquals(explanation.date?.text, text);
});

for (
  const [written, spoken] of [
    ["الاجتماع ٢٠ نوفمبر الساعة ٤ مساءً", "الاجتماع ٢٠ نوفمبر الساعة ٤ العصر"],
    ["الاجتماع ٢٠ نوفمبر الساعة 4:00 م", "الاجتماع ٢٠ نوفمبر الساعة 4 العصر"],
    ["الاجتماع ٢٠ نوفمبر الساعة 16:00", "الاجتماع ٢٠ نوفمبر الساعة 4 العصر"],
    ["الاجتماع ٢٠ نوفمبر ٤ مساءًا في المدرسة", "الاجتماع ٢٠ نوفمبر الساعة ٤ العصر في المدرسة"],
    ["الاجتماع 20/11/2026 الساعة ٤ مساءً.", "الاجتماع 20/11/2026 الساعة ٤ العصر."],
  ]
) {
  Deno.test(`«${written}» says the hour in the words of the card`, () => {
    const { explanation, report } = ground(
      { date: { date: "2026-11-20", time: "16:00", text: written } },
      "اجتماع يوم 20/11/2026 الساعة 4:00 مساءً",
    );
    assertEquals(explanation.date?.text, spoken);
    assertEquals(report.dateTextsRebuilt, 0);
  });
}

Deno.test("every card the voice reads says the hour in the words of the date card", () => {
  const { explanation } = ground(
    {
      explain: ["المدرسة عاملة اجتماع الساعة 4:00 مساءً."],
      todo: { required: true, text: "روح الاجتماع الساعة 4:00 مساءً في المكتبة." },
      date: { date: "2026-11-20", time: "16:00", text: "الاجتماع ٢٠ نوفمبر" },
      caution: { text: "الباب بيتقفل الساعة ٤ مساءً." },
    },
    "اجتماع 20/11/2026 الساعة 4:00 مساءً",
  );
  assertEquals(explanation.explain, ["المدرسة عاملة اجتماع الساعة 4 العصر."]);
  assertEquals(explanation.todo.text, "روح الاجتماع الساعة 4 العصر في المكتبة.");
  assertEquals(explanation.caution?.text, "الباب بيتقفل الساعة ٤ العصر.");
});

Deno.test("with no hour on the date card the paper's own words stay", () => {
  const text = "روح الاجتماع الساعة 4:00 مساءً.";
  const { explanation } = ground(
    {
      todo: { required: true, text },
      date: { date: "2026-11-20", time: null, text: "الاجتماع ٢٠ نوفمبر" },
    },
    "اجتماع 20/11/2026 الساعة 4:00 مساءً",
  );
  assertEquals(explanation.todo.text, text);
});

Deno.test("only the hour of the card is reworded, not the end of its range", () => {
  const { explanation } = ground(
    {
      date: {
        date: "2026-11-20",
        time: "16:00",
        text: "الاجتماع ٢٠ نوفمبر من ٤ مساءً لحد ٦ مساءً",
      },
    },
    "اجتماع 20/11/2026 من 4:00 مساءً الى 6:00 مساءً",
  );
  assertEquals(
    explanation.date?.text,
    "الاجتماع ٢٠ نوفمبر من الساعة ٤ العصر لحد ٦ مساءً",
  );
});

Deno.test("an hour with no part of the day beside it is left as written", () => {
  const text = "الاجتماع ٢٠ نوفمبر الساعة ٤ بعد صلاة العصر";
  const { explanation } = ground(
    { date: { date: "2026-11-20", time: "16:00", text } },
    "اجتماع 20/11/2026 الساعة 4:00 مساءً",
  );
  assertEquals(explanation.date?.text, text);
});

Deno.test("a sentence that repeats the date text is still removed after its hour is reworded", () => {
  const repeated = "الاجتماع ٢٠ نوفمبر الساعة ٤ مساءً.";
  const { explanation } = ground(
    {
      explain: ["دي ورقة من المدرسة.", repeated],
      date: { date: "2026-11-20", time: "16:00", text: repeated },
    },
    "اجتماع 20/11/2026 الساعة 4:00 مساءً",
  );
  assertEquals(explanation.explain, ["دي ورقة من المدرسة."]);
});

Deno.test("a day before a month whose name starts like an evening mark is not an hour", () => {
  const text = "آخر ميعاد ٢٠ مارس ٢٠٢٧";
  const { explanation } = ground(
    { date: { date: "2027-03-20", time: null, text } },
    "آخر ميعاد 20/3/2027",
  );
  assertEquals(explanation.date?.text, text);
});

Deno.test("a malformed date is dropped, not repaired", () => {
  const { explanation } = ground({ date: { date: "next Tuesday", time: null, text: "x" } });
  assertEquals(explanation.date, null);
});

Deno.test("an ISO date in prose that is on the page is not mistaken for a phone", () => {
  const { explanation, report } = ground({
    explain: ["الاجتماع يوم 2026-11-20 في المدرسة."],
  });
  assertEquals(explanation.explain, ["الاجتماع يوم 2026-11-20 في المدرسة."]);
  assertEquals(report.ungroundedPhones, 0);
  assertEquals(report.ungroundedDates, 0);
});

Deno.test("an invented date in prose drops that sentence", () => {
  const { explanation, report } = ground({
    explain: ["دي ورقة من المدرسة.", "آخر ميعاد 5/1/2027 للرد."],
  });
  assertEquals(explanation.explain, ["دي ورقة من المدرسة."]);
  assertEquals(report.ungroundedDates, 1);
});

// ── repetition ────────────────────────────────────────────────────────────

Deno.test("a sentence repeated across two cards is stripped once, from explain", () => {
  const repeated = "روح الاجتماع وخد معاك بطاقتك.";
  const { explanation, report } = ground({
    explain: ["دي ورقة من المدرسة. " + repeated],
    todo: { required: true, text: repeated },
  });
  assertEquals(explanation.explain, ["دي ورقة من المدرسة."]);
  assertEquals(explanation.todo.text, repeated);
  assertEquals(report.duplicateSentences, 1);
  assertEquals(explanation.status, "success");
});

Deno.test("a repeat that differs only in punctuation and spacing is still a repeat", () => {
  const { report, explanation } = ground({
    explain: ["روح   الاجتماع وخد معاك بطاقتك"],
    todo: { required: true, text: "روح الاجتماع وخد معاك بطاقتك." },
  });
  assertEquals(report.duplicateSentences, 1);
  assertEquals(explanation.explain, [EMPTY_EXPLAIN_TEXT]);
});

Deno.test("a caution that only repeats todo becomes null", () => {
  const { explanation } = ground({
    caution: { text: "روح الاجتماع وخد معاك بطاقتك." },
    todo: { required: true, text: "روح الاجتماع وخد معاك بطاقتك." },
  });
  assertEquals(explanation.caution, null);
});

Deno.test("a sentence repeated inside explain is kept once", () => {
  const { explanation, report } = ground({
    explain: ["دي ورقة من المدرسة.", "دي ورقة من المدرسة."],
  });
  assertEquals(explanation.explain, ["دي ورقة من المدرسة."]);
  assertEquals(report.duplicateSentences, 1);
});

// ── labels ────────────────────────────────────────────────────────────────

Deno.test("a heading the app owns is stripped and counted", () => {
  const { explanation, report } = ground({
    explain: ["الشرح: دي ورقة من المدرسة."],
    todo: { required: true, text: "**المطلوب:** روح الاجتماع." },
  });
  assertEquals(explanation.explain, ["دي ورقة من المدرسة."]);
  assertEquals(explanation.todo.text, "روح الاجتماع.");
  assertEquals(report.labelsCleaned, 2);
});

Deno.test("a colon in the middle of a sentence is prose, not a label", () => {
  const text = "خد معاك: بطاقتك وكراسة الواجب.";
  assertEquals(ground({ todo: { required: true, text } }).explanation.todo.text, text);
});

// ── the page cap ──────────────────────────────────────────────────────────

Deno.test("a 1,200-character response is driven to 850 with todo and date intact", () => {
  const paragraph = (n: number) => `${"ا".repeat(270)} ${n}.`;
  const model: ModelExplanation = {
    ...BASE,
    explain: [1, 2, 3, 4].map(paragraph),
    caution: { text: "بلّغ المدرسة قبل الميعاد." },
  };
  assert(pageLength(model) > 1_000);

  const { explanation, report } = groundExplanation(model, READING);
  assert(pageLength(explanation) <= EXPLAIN_PAGE_MAX_CHARS);
  assertEquals(report.fitsPage, true);
  assert(report.paragraphsTrimmed > 0);
  // The LAST paragraphs went; the first stays.
  assertEquals(explanation.explain[0], paragraph(1));
  assert(!explanation.explain.includes(paragraph(4)));
  // What the user acts on is untouched.
  assertEquals(explanation.todo, model.todo);
  assertEquals(explanation.date, model.date);
  assertEquals(explanation.caution, model.caution);
  assertEquals(explanation.contact, model.contact);
});

Deno.test("trimming for length does not make the status partial", () => {
  const model: ModelExplanation = {
    ...BASE,
    explain: [1, 2, 3, 4].map((n) => `${"ا".repeat(210)} ${n}.`),
  };
  assertEquals(groundExplanation(model, READING).explanation.status, "success");
});

Deno.test("when nothing is left to trim the page is reported as not fitting", () => {
  const model: ModelExplanation = {
    ...BASE,
    todo: { required: true, text: "ب".repeat(900) },
  };
  const { explanation, report } = groundExplanation(model, READING);
  assertEquals(report.fitsPage, false);
  assertEquals(explanation.explain.length, 1);
  assertEquals(explanation.todo.text, model.todo.text);
});

Deno.test("a page already under the cap loses no paragraph", () => {
  const model: ModelExplanation = { ...BASE, explain: ["أ.", "ب.", "ج."] };
  assertEquals(groundExplanation(model, READING).explanation.explain, ["أ.", "ب.", "ج."]);
});

// ── privacy ───────────────────────────────────────────────────────────────

Deno.test("the report holds counts and a boolean, never a value from the page", () => {
  const { report } = ground({
    contact: { name: "x", phone: "0199999999" },
    todo: { required: true, text: "ادفع 900 جنيه." },
  });
  for (const value of Object.values(report)) {
    assert(typeof value === "number" || typeof value === "boolean");
  }
  const text = JSON.stringify(report);
  assert(!text.includes("0199999999"));
  assert(!text.includes("900"));
  assertStringIncludes(text, "ungroundedPhones");
});

const PERIOD_READING = [
  "مكتب التموين",
  "الحضور خلال الفترة من ١/١٢/٢٠٢٥ حتى ٣١/١٢/٢٠٢٥",
  "تاريخ الإصدار ١٥/١١/٢٠٢٥",
].join("\n");

const periodText = (text: string) =>
  ground({ date: { date: "2025-12-01", time: null, text } }, PERIOD_READING).explanation.date?.text;

Deno.test("a period keeps both of its ends when the paper prints them", () => {
  for (
    const text of [
      "ميعاد التحديث من ١ ديسمبر ٢٠٢٥ لحد ٣١ ديسمبر ٢٠٢٥",
      "تروح من ١/١٢/٢٠٢٥ لحد ٣١/١٢/٢٠٢٥",
      "تروح من ١ لحد ٣١ ديسمبر ٢٠٢٥",
      "تروح من ١ ديسمبر لحد ٣١ ديسمبر",
    ]
  ) {
    assertEquals(periodText(text), text);
  }
});

Deno.test("a second date the paper does not print is still removed", () => {
  assertEquals(periodText("تروح من ١ ديسمبر ٢٠٢٥ لحد ٢٨ ديسمبر ٢٠٢٥"), "١ ديسمبر ٢٠٢٥");
  assertEquals(periodText("تروح من ١ ديسمبر ٢٠٢٥ لحد ٣١ ديسمبر ٢٠٢٦"), "١ ديسمبر ٢٠٢٥");
});

Deno.test("a text that names only another date of the paper is rebuilt", () => {
  assertEquals(periodText("آخر ميعاد ٣١ ديسمبر ٢٠٢٥"), "١ ديسمبر ٢٠٢٥");
});

Deno.test("a period across two days and two hours is kept", () => {
  const reading = "قطع المياه من الساعة ١٠ مساءً يوم ٢٢/١/٢٠٢٦ وحتى الساعة ٨ صباحاً يوم ٢٣/١/٢٠٢٦";
  const text =
    "الميه هتقطع من الساعة ١٠ بالليل يوم ٢٢ يناير ٢٠٢٦ لحد الساعة ٨ الصبح يوم ٢٣ يناير ٢٠٢٦";

  const { explanation } = ground({ date: { date: "2026-01-22", time: "22:00", text } }, reading);

  assertEquals(explanation.date, { date: "2026-01-22", time: "22:00", text });
});

Deno.test("an amount read with a comma for its piastres still counts as printed", () => {
  const page = "الإجمالي: ٤٥١,٤٧ جنيه والمصاريف ١٢,٥٠٠ جنيه";
  const todo = (text: string) =>
    ground({ todo: { required: true, text }, date: null, contact: null }, page).explanation.todo
      .text;

  for (const text of ["ادفع ٤٥١.٤٧ جنيه.", "ادفع ١٢٥٠٠ جنيه.", "ادفع ١٢,٥٠٠ جنيه."]) {
    assertEquals(todo(text), text);
  }
  assertEquals(todo("ادفع ٤٥١,٤٧ جنيه."), "ادفع ٤٥١.٤٧ جنيه.");
  assertEquals(todo("ادفع ٤٥٢.٤٧ جنيه."), EMPTY_TODO_TEXT);
});

Deno.test("a date worked out from «خلال ٣٠ يوم» is not on the paper, so the card goes", () => {
  const reading =
    "رقم الحساب: ٠١١٢٣٤٥٦٧٨٩٠\nتجدد الشهادة اعتباراً من ١/١٠/٢٠٢٥ وحتى ١/١٠/٢٠٢٨\nالاستلام خلال ٣٠ يوماً من تاريخ الخطاب\nخدمة العملاء ١٩٦١١";

  const { explanation, report } = ground({
    date: { date: "2025-11-01", time: null, text: "آخر ميعاد للاستلام" },
    contact: null,
  }, reading);

  assertEquals(explanation.date, null);
  assertEquals(report.ungroundedDates, 1);
});

Deno.test("a named date in a sentence must be printed too", () => {
  const todo = (text: string) =>
    ground({ todo: { required: true, text }, date: null }, PERIOD_READING).explanation.todo.text;

  assertEquals(todo("روح قبل ٣١ ديسمبر."), "روح قبل ٣١ ديسمبر.");
  assertEquals(todo("روح قبل ٢٠ يناير."), EMPTY_TODO_TEXT);
});

Deno.test("a range whose month is printed once keeps its card and both ends", () => {
  const reading = "الحضور من ١ إلى ٣١ ديسمبر ٢٠٢٥";
  const text = "تروح من ١ ديسمبر لحد ٣١ ديسمبر ٢٠٢٥";

  for (const date of ["2025-12-01", "2025-12-31"]) {
    const { explanation } = ground({ date: { date, time: null, text }, contact: null }, reading);
    assertEquals(explanation.date, { date, time: null, text });
  }
});

// ── a numeric date is read day first ──────────────────────────────────────

const SWAPPED: Partial<ModelExplanation> = {
  explain: ["دي مطالبة لازم تتدفع قبل 1 أكتوبر 2027."],
  todo: { required: true, text: "ادفع قبل 1/10/2027." },
  date: { date: "2027-10-01", time: null, text: "آخر ميعاد للدفع ١ أكتوبر ٢٠٢٧" },
  caution: { text: "بعد ١ أكتوبر هتدفع غرامة." },
  contact: null,
  place: null,
};

for (const printed of ["10/1/2027", "١٠/١/٢٠٢٧", "10-01-2027", "10 / 1 / 2027", "2027/1/10"]) {
  Deno.test(`1 October for «${printed}» is corrected to 10 January on every card`, () => {
    const { explanation } = ground(SWAPPED, `مطالبة\nآخر ميعاد للدفع ${printed}`);
    assertEquals(explanation.date, {
      date: "2027-01-10",
      time: null,
      text: "آخر ميعاد للدفع ١٠ يناير ٢٠٢٧",
    });
    assertEquals(explanation.explain, ["دي مطالبة لازم تتدفع قبل 10 يناير 2027."]);
    assertEquals(explanation.todo.text, "ادفع قبل 10/1/2027.");
    assertEquals(explanation.caution, { text: "بعد ١٠ يناير هتدفع غرامة." });
    assertEquals(explanation.status, "success");
  });
}

for (
  const [why, reading] of [
    ["prints both dates", "من 1/10/2027 إلى 10/1/2028، صدر في 10/1/2027"],
    ["names the month", "الميعاد 1 أكتوبر 2027 (10/1/2027)"],
    ["writes its other dates month first", "Issued 9/25/2027, due 10/1/2027"],
    ["prints the year first", "الميعاد 2027/10/1"],
  ]
) {
  Deno.test(`1 October stands on a paper that ${why}`, () => {
    const { explanation } = ground(SWAPPED, reading);
    assertEquals(explanation.date?.date, "2027-10-01");
  });
}

Deno.test("a date the paper prints is never turned into its opposite", () => {
  const date = { date: "2027-01-10", time: null, text: "آخر ميعاد ١٠ يناير ٢٠٢٧" };
  assertEquals(ground({ ...SWAPPED, date }, "آخر ميعاد 10/1/2027").explanation.date, date);
});
