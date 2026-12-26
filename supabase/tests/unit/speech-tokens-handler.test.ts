import { assert, assertEquals } from "jsr:@std/assert@1";

import type { RuntimeConfig } from "../../functions/_shared/config/runtime-config.ts";
import { createEndpoint } from "../../functions/_shared/http/endpoint.ts";
import {
  loadPageReader,
  type PageReader,
} from "../../functions/_shared/speech/read-page.ts";
import { createSpeechTokensHandler } from "../../functions/_shared/speech/speech-tokens-handler.ts";
import { testConfig, USER_ID } from "../fixtures/analyze-fixtures.ts";

const VALID_TOKEN = "valid-token";
const REQUEST_ID = "7f1d8a52-3c64-4b0e-9d1a-5f2f0c9b8e11";
const CONSOLE_METHODS = ["log", "info", "warn", "error", "debug"] as const;
const PAGE = {
  speech_schema_version: "1.0",
  cards: [
    {
      id: "explain",
      text: "فاتورة كهربا باسم أحمد محمود. المبلغ ٤٥٠٫٧٥ جنيه.",
    },
    { id: "caution", text: "ادفع قبل 15/3 عن طريق Zorvanex أو Fawry." },
  ],
};
const TOO_LONG_WORD = "كتاب-".repeat(150);

const readTwoSentencesPerCard: PageReader = (cards) =>
  cards.map(({ id }) => ({
    id,
    sentences: [
      { tokens: [1, 31, 2], stress: [0, 1, 0] },
      { tokens: [1, 44, 6, 2], stress: [0, 2, 0, 0] },
    ],
  }));

interface HarnessOptions {
  readonly config?: Partial<RuntimeConfig>;
  readonly loadReader?: () => Promise<PageReader>;
}

function harness({ config, loadReader }: HarnessOptions = {}) {
  let readerLoads = 0;
  const endpoint = createEndpoint({
    name: "speech-tokens",
    method: "POST",
    handle: createSpeechTokensHandler({
      verifyToken: (token) =>
        Promise.resolve(
          token === VALID_TOKEN ? { id: USER_ID, isAnonymous: true } : null,
        ),
      loadConfig: () =>
        Promise.resolve(testConfig({ explainEnabled: true, ...config })),
      loadReader: () => {
        readerLoads += 1;
        return loadReader?.() ?? Promise.resolve(readTwoSentencesPerCard);
      },
    }),
  });

  return {
    readerLoads: () => readerLoads,
    call: (
      body: unknown = PAGE,
      headers: Record<string, string> = {},
      method = "POST",
    ) =>
      endpoint(
        new Request("https://example.test/functions/v1/speech-tokens", {
          method,
          headers: {
            Authorization: `Bearer ${VALID_TOKEN}`,
            "x-request-id": REQUEST_ID,
            ...headers,
          },
          body: method === "GET"
            ? undefined
            : typeof body === "string"
            ? body
            : JSON.stringify(body),
        }),
      ),
  };
}

async function assertRefused(
  response: Response,
  status: number,
  code: string,
): Promise<void> {
  assertEquals(response.status, status);
  assertEquals((await response.json()).error.code, code);
}

async function everythingPrintedBy(
  run: () => Promise<unknown>,
): Promise<string[]> {
  const originals = CONSOLE_METHODS.map((method) => console[method]);
  const printed: string[] = [];
  for (const method of CONSOLE_METHODS) {
    console[method] = (...values: unknown[]) =>
      printed.push(values.map(String).join(" "));
  }
  try {
    await run();
  } finally {
    CONSOLE_METHODS.forEach((method, index) =>
      console[method] = originals[index]
    );
  }
  return printed;
}

function assertOnlyTheseLines(
  printed: string[],
  expected: Record<string, unknown>[],
): void {
  const lines = printed.map((line) => JSON.parse(line));
  for (const line of lines) {
    if ("duration_ms" in line) {
      assertEquals(typeof line.duration_ms, "number");
      delete line.duration_ms;
    }
  }
  assertEquals(lines, expected);
}

function accessLine(
  status: number,
  code: string | null,
): Record<string, unknown> {
  return {
    event: "request",
    fn: "speech-tokens",
    request_id: REQUEST_ID,
    request_id_source: "client",
    method: "POST",
    status,
    code,
  };
}

