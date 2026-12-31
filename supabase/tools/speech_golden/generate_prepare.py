import gzip
import hashlib
import json
import random
import sys
from pathlib import Path

sys.path.insert(0, "/model/code")

from arz_frontend import normalize as NZ
from arz_frontend.gender import FEMALE_NAMES
from tiny_voca import infer
from tiny_voca import text as frontend

REPO_DIR = Path(__file__).resolve().parents[3]
FIXTURES = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech"
GOLDEN = FIXTURES / "golden.jsonl.gz"
OUTPUT = FIXTURES / "prepare.json.gz"
SEED = 20261211
RANDOM_TEXTS = 6_000
WESTERN_DIGITS = str.maketrans("٠١٢٣٤٥٦٧٨٩", "0123456789")

FRAGMENTS = [
    "محمد", "الفاتورة", "بتاعك", "جنيه", "الساعة", "الساعه", "صباحا", "مساء", "بالليل", "الصبح",
    "تمااااام", "ههههه", "هههه", "هاهاها", "هاها", "خخخخ", "هعهع", "ممكككن", "جمممميل", "اللللي",
    "مجننني", "مممكن", "هممم", "بجددد", "لاا", "رأيي", "يااااه", "وووو", "ال", "ال ", " ال", "ب", "ل",
    "و", "ف", "ك", "ع", "بْ", "لْ", "ت", "ج", "ص", "ق", "ش", "ڤ", "گ", "پ", "چ", "ژ", "ة", "ء", "أ",
    "إ", "آ", "ى", "ؤ", "ئ", "بِ", "مُحَمَّد", "فاطمة", "ريم", "أحمد", "هدي", "سارة", "ساره", "اسماء",
    "مها", "ليلي", "آية", "اية", "د.", "د/", "د .", "أ.", "ا/", "أ /", "م.", "م/", "ك/", "ك.", "أ.د.",
    "أ. د", "ا.د", "ش.", "ش .", "ص.ب", "ص . ب.", "ق.م", "ق. م.", "ج.م.ع", "ج . م . ع .", "إلخ", "الخ.",
    "إلخ .", "ت:", "ت/ ", "ت :", "الـ", "بـ", "لـ", "وبالـ", "ـ", "كـــ", "عالـ", "فالـ", "ولـ", "ـــ",
    "WiFi", "iPhone", "OK", "ok", "Dr.", "Mr.", "Mrs.", "Prof.", "Eng.", "vs", "VS.", "v.s", "Vs", " x ",
    "×", "X", "OTP", "PIN", "CVV", "code", "Code", "CODE", "ID", "OTP: ", "ID #", "code بتاعك ",
    "km/h", "kmh", "kph", "KM/H", "°C", "°f", "° c", "°", "10am", "5 PM", "9:30 p.m.", "12AM", "3a.m",
    "11 pm", "7:05am", "$100", "$ 5", "US$ 5", "USD20", "50 EGP", "100LE", "L.E. 20", "L.E 3", "le 7",
    "€30", "EUR 9", "£5", "20 SAR", "AED 30", "aed30", "15 kwd", "QAR 2", "5 dollars", "1 dollar",
    "3 euros", "2 euro", "10 ج.م", "10 ج . م .", "15 جم.", "20ج", "20 ج", "9 جنيه", "1st", "2nd",
    "23rd", "11th", "5TH", "101st", "1ST", "10k", "1.5k", "100K", "4K", "8K", "5M", "1.2M", "1.25k",
    "0.1k", "1.1k", "3m", "4g", "5G", "500g", "2g", "100MB", "5km", "2.5kg", "1,5 kg", "3 x 4", "4×5",
    "2X3", "16GB", "4 gb", "500ml", "3GHz", "5000mAh", "10kWh", "COVID-19", "rock'n'roll", "AT&T",
    "don’t", "it's", "B&", "e-mail", "Wi-Fi", "aب", "بa", "الـWiFi", "بـiPhone", "ﻻ", "ﷺ", "ٱلله",
    "عَلىٰ", "الرحمٰن", "هٰذا", "ک", "ی", "ھ", "ۀ", "ڨ", "ٲ", "٣", "۴", "١٢٣", "٫", "٢٫٥", "٬", "٪",
    "½", "¾", "⅓", "1½", "www.google.com", "https://war2aty.app/help", "http://x.eg/a_b-c",
    "info@war2aty.com", "a.b+c@mail.co.uk", "WWW.FB.COM", "user_1@test.org", "https://حكومة.مصر",
    "www.site.gov.eg/123", "ftp.site.io", "https://a.net:8080/x", "mail@x.edu.eg", "x@y", "a@b.c",
    ":D", ":)", ";-)", "xD", "XDD", "<3", "</3", "^_^", "-_-", "T_T", ":'(", ":P", "=]", "o_O", "&", " & ",
    " - ", "—", "–", "-", "--", "‐", "−", "…", "...", "....", "،", "؛", "؟", "?", "!", ".", ":", ";", ",",
    "«", "»", "\"", "“", "”", "„", "‹", "›", "'", "’", "`", "‘", "‚", "‛", "(", ")", "[1]", "[ملحوظة]",
    "[", "]", "(رويترز)", "(AFP)", "(أ ف ب)", "(ا ف ب)", "(ap.)", "(Reuters.)", "(فرانس برس)",
    "(associated press)", "(AssociatedPress)", "(أسوشيتد برس)", "#", "@", "%", "*", "/", "+", "=",
    "😀", "👍🏽", "❤️", "★", "©", "™", "‏", "​", "‌", "‍", " ", "﻿",
    "­", "؜", "ٰ", "ٓ", "⁦", "‮", "　", "\x0b", "\x1c", "\x85", " ",
    "Ωμέγα", "привет", "שלום", "हिन्दी", "中文", "日本語", "한국", "ｆｕｌｌ", "𠀀", "𝟏𝟐", "²", "x²",
    "ſt", "ſar", "Kwd", "İd", "ıd", "5ſt", "5 ſar", "5 Kwd", "5", "12", "2024", "0100 123 4567", "19999",
    "3.5", "1,000", "007", "ب ", "و ", "بْ ", "ال ", "ل محمد", "ع الطريق", "ك ده", "ف البيت", "  ", "\t",
    "\n", "{", "}", "{x}", "{5}", "_", "~", "|", "\\", "<", ">", "^", "ـمحمد", "بالـ5", "ال5", "بـ 20",
]

