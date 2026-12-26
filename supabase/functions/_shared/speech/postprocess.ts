const V = "aeiouɑ";
const MARKS = "ˈˌː\u02E4";
const CONSONANT = `[^${V}${MARKS}]`;

const VOWELS: ReadonlySet<string> = new Set(V);

const LANGUAGE_MARK = /\([a-z-]{2,8}\)/g;
const MARKUP = /[\u02E4\u032A()[\]{}.ˈˌ\u02DE\u0303\u02B0\u02B2\u02B7]/gu;

const INVENTORY_PHONE: ReadonlyMap<string, string> = new Map([
  ["aɪ", "aj"],
  ["eɪ", "eː"],
  ["oʊ", "oː"],
  ["əʊ", "oː"],
  ["aʊ", "aw"],
  ["ɔɪ", "oj"],
  ["ɪə", "ija"],
  ["ə", "a"],
  ["ɐ", "a"],
  ["æ", "a"],
  ["ʌ", "a"],
  ["ɜ", "e"],
  ["ɛ", "e"],
  ["ɪ", "i"],
  ["ɨ", "i"],
  ["ʊ", "u"],
  ["ɔ", "o"],
  ["ɒ", "o"],
  ["ø", "e"],
  ["œ", "e"],
  ["y", "i"],
  ["ɚ", "ar"],
  ["ᵻ", "i"],
  ["ᵊ", ""],
  ["θ", "s"],
  ["ð", "z"],
  ["ŋ", "nɡ"],
  ["ɹ", "r"],
  ["ɾ", "r"],
  ["ɻ", "r"],
  ["ʁ", "ɣ"],
  ["χ", "x"],
  ["ɫ", "l"],
  ["ʤ", "dʒ"],
  ["ʧ", "tʃ"],
  ["ç", "ʃ"],
  ["c", "k"],
  ["g", "ɡ"],
  ["ɟ", "ɡ"],
  ["ʝ", "j"],
  ["ɲ", "nj"],
  ["ʎ", "lj"],
  ["ɕ", "ʃ"],
  ["ʂ", "ʃ"],
  ["ʐ", "ʒ"],
  ["ɖ", "d"],
  ["ʈ", "t"],
  ["β", "b"],
  ["ɸ", "f"],
  ["ʋ", "w"],
  ["ɥ", "w"],
  ["ɰ", "w"],
  ["ʦ", "ts"],
  ["ʣ", "dz"],
  ["ʨ", "tʃ"],
  ["ʥ", "dʒ"],
  ["ɯ", "u"],
  ["ɤ", "o"],
  ["ʡ", "ʔ"],
  ["ɦ", "h"],
  ["ɧ", "ʃ"],
  ["ɱ", "m"],
  ["ɴ", "n"],
  ["ɳ", "n"],
  ["ɽ", "r"],
  ["ʀ", "r"],
  ["ᵝ", ""],
]);
const STRAY = new RegExp(
  [...INVENTORY_PHONE.keys()].sort((a, b) => b.length - a.length).join("|"),
  "gu",
);

const LONG_CONSONANT = new RegExp(`([^${V}ː])ː`, "gu");
const TRIPLE_CONSONANT = new RegExp(`([^${V}ː])\\1\\1+`, "gu");
const PROCLITIC_HIATUS = new RegExp(`^([wblf]i|wu)(?=[${V}])`, "u");
const GLIDE = new RegExp(`(?<=[^${V}ːj])iː?(?=[${V}])`, "gu");
const BACK_PAIR = /ɑː?aː?|aː?ɑː?/gu;
const DOUBLE_VOWEL = new RegExp(`([${V}])ː?\\1ː?`, "gu");

const LONG_VOWEL = new RegExp(`[${V}]ː`, "gu");
const FINAL_LONG_BEFORE_GEMINATE = new RegExp(`([${V}]ː)(${CONSONANT})\\2$`, "u");
const LONG_BEFORE_CLUSTER = new RegExp(`([${V}])ː(?=(${CONSONANT})(${CONSONANT}))`, "gu");
const PROCLITIC_DOUBLE_GLOTTAL = /^((?:li|wi|wu|bi|fi|ha|ʕa|ka)ʔ)ʔ/u;

