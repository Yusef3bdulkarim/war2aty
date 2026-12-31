import { ApiError } from "../errors/api-error.ts";

export const SPEECH_SCHEMA_VERSION = "1.0";
export const MAX_PAGE_CHARACTERS = 2000;

const CARD_IDS = ["explain", "todo", "date", "caution", "contact", "place"] as const;

export type CardId = typeof CARD_IDS[number];
export interface WrittenCard {
  readonly id: CardId;
  readonly text: string;
}

const BODY_KEYS: ReadonlySet<string> = new Set(["speech_schema_version", "cards"]);
const CARD_KEYS: ReadonlySet<string> = new Set(["id", "text"]);

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}

function hasOnly(record: Record<string, unknown>, keys: ReadonlySet<string>): boolean {
  return Object.keys(record).every((key) => keys.has(key));
}

function isCardId(value: unknown): value is CardId {
  return CARD_IDS.some((id) => id === value);
}

function parseCard(card: unknown): WrittenCard {
  if (!isRecord(card) || !hasOnly(card, CARD_KEYS)) throw ApiError.invalidRequest();
  const { id, text } = card;
  if (!isCardId(id)) throw ApiError.invalidRequest();
  if (typeof text !== "string" || text.trim() === "") throw ApiError.invalidRequest();
  return { id, text };
}

export function parseSpeechRequest(body: unknown): readonly WrittenCard[] {
  if (!isRecord(body)) throw ApiError.invalidRequest();

  const version = body.speech_schema_version;
  if (typeof version !== "string") throw ApiError.invalidRequest();
  if (version !== SPEECH_SCHEMA_VERSION) throw ApiError.unsupportedSchema();

  if (!hasOnly(body, BODY_KEYS)) throw ApiError.invalidRequest();
  if (!Array.isArray(body.cards) || body.cards.length === 0) throw ApiError.invalidRequest();

  const cards = body.cards.map(parseCard);
  if (new Set(cards.map(({ id }) => id)).size !== cards.length) throw ApiError.invalidRequest();

  const characters = cards.reduce((total, { text }) => total + text.length, 0);
  if (characters > MAX_PAGE_CHARACTERS) throw ApiError.invalidRequest();

  return cards;
}