EDGE_TEXTS = [
    "", " ", "\t\n", "ـ", "...", "؟؟؟", "WiFi", "الـWiFi بتاعك", "ابعتلي على info@war2aty.com يا محمد",
    "ادخل على www.war2aty.app/help دلوقتي", "https://example.com/a?b=1 وخلاص", "رقمي 0100 123 4567",
    "الساعة 10am والساعة 5 PM", "اتقابلنا 9:30 p.m. امبارح", "الحساب $100 و 50 EGP و 100LE",
    "المبلغ L.E. 250.50 بس", "سعرها 20 SAR او AED 30", "دفعت 10 ج.م و 15 جم. و 20ج", "5 dollars بس",
    "الدور 1st والـ 2nd والـ 11th", "عندي 10k متابع و 1.5k لايك و 4K و 5M", "النت 4g والوزن 500g",
    "الباقة 100MB و 5km و 2.5kg", "المقاس 3 x 4 او 4×5", "الحرارة 30°C النهارده", "السرعة 120 km/h",
    "Dr. Ahmed و Mr. Smith", "الأهلي vs الزمالك", "OTP: 123456 ومتقولوش لحد", "الـ ID بتاعي 98765",
    "code بتاعك 4421", "ت: 0100", "ت/ +20 100", "د. فاطمة ود. محمد", "د/ ساره و أ/ اسماء", "أ.د. هدى",
    "م. ريم و م/ أحمد", "ك/ مها", "ش. التحرير", "ص.ب 123 القاهرة", "سنة 500 ق.م", "ج.م.ع",
    "كتب وأقلام إلخ.", "الخ", "الـــفاتورة بـــتاعتك", "تمااااام يا باشا", "ههههههه", "هاهاها", "خخخخخ",
    "ممكككن", "اللللي", "لاا", "ال كتاب", "قال ال", "ب البيت", "و محمد", "ع الطريق", "بْ ده", "ج",
    "ص", "ق", "ت ث", "ب ِ", "ﻻ ﷺ ٱلله", "عَلىٰ الرحمٰن هٰذا", "کتاب یوم ھو", "٣٫٥ و ١٬٠٠٠ و ٥٪",
    "½ كيلو", "نص 1½", "Ωμέγα привет 中文 عربي", "عربي 😀 تاني 👍🏽", "مثلا [1] و [ملحوظة] كده",
    "القاهرة (رويترز) - قال", "(AFP) خبر", "\"مرحبا\" «أهلا» “هاي”", "it's don't rock'n'roll",
    "AT&T و B&Q", "محمد & أحمد", "محمد - أحمد", "- محمد", "محمد -", "محمد—أحمد", "a-b",
    ":D :) ;-) xD <3 ^_^ -_- T_T", "ok:D", "سعر 1.1k", "10 ſt", "ſar 5", "5 ſar", "5 Kwd", "İ 5 USD",
    "ı5 USD", "(assocİated press)", "(assocıated press)", "5ıst", "www.x.com/²", "a@b.c²",
    "5 dollarsİ", "Ahmed 5th", "5th", "4K", "4k", "1.5M", "0.5k", "1e3k", "9" * 400 + "k",
    "aمحمد بa محمدWiFi", "ـــ ـ", "بـ", "الـ", "{5}", "{x} 5", "$", "€ £ $", "US$", "100 US$",
    "‏‎محمد​", "محمد أحمد", "محمد　أحمد", "محمد\x85أحمد", "محمد\x1cأحمد",
]


