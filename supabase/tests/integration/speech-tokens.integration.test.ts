import { assert, assertEquals } from "jsr:@std/assert@1";

import { loadPageReader } from "../../functions/_shared/speech/read-page.ts";
import type { WrittenCard } from "../../functions/_shared/speech/speech-request.ts";

const supabaseUrl = Deno.env.get("SUPABASE_URL");
const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY");

const PAGE_LIMIT = 2000;
const CARD_THAT_CANNOT_BE_READ = "كتاب-".repeat(150);
const SENTENCE =
  "لازم تدفع 487 جنيه قبل يوم 30 نوفمبر 2026 في أقرب فرع، وخد معاك البطاقة والفاتورة القديمة. ";
const PAGE_WITH_ENGLISH: WrittenCard[] = [
  { id: "explain", text: "دي رسالة من Vodafone Cash بخصوص اشتراك Zorvanex في الإنترنت." },
  { id: "todo", text: "ابعت الـPDF على الإيميل قبل الساعة 3:30." },
];

function longestAllowedPage(): WrittenCard[] {
  const written = SENTENCE.repeat(Math.ceil(PAGE_LIMIT / SENTENCE.length)).slice(0, PAGE_LIMIT);
  return [{ id: "explain", text: written }];
}

async function isStackReachable(): Promise<boolean> {
  if (!supabaseUrl || !supabaseAnonKey) return false;
  try {
    const response = await fetch(`${supabaseUrl}/functions/v1/health`, {
      signal: AbortSignal.timeout(5000),
    });
    await response.body?.cancel();
    return response.ok;
  } catch {
    return false;
  }
}

async function mintAnonymousToken(): Promise<string> {
  const response = await fetch(`${supabaseUrl}/auth/v1/signup`, {
    method: "POST",
    headers: { apikey: supabaseAnonKey!, "Content-Type": "application/json" },
    body: "{}",
  });
  return (await response.json()).access_token as string;
}

async function usageOf(token: string) {
  const response = await fetch(`${supabaseUrl}/functions/v1/get-usage`, {
    headers: { Authorization: `Bearer ${token}`, apikey: supabaseAnonKey! },
  });
  assertEquals(response.status, 200);
  return await response.json();
}

async function postSpeechTokens(token: string | null, body: unknown): Promise<Response> {
  return await fetch(`${supabaseUrl}/functions/v1/speech-tokens`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      ...(token === null ? {} : { Authorization: `Bearer ${token}`, apikey: supabaseAnonKey! }),
    },
    body: JSON.stringify(body),
  });
}

async function readAloud(token: string, cards: WrittenCard[]) {
  const response = await postSpeechTokens(token, { speech_schema_version: "1.0", cards });
  const body = await response.json();
  assertEquals(response.status, 200, JSON.stringify(body));
  return body;
}

async function assertRefused(response: Response, status: number, code: string) {
  const body = await response.json();
  assertEquals([response.status, body.error?.code], [status, code]);
}

async function areBothGatesOpen(): Promise<boolean> {
  const { analysis_enabled, explain_enabled } = await usageOf(await mintAnonymousToken());
  return analysis_enabled && explain_enabled;
}

const stackIsDown = !(await isStackReachable());
const gatesAreOpen = !stackIsDown && (await areBothGatesOpen());
const needsOpenGates = !gatesAreOpen;
const needsAClosedGate = stackIsDown || gatesAreOpen;

Deno.test({
  name: "[integration] speech-tokens rejects a call with no token",
  ignore: stackIsDown,
  fn: async () => {
    const response = await postSpeechTokens(null, {
      speech_schema_version: "1.0",
      cards: [{ id: "contact", text: "مدرسة النور" }],
    });
    await response.body?.cancel();
    assertEquals(response.status, 401);
  },
});

Deno.test({
  name: "[integration][gate closed] speech-tokens answers ANALYSIS_DISABLED",
  ignore: needsAClosedGate,
  fn: async () => {
    const response = await postSpeechTokens(await mintAnonymousToken(), {
      speech_schema_version: "1.0",
      cards: [{ id: "contact", text: "مدرسة النور" }],
    });
    await assertRefused(response, 503, "ANALYSIS_DISABLED");
  },
});

