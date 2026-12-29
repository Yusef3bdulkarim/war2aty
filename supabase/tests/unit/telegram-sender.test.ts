import { assert, assertEquals, assertRejects } from "jsr:@std/assert@1";

import {
  createTelegramSender,
  telegramOptionsFromEnv,
} from "../../functions/_shared/alerts/telegram-sender.ts";

const BOT = { botToken: "123:secret-part", chatId: "42" };

Deno.test("the message goes to the owner's chat", async () => {
  const requests: { url: string; body: unknown }[] = [];
  const send = createTelegramSender({
    ...BOT,
    fetchImpl: (input, init) => {
      requests.push({ url: String(input), body: JSON.parse(String(init?.body)) });
      return Promise.resolve(new Response("{}"));
    },
  });

  await send("مرحبا");

  assertEquals(requests, [{
    url: "https://api.telegram.org/bot123:secret-part/sendMessage",
    body: { chat_id: "42", text: "مرحبا" },
  }]);
});

const FAILURES: ReadonlyArray<readonly [string, typeof fetch]> = [
  ["a refusal", () => Promise.resolve(new Response("{}", { status: 401 }))],
  ["a dropped connection", (input) => Promise.reject(new TypeError(`cannot reach ${input}`))],
];

for (const [name, fetchImpl] of FAILURES) {
  Deno.test(`${name} fails without quoting the token`, async () => {
    const send = createTelegramSender({ ...BOT, fetchImpl });

    const failure = await assertRejects(() => send("مرحبا"), Error);

    assert(!Deno.inspect(failure).includes("secret-part"));
  });
}

Deno.test("both settings are needed", () => {
  const read = (settings: Record<string, string>) =>
    telegramOptionsFromEnv((name) => settings[name]);

  assertEquals(read({}), null);
  assertEquals(read({ TELEGRAM_BOT_TOKEN: "123:abc" }), null);
  assertEquals(read({ TELEGRAM_CHAT_ID: "42" }), null);
  assertEquals(read({ TELEGRAM_BOT_TOKEN: " 123:abc ", TELEGRAM_CHAT_ID: "42" }), {
    botToken: "123:abc",
    chatId: "42",
  });
});
