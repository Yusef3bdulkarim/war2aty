import { assertEquals, assertThrows } from "jsr:@std/assert@1";

import { ApiError } from "../../functions/_shared/errors/api-error.ts";
import { parseSpeechRequest } from "../../functions/_shared/speech/speech-request.ts";

const CARD_IDS = ["explain", "todo", "date", "caution", "contact", "place"];

function body(
  overrides: Record<string, unknown> = {},
): Record<string, unknown> {
  return {
    speech_schema_version: "1.0",
    cards: [{ id: "contact", text: "مدرسة النور" }],
    ...overrides,
  };
}

function codeOf(refused: unknown): string {
  return assertThrows(() => parseSpeechRequest(refused), ApiError).code;
}

Deno.test("the six cards of a page come back as they were sent, in order", () => {
  const cards = CARD_IDS.toReversed().map((id) => ({ id, text: ` ${id} ` }));
  assertEquals<unknown>(parseSpeechRequest(body({ cards })), cards);
});

Deno.test("a body that is not an object is refused", () => {
  for (const refused of [null, [], "cards", 1]) {
    assertEquals(codeOf(refused), "INVALID_REQUEST");
  }
});

Deno.test("a version that is missing or not a string is a malformed request", () => {
  for (const version of [undefined, null, 1]) {
    assertEquals(
      codeOf(body({ speech_schema_version: version })),
      "INVALID_REQUEST",
    );
  }
});

Deno.test("another version is unsupported, however close it looks", () => {
  for (const version of ["1", "1.00", "1.1", "2.0", " 1.0", ""]) {
    assertEquals(
      codeOf(body({ speech_schema_version: version })),
      "UNSUPPORTED_SCHEMA",
    );
  }
});

Deno.test("the version is checked before the rest of the body", () => {
  const anotherContract = {
    speech_schema_version: "2.0",
    cards: "none",
    voice: "female",
  };
  assertEquals(codeOf(anotherContract), "UNSUPPORTED_SCHEMA");
});

Deno.test("a field the contract does not name is refused, on the body and on a card", () => {
  assertEquals(codeOf(body({ session_id: "x" })), "INVALID_REQUEST");
  const cards = [{ id: "contact", text: "مدرسة النور", phone: "x" }];
  assertEquals(codeOf(body({ cards })), "INVALID_REQUEST");
});

Deno.test("cards that are missing, not a list or empty are refused", () => {
  for (const cards of [undefined, null, {}, "contact", []]) {
    assertEquals(codeOf(body({ cards })), "INVALID_REQUEST");
  }
});

Deno.test("a card that is not an object is refused", () => {
  for (const card of [null, "contact", ["contact"]]) {
    assertEquals(codeOf(body({ cards: [card] })), "INVALID_REQUEST");
  }
});

Deno.test("an id outside the six cards is refused", () => {
  for (const id of [undefined, 1, "", "Explain", "summary", "toString"]) {
    assertEquals(
      codeOf(body({ cards: [{ id, text: "نص" }] })),
      "INVALID_REQUEST",
    );
  }
});

Deno.test("the same card twice is refused", () => {
  const cards = [{ id: "todo", text: "ادفع" }, { id: "todo", text: "روح" }];
  assertEquals(codeOf(body({ cards })), "INVALID_REQUEST");
});

Deno.test("a text that is blank or not a string is refused", () => {
  for (const text of [undefined, null, 5, "", " ", "\n\t\u00a0"]) {
    assertEquals(
      codeOf(body({ cards: [{ id: "todo", text }] })),
      "INVALID_REQUEST",
    );
  }
});

Deno.test("a page of exactly 2,000 characters is accepted", () => {
  const cards = [{ id: "explain", text: "ا".repeat(1999) }, {
    id: "todo",
    text: "ب",
  }];
  assertEquals<unknown>(parseSpeechRequest(body({ cards })), cards);
});

Deno.test("2,001 characters over all the cards are refused", () => {
  const cards = [{ id: "explain", text: "ا".repeat(1999) }, {
    id: "todo",
    text: "بس",
  }];
  assertEquals(codeOf(body({ cards })), "INVALID_REQUEST");
});

Deno.test("a character outside the basic plane counts as two", () => {
  assertEquals(
    codeOf(body({ cards: [{ id: "todo", text: "📄".repeat(1001) }] })),
    "INVALID_REQUEST",
  );
});