Deno.test({
  name: "[integration][gates open] the contract's example cards get the contract's answer",
  ignore: needsOpenGates,
  fn: async () => {
    const body = await readAloud(await mintAnonymousToken(), [
      { id: "contact", text: "مدرسة النور" },
      { id: "place", text: "مدرسة النور، شارع الجمهورية، دمنهور" },
    ]);
    // deno-fmt-ignore
    assertEquals(body, {
      speech_schema_version: "1.0",
      cards: [
        {
          id: "contact",
          sentences: [{
            tokens: [1,31,44,14,34,44,22,46,13,3,46,32,32,49,34,6,2],
            stress: [0,0,0,0,0,1,0,0,0,0,0,0,0,1,0,0,0],
          }],
        },
        {
          id: "place",
          sentences: [{
            tokens: [1,31,44,14,34,44,22,46,13,3,46,32,32,49,34,5,24,45,34,50,29,3,46,33,16,48,31,30,48,34,46,36,36,44,5,14,44,31,44,32,30,49,34,6,2],
            stress: [0,0,0,0,0,1,0,0,0,0,0,0,0,1,0,0,0,1,0,0,0,0,0,0,0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,0,0,1,0,0,0],
          }],
        },
      ],
    });
  },
});

Deno.test({
  name: "[integration][gates open] English words are read on the server as they are here",
  ignore: needsOpenGates,
  fn: async () => {
    const readPageHere = await loadPageReader();
    const { cards } = await readAloud(await mintAnonymousToken(), PAGE_WITH_ENGLISH);
    assertEquals(cards, readPageHere(PAGE_WITH_ENGLISH));
  },
});

Deno.test({
  name: "[integration][gates open] the longest allowed page is read within the contract's rules",
  ignore: needsOpenGates,
  fn: async () => {
    const page = longestAllowedPage();
    assertEquals(page[0].text.length, PAGE_LIMIT);

    const { cards } = await readAloud(await mintAnonymousToken(), page);

    assertEquals(cards.length, 1);
    assert(cards[0].sentences.length > 1);
    for (const { tokens, stress } of cards[0].sentences) {
      assert(tokens.length >= 3 && tokens.length <= 500);
      assertEquals([tokens[0], tokens.at(-1)], [1, 2]);
      assert(tokens.every((id: number) => Number.isInteger(id) && id >= 0 && id <= 83));
      assertEquals(stress.length, tokens.length);
      assert(stress.every((mark: number) => [0, 1, 2].includes(mark)));
    }
  },
});

Deno.test({
  name: "[integration][gates open] two pages asked for at once both get their own answer",
  ignore: needsOpenGates,
  fn: async () => {
    const token = await mintAnonymousToken();
    const pages = [longestAllowedPage(), PAGE_WITH_ENGLISH];
    const oneByOne = [await readAloud(token, pages[0]), await readAloud(token, pages[1])];
    assertEquals(await Promise.all(pages.map((page) => readAloud(token, page))), oneByOne);
  },
});

Deno.test({
  name: "[integration][gates open] one card that cannot be read fails the page and quotes nothing",
  ignore: needsOpenGates,
  fn: async () => {
    const response = await postSpeechTokens(await mintAnonymousToken(), {
      speech_schema_version: "1.0",
      cards: [
        { id: "contact", text: "مدرسة النور" },
        { id: "explain", text: CARD_THAT_CANNOT_BE_READ },
      ],
    });
    const answer = await response.text();
    assertEquals(response.status, 500);
    assertEquals(JSON.parse(answer).error.code, "INTERNAL_ERROR");
    assert(!answer.includes("كتاب") && !answer.includes("مدرسة"));
  },
});

Deno.test({
  name: "[integration][gates open] another speech schema version is refused",
  ignore: needsOpenGates,
  fn: async () => {
    const response = await postSpeechTokens(await mintAnonymousToken(), {
      speech_schema_version: "2.0",
      cards: [{ id: "contact", text: "مدرسة النور" }],
    });
    await assertRefused(response, 400, "UNSUPPORTED_SCHEMA");
  },
});

Deno.test({
  name: "[integration][gates open] a page one character over the limit is refused",
  ignore: needsOpenGates,
  fn: async () => {
    const response = await postSpeechTokens(await mintAnonymousToken(), {
      speech_schema_version: "1.0",
      cards: [...longestAllowedPage(), { id: "contact", text: "ا" }],
    });
    await assertRefused(response, 400, "INVALID_REQUEST");
  },
});

Deno.test({
  name: "[integration][gates open] reading a page does not count against the daily limit",
  ignore: needsOpenGates,
  fn: async () => {
    const token = await mintAnonymousToken();
    const before = await usageOf(token);
    await readAloud(token, [{ id: "contact", text: "مدرسة النور" }]);
    assertEquals(await usageOf(token), before);
  },
});
