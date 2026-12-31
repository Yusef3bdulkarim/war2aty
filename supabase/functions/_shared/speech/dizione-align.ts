export type AlignTable = Readonly<Record<string, Readonly<Record<string, number>>>>;

const MAX_RUN = 4;
const UNSEEN = -14.0;
const LOW = -1e18;

export function base(symbol: string): string {
  return symbol.replace(/[012]+$/, "");
}

export class Aligner {
  readonly #table: ReadonlyMap<string, ReadonlyMap<string, number>>;

  constructor(table: AlignTable) {
    this.#table = new Map(
      Object.entries(table).map(([phone, runs]) => [phone, new Map(Object.entries(runs))]),
    );
  }

  score(phone: string, run: string): number {
    return this.#table.get(phone)?.get(run) ?? UNSEEN - 2.0 * Math.abs(run.length - 1);
  }

  align(word: string, symbols: readonly string[]): string[] | null {
    const phones = symbols.map(base);
    const letters = word.length;
    const count = phones.length;
    if (!count || letters > MAX_RUN * count) return null;
    const best = Array.from({ length: count + 1 }, () => new Array<number>(letters + 1).fill(LOW));
    const step = Array.from({ length: count + 1 }, () => new Array<number>(letters + 1).fill(0));
    best[0][0] = 0.0;
    for (let j = 1; j <= count; j++) {
      const phone = phones[j - 1];
      const previous = best[j - 1];
      const row = best[j];
      const trace = step[j];
      for (let i = 0; i <= letters; i++) {
        for (let k = 0; k <= Math.min(MAX_RUN, i); k++) {
          if (previous[i - k] > LOW) {
            const value = previous[i - k] + this.score(phone, word.slice(i - k, i));
            if (value > row[i]) {
              row[i] = value;
              trace[i] = k;
            }
          }
        }
      }
    }
    if (best[count][letters] <= LOW) return null;
    const runs: string[] = [];
    let i = letters;
    for (let j = count; j > 0; j--) {
      const k = step[j][i];
      runs.push(word.slice(i - k, i));
      i -= k;
    }
    return runs.reverse();
  }
}
