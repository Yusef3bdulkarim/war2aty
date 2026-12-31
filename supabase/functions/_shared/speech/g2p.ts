export interface G2pModel {
  spellable(word: string): string;
  predict(word: string): string[];
}

interface Settings {
  letters: string;
  symbols: string[];
  slots: number;
  layers: number;
  convs: number;
}

interface Matrix {
  rows: number;
  columns: number;
  values: Float32Array;
}

interface GruWeights {
  inputWeights: Matrix;
  hiddenWeights: Matrix;
  inputBias: Float32Array;
  hiddenBias: Float32Array;
}

const MODEL_URL = new URL("./assets/dizione/g2p.bin", import.meta.url);
const MAGIC = "DZG2";
const HEADER_START = 8;
const BLANK = 0;
const APOSTROPHE = "'";

let loading: Promise<G2pModel> | undefined;

export function loadG2pModel(): Promise<G2pModel> {
  loading ??= Deno.readFile(MODEL_URL).then(parseG2pModel);
  return loading;
}

export function parseG2pModel(bytes: Uint8Array): G2pModel {
  const view = new DataView(bytes.buffer, bytes.byteOffset, bytes.byteLength);
  if (new TextDecoder().decode(bytes.subarray(0, 4)) !== MAGIC) {
    throw new Error("not a G2P model file");
  }
  const headerLength = view.getUint32(4, true);
  const header = JSON.parse(
    new TextDecoder().decode(bytes.subarray(HEADER_START, HEADER_START + headerLength)),
  ) as {
    settings: Settings;
    arrays: { name: string; shape: number[]; offset: number }[];
  };
  if (header.settings.convs !== 0) throw new Error("G2P convolution blocks are not supported");
  const dataStart = HEADER_START + headerLength;
  const floats = new Float32Array(
    bytes.slice(dataStart).buffer,
  );
  const arrays = new Map<string, Matrix>();
  for (const { name, shape, offset } of header.arrays) {
    const size = shape.reduce((total, length) => total * length, 1);
    if (offset + size > floats.length) throw new Error(`G2P model file is cut short at ${name}`);
    arrays.set(name, {
      rows: shape[0],
      columns: shape.length > 1 ? shape[1] : 1,
      values: floats.subarray(offset, offset + size),
    });
  }
  return new Model(header.settings, arrays);
}

class Model implements G2pModel {
  private readonly letters: Map<string, number>;
  private readonly embedding: Matrix;
  private readonly slot: Matrix;
  private readonly layers: [GruWeights, GruWeights][];
  private readonly output: Matrix;
  private readonly outputBias: Float32Array;

  constructor(private readonly settings: Settings, arrays: Map<string, Matrix>) {
    const array = (name: string): Matrix => {
      const found = arrays.get(name);
      if (!found) throw new Error(`G2P model has no ${name}`);
      return found;
    };
    const gru = (layer: number, suffix: string): GruWeights => ({
      inputWeights: array(`gru__weight_ih_l${layer}${suffix}`),
      hiddenWeights: array(`gru__weight_hh_l${layer}${suffix}`),
      inputBias: array(`gru__bias_ih_l${layer}${suffix}`).values,
      hiddenBias: array(`gru__bias_hh_l${layer}${suffix}`).values,
    });
    this.letters = new Map([...settings.letters].map((letter, index) => [letter, index + 1]));
    this.embedding = array("embed__weight");
    this.slot = array("slot");
    this.layers = Array.from(
      { length: settings.layers },
      (_, layer) => [gru(layer, ""), gru(layer, "_reverse")],
    );
    this.output = array("out__weight");
    this.outputBias = array("out__bias").values;
  }

  spellable(word: string): string {
    const plain = [...word.toLowerCase().normalize("NFKD")]
      .filter((char) => this.letters.has(char))
      .join("");
    return stripApostrophes(plain);
  }

  predict(word: string): string[] {
    const spelling = this.spellable(word);
    if (!spelling) return [];
    const out: string[] = [];
    let previous = BLANK;
    for (const label of this.labels(spelling)) {
      if (label !== previous && label !== BLANK) out.push(this.settings.symbols[label - 1]);
      previous = label;
    }
    return out;
  }

  private labels(spelling: string): number[] {
    let frames = this.embed(spelling);
    for (const [forward, backward] of this.layers) {
      const ahead = runGru(frames, forward, false);
      const behind = runGru(frames, backward, true);
      frames = ahead.map((state, index) => {
        const both = new Float32Array(state.length + behind[index].length);
        both.set(state);
        both.set(behind[index], state.length);
        return both;
      });
    }
    const logits = new Float32Array(this.output.rows);
    return frames.map((frame) => {
      affine(this.output, frame, this.outputBias, logits);
      return argmax(logits);
    });
  }

  private embed(spelling: string): Float32Array[] {
    const width = this.embedding.columns;
    const frames: Float32Array[] = [];
    for (const letter of spelling) {
      const id = this.letters.get(letter)!;
      for (let slot = 0; slot < this.settings.slots; slot++) {
        const frame = new Float32Array(width);
        for (let k = 0; k < width; k++) {
          frame[k] = this.embedding.values[id * width + k] + this.slot.values[slot * width + k];
        }
        frames.push(frame);
      }
    }
    return frames;
  }
}

function stripApostrophes(text: string): string {
  let start = 0;
  let end = text.length;
  while (start < end && text[start] === APOSTROPHE) start++;
  while (end > start && text[end - 1] === APOSTROPHE) end--;
  return text.slice(start, end);
}

function runGru(frames: Float32Array[], weights: GruWeights, reverse: boolean): Float32Array[] {
  const size = weights.hiddenWeights.columns;
  const inputs = frames.map((frame) =>
    affine(
      weights.inputWeights,
      frame,
      weights.inputBias,
      new Float32Array(weights.inputWeights.rows),
    )
  );
  const recurrent = new Float32Array(weights.hiddenWeights.rows);
  let state = new Float32Array(size);
  const out = new Array<Float32Array>(frames.length);
  for (let step = 0; step < frames.length; step++) {
    const t = reverse ? frames.length - 1 - step : step;
    affine(weights.hiddenWeights, state, weights.hiddenBias, recurrent);
    const input = inputs[t];
    const next = new Float32Array(size);
    for (let k = 0; k < size; k++) {
      const reset = sigmoid(input[k] + recurrent[k]);
      const update = sigmoid(input[size + k] + recurrent[size + k]);
      const candidate = Math.fround(
        Math.tanh(input[2 * size + k] + Math.fround(reset * recurrent[2 * size + k])),
      );
      next[k] = Math.fround((1 - update) * candidate) + Math.fround(update * state[k]);
    }
    state = next;
    out[t] = state;
  }
  return out;
}

function affine(
  weights: Matrix,
  vector: Float32Array,
  bias: Float32Array,
  out: Float32Array,
): Float32Array {
  const values = weights.values;
  const columns = weights.columns;
  for (let row = 0; row < weights.rows; row++) {
    let sum = 0;
    const base = row * columns;
    for (let k = 0; k < columns; k++) sum += values[base + k] * vector[k];
    out[row] = Math.fround(sum) + bias[row];
  }
  return out;
}

function sigmoid(x: number): number {
  return Math.fround(1 / (1 + Math.exp(-Math.fround(x))));
}

function argmax(values: Float32Array): number {
  let best = 0;
  for (let index = 1; index < values.length; index++) {
    if (values[index] > values[best]) best = index;
  }
  return best;
}
