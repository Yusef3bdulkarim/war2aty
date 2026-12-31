function longestCommonRun(
  a: string,
  b: string,
): [startInA: number, startInB: number, size: number] {
  let best: [number, number, number] = [0, 0, 0];
  let endingAbove: number[] = [];
  for (let i = 0; i < a.length; i++) {
    const endingHere: number[] = [];
    for (let j = 0; j < b.length; j++) {
      endingHere[j] = a[i] === b[j] ? (endingAbove[j - 1] ?? 0) + 1 : 0;
      const size = endingHere[j];
      if (size > best[2]) best = [i - size + 1, j - size + 1, size];
    }
    endingAbove = endingHere;
  }
  return best;
}

function matchingCharacters(a: string, b: string): number {
  const [startInA, startInB, size] = longestCommonRun(a, b);
  if (!size) return 0;
  return matchingCharacters(a.slice(0, startInA), b.slice(0, startInB)) + size +
    matchingCharacters(a.slice(startInA + size), b.slice(startInB + size));
}

export function similarity(a: string, b: string): number {
  const length = a.length + b.length;
  return length ? 2 * matchingCharacters(a, b) / length : 1;
}