def golden_records():
    with gzip.open(GOLDEN, "rt", encoding="utf-8") as rows:
        next(rows)
        return [json.loads(row) for row in rows]


def corpus_inputs(records):
    seen = set()
    original = NZ._prepare

    def recording(text, latin="translit"):
        if latin != "translit":
            raise SystemExit(f"the corpus used latin={latin!r}")
        seen.add(text)
        return original(text, latin)

    NZ._prepare = recording
    try:
        for record in records:
            pieces = [utterance["text"] for utterance in record.get("utterances", [])]
            pieces += infer.sentences(infer.finished(record["text"].translate(WESTERN_DIGITS)))
            for piece in pieces:
                try:
                    frontend.phonemize(piece)
                except frontend.NothingToPronounce:
                    pass
    finally:
        NZ._prepare = original
    return sorted(seen)


def table_texts():
    texts = []
    for name in sorted(FEMALE_NAMES):
        texts.append(f"د. {name} جت")
    for title in ("أ.د.", "د/", "أ.", "ا/", "م.", "ك/"):
        for name in ("فاطمة", "ساره", "اسماء", "هدي", "محمد", "ال"):
            texts.append(f"{title} {name}")
    for letter in NZ._LETTER_NAME:
        texts += [letter, f"كلمة {letter} كلمة", f"{letter}َ", f"{letter}ْ كلمة"]
    for particle in NZ._PARTICLE_MARK:
        texts += [f"{particle} كلمة", f"{particle} 5", f"{particle} WiFi", f"{particle}ْ كلمة"]
    for source in list(NZ._FOLD):
        texts.append(f"كلمة{chr(source)}كلمة {chr(source)}")
    forms = [chr(c) for c in range(0xFB50, 0xFE00)] + [chr(c) for c in range(0xFE70, 0xFF00)]
    for start in range(0, len(forms), 16):
        texts.append("كلمة " + " ".join(forms[start:start + 16]) + "".join(forms[start:start + 16]))
    scripts = [0x370, 0x3FF, 0x400, 0x52F, 0x530, 0x58F, 0x590, 0x5FF, 0x900, 0xDFF, 0xE00, 0xEFF, 0xF00,
               0xFFF, 0x1000, 0x109F, 0x10A0, 0x10FF, 0x1200, 0x137F, 0x3040, 0x30FF, 0x3100, 0x312F,
               0x3130, 0x318F, 0x3400, 0x4DBF, 0x4E00, 0x9FFF, 0xAC00, 0xD7AF, 0x20000, 0x2CEAF, 0xFF00,
               0xFFEF, 0x36F, 0x1100, 0x2CEB0, 0x1FFFF, 0xFFF0]
    texts.append(" ".join(f"ك{chr(c)}ك" for c in scripts))
    return texts