Deno.test("loading the voice and reading a page print the counts and nothing else", async () => {
  let response!: Response;
  const printed = await everythingPrintedBy(async () => {
    response = await harness({ loadReader: loadPageReader }).call();
  });

  assertEquals(response.status, 200);
  const { cards } = await response.json() as {
    cards: { sentences: { tokens: number[] }[] }[];
  };
  const sentences = cards.flatMap((card) => card.sentences);
  assert(sentences.length >= 3);
  assertOnlyTheseLines(printed, [
    {
      event: "speech-tokens.read",
      request_id: REQUEST_ID,
      cards: 2,
      sentences: sentences.length,
      tokens: sentences.flatMap(({ tokens }) => tokens).length,
    },
    accessLine(200, null),
  ]);
});

Deno.test("a page that cannot be read prints its code and nothing else", async () => {
  let response!: Response;
  const printed = await everythingPrintedBy(async () => {
    response = await harness({ loadReader: loadPageReader }).call({
      ...PAGE,
      cards: [PAGE.cards[0], { id: "todo", text: TOO_LONG_WORD }],
    });
  });

  await assertRefused(response, 500, "INTERNAL_ERROR");
  assertOnlyTheseLines(printed, [accessLine(500, "INTERNAL_ERROR")]);
});

Deno.test("a fault that quotes the paper reaches neither the log nor the answer", async () => {
  let response!: Response;
  const printed = await everythingPrintedBy(async () => {
    response = await harness({
      loadReader: () =>
        Promise.resolve((cards) => {
          throw new Error(cards[0].text);
        }),
    }).call();
  });

  assertEquals(await response.json(), {
    error: { code: "INTERNAL_ERROR", message: "Unexpected server error." },
  });
  assertOnlyTheseLines(printed, [accessLine(500, "INTERNAL_ERROR")]);
});

Deno.test("a refused request prints its code and nothing else", async () => {
  const printed = await everythingPrintedBy(() =>
    harness().call({
      ...PAGE,
      cards: [{ id: "contact", text: "أحمد محمود", phone: "0100" }],
    })
  );
  assertOnlyTheseLines(printed, [accessLine(400, "INVALID_REQUEST")]);
});

Deno.test("the answer is the version and the cards of the request, in order", async () => {
  const response = await harness().call();
  const sentences = [
    { tokens: [1, 31, 2], stress: [0, 1, 0] },
    { tokens: [1, 44, 6, 2], stress: [0, 2, 0, 0] },
  ];

  assertEquals(response.status, 200);
  assertEquals(await response.json(), {
    speech_schema_version: "1.0",
    cards: [{ id: "explain", sentences }, { id: "caution", sentences }],
  });
});

Deno.test("a caller without a valid token is refused before anything is loaded", async () => {
  const test = harness();
  await assertRefused(
    await test.call(PAGE, { Authorization: "" }),
    401,
    "UNAUTHORIZED",
  );
  await assertRefused(
    await test.call(PAGE, { Authorization: "Bearer no" }),
    401,
    "UNAUTHORIZED",
  );
  assertEquals(test.readerLoads(), 0);
});

Deno.test("either gate being off refuses the call before anything is loaded", async () => {
  for (
    const config of [{ analysisEnabled: false }, { explainEnabled: false }]
  ) {
    const test = harness({ config });
    await assertRefused(await test.call(), 503, "ANALYSIS_DISABLED");
    assertEquals(test.readerLoads(), 0);
  }
});

Deno.test("a malformed body is refused before anything is loaded", async () => {
  const test = harness();
  await assertRefused(await test.call("{"), 400, "INVALID_REQUEST");
  await assertRefused(
    await test.call({ ...PAGE, cards: [] }),
    400,
    "INVALID_REQUEST",
  );
  assertEquals(test.readerLoads(), 0);
});

Deno.test("another schema version is unsupported", async () => {
  const response = await harness().call({
    ...PAGE,
    speech_schema_version: "2.0",
  });
  await assertRefused(response, 400, "UNSUPPORTED_SCHEMA");
});

Deno.test("a method other than POST is refused", async () => {
  await assertRefused(
    await harness().call(PAGE, {}, "GET"),
    400,
    "INVALID_REQUEST",
  );
});

Deno.test("a voice that cannot be loaded is our own fault", async () => {
  const test = harness({
    loadReader: () => Promise.reject(new Error("no asset")),
  });
  await assertRefused(await test.call(), 500, "INTERNAL_ERROR");
});