const STRESS_OR_VOWEL = new RegExp(`ˈ|[${V}]ː?`, "gu");
const STRESS_MARK = /[ˈˌ]/gu;
const NUCLEUS = new RegExp(`[${V}]ː?`, "gu");
const CONSONANTS = new RegExp(CONSONANT, "gu");

export function stripMarkup(ipa: string): string {
  return ipa.replace(LANGUAGE_MARK, "").replace(MARKUP, "");
}

export function prepareWord(word: string): string {
  return stripMarkup(word)
    .replace(LONG_CONSONANT, "$1$1")
    .replace(STRAY, (symbol) => INVENTORY_PHONE.get(symbol)!)
    .replace(LONG_CONSONANT, "$1$1")
    .replaceAll("ːː", "ː")
    .replace(TRIPLE_CONSONANT, "$1$1")
    .replace(PROCLITIC_HIATUS, "$1ʔ")
    .replace(GLIDE, "j")
    .replace(BACK_PAIR, "ɑː")
    .replace(DOUBLE_VOWEL, "$1ː");
}

function keepLastLongVowel(word: string): string {
  const last = [...word.matchAll(LONG_VOWEL)].at(-1)?.index;
  return word.replace(LONG_VOWEL, (vowel, offset) => offset === last ? vowel : vowel[0]);
}

function shortenBeforeCluster(word: string): string {
  return word
    .replace(FINAL_LONG_BEFORE_GEMINATE, "$1$2")
    .replace(
      LONG_BEFORE_CLUSTER,
      (long, vowel, first, second) => "eo".includes(vowel) && first !== second ? long : vowel,
    );
}

function repairVowel(suffix: string): string {
  if (suffix.startsWith("hu") || suffix.startsWith("kum")) return "u";
  return suffix.startsWith("ha") ? "a" : "i";
}

function breakTripleClusters(word: string): string {
  let out = "";
  let run = 0;
  let offset = 0;
  for (const char of word) {
    if (VOWELS.has(char)) {
      run = 0;
    } else if (!MARKS.includes(char)) {
      run += 1;
      if (run === 3) {
        out += repairVowel(word.slice(offset));
        run = 1;
      }
    }
    out += char;
    offset += char.length;
  }
  return out;
}

function addInitialGlottal(word: string): string {
  return VOWELS.has(word[0]) ? "ʔ" + word : word;
}

export function finishWord(
  word: string,
  repairClusters: boolean,
  keepLongBeforeCluster: boolean,
): string {
  let out = keepLastLongVowel(word);
  if (!keepLongBeforeCluster) out = shortenBeforeCluster(out);
  if (repairClusters) out = breakTripleClusters(out);
  return addInitialGlottal(out).replace(PROCLITIC_DOUBLE_GLOTTAL, "$1");
}

export function shortenUnstressed(word: string): string {
  let stressed = false;
  return word.replace(STRESS_OR_VOWEL, (token) => {
    const kept = token === "ˈ" || stressed ? token : token[0];
    stressed = token === "ˈ";
    return kept;
  });
}

export function caireneStress(word: string): string {
  const plain = word.replace(STRESS_MARK, "");
  const nuclei = [...plain.matchAll(NUCLEUS)];
  if (nuclei.length === 0) return plain;

  const last = nuclei.length - 1;
  const isLong = (i: number) => nuclei[i][0].endsWith("ː");
  const consonantsAfter = (i: number) => {
    const syllableAndOnset = plain.slice(nuclei[i].index, nuclei[i + 1]?.index);
    return syllableAndOnset.match(CONSONANTS)?.length ?? 0;
  };
  const isHeavy = (i: number) => isLong(i) || consonantsAfter(i) >= 2;

  const stressedNucleus = () => {
    if (last === 0) return 0;
    if (consonantsAfter(last) >= (isLong(last) ? 1 : 2)) return last;
    if (isHeavy(last - 1)) return last - 1;
    let heavy = last - 2;
    while (heavy >= 0 && !isHeavy(heavy)) heavy -= 1;
    return (last - heavy) % 2 === 0 ? last - 1 : last - 2;
  };

  const position = nuclei[stressedNucleus()].index;
  return plain.slice(0, position) + "ˈ" + plain.slice(position);
}
