import type { SendToOwner } from "./owner-alerts.ts";

const SEND_TIMEOUT_MS = 10_000;

export interface TelegramOptions {
  readonly botToken: string;
  readonly chatId: string;
  readonly fetchImpl?: typeof fetch;
}

export function telegramOptionsFromEnv(
  read: (name: string) => string | undefined = (name) => Deno.env.get(name),
): TelegramOptions | null {
  const botToken = read("TELEGRAM_BOT_TOKEN")?.trim();
  const chatId = read("TELEGRAM_CHAT_ID")?.trim();
  return botToken && chatId ? { botToken, chatId } : null;
}

export function createTelegramSender(options: TelegramOptions): SendToOwner {
  const { botToken, chatId, fetchImpl = fetch } = options;

  return async (text) => {
    let response: Response;
    try {
      response = await fetchImpl(`https://api.telegram.org/bot${botToken}/sendMessage`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ chat_id: chatId, text }),
        signal: AbortSignal.timeout(SEND_TIMEOUT_MS),
      });
    } catch {
      throw new Error("Telegram could not be reached.");
    }
    await response.body?.cancel().catch(() => {});
    if (!response.ok) throw new Error(`Telegram refused the message: ${response.status}.`);
  };
}