def random_text(picks):
    separators = ["", " ", " ", " ", "  ", "\t", "\n", " "]
    return "".join(picks.choice(FRAGMENTS) + picks.choice(separators) for _ in range(picks.randint(1, 8)))


def slot_entry(slot):
    return [slot.ipa, slot.display, slot.numeric, slot.hand]


def evaluate(text):
    captured = {}
    original = NZ._numbers

    def numbers(prepared, slots):
        captured["before"] = prepared
        captured["before_slots"] = len(slots.items)
        out = original(prepared, slots)
        captured["numbers"] = out
        captured["numbers_slots"] = len(slots.items)
        return out

    NZ._numbers = numbers
    try:
        result, slots, stats = NZ._prepare(text)
    except Exception as error:
        return {"input": text, **captured, "raises": type(error).__name__}
    finally:
        NZ._numbers = original
    return {"input": text, **captured, "after": result, "stats": stats,
            "slots": [slot_entry(slot) for slot in slots.items]}


def main():
    records = golden_records()
    from_corpus = corpus_inputs(records)
    picks = random.Random(SEED)
    extra = set(EDGE_TEXTS) | set(table_texts()) | set(FRAGMENTS)
    extra |= {record["text"].translate(WESTERN_DIGITS) for record in records}
    extra |= {random_text(picks) for _ in range(RANDOM_TEXTS)}
    corpus_cases = [evaluate(text) for text in from_corpus]
    extra_cases = [evaluate(text) for text in sorted(extra - set(from_corpus))]
    if any("raises" in case for case in corpus_cases):
        raise SystemExit("the reference raised on a corpus input")
    fixture = {
        "meta": {
            "seed": SEED,
            "golden_sha256": hashlib.sha256(GOLDEN.read_bytes()).hexdigest(),
            "source": "arz_frontend.normalize._prepare at the golden image's model revision, latin='translit'",
            "corpus": "every text _prepare receives while tiny_voca.text.phonemize reads each golden "
                      "utterance and each sentence of each golden text",
            "case": "before/before_slots = the text and slot count _numbers receives; numbers/numbers_slots = "
                    "what it returns; after/stats/slots = what _prepare returns",
        },
        "female_names": sorted(FEMALE_NAMES),
        "corpus": corpus_cases,
        "extra": extra_cases,
    }
    body = json.dumps(fixture, ensure_ascii=False, separators=(",", ":")) + "\n"
    with open(OUTPUT, "wb") as raw, gzip.GzipFile(fileobj=raw, mode="wb", compresslevel=9, mtime=0, filename="") as packed:
        packed.write(body.encode("utf-8"))
    raising = sum("raises" in case for case in extra_cases)
    print(f"corpus={len(corpus_cases)} extra={len(extra_cases)} raising={raising} -> {OUTPUT}")


if __name__ == "__main__":
    main()
