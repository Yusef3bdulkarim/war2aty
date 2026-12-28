import { assertEquals } from "jsr:@std/assert@1";

import { isDayPrinted } from "../../functions/_shared/validators/printed-date.ts";

Deno.test("a day is found however the paper writes it", () => {
  for (
    const page of [
      "١٥/١١/٢٠٢٥",
      "15-11-2025",
      "2025/11/15",
      "١٥ / ١١ / ٢٠٢٥",
      "السبت ١٥ من شهر نوفمبر لسنة ٢٠٢٥",
      "November 15, 2025",
      "15 Nov 2025",
    ]
  ) {
    assertEquals(isDayPrinted(15, 11, page), true, page);
  }
});

Deno.test("a day and a month from unrelated numbers are not a date", () => {
  assertEquals(isDayPrinted(1, 11, "رقم ١١٢٣ بتاريخ ١/١٠/٢٠٢٥ خلال ٣٠ يوم"), false);
  assertEquals(isDayPrinted(15, 11, "١٥ شارع المحطة، تليفون ١١٠٠"), false);
});

Deno.test("both days of a range count when the month is written once, after them", () => {
  for (const page of ["من ١ إلى ٣١ ديسمبر ٢٠٢٥", "1 - 31 December 2025", "أيام ١ و٢ و٣١ ديسمبر"]) {
    assertEquals(isDayPrinted(1, 12, page), true, page);
    assertEquals(isDayPrinted(31, 12, page), true, page);
  }
  assertEquals(isDayPrinted(1, 12, "بند ١ بمبلغ ٥٠٠ جنيه يوم ٣١ ديسمبر"), false);
});
