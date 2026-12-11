import gzip
import json
import random
import sys
from pathlib import Path

sys.path.insert(0, "/model/code")

from arz_frontend import normalize as NZ

REPO_DIR = Path(__file__).resolve().parents[3]
OUTPUT = REPO_DIR / "supabase" / "tests" / "fixtures" / "speech" / "read_numbers.json.gz"
SEED = 20261211
TEMPLATE_ROUNDS = 40
RANDOM_TEXTS = 6_000

DIGIT_SETS = {
    "arabic_indic": "٠١٢٣٤٥٦٧٨٩",
    "persian": "۰۱۲۳۴۵۶۷۸۹",
    "devanagari": "०१२३४५६७८९",
    "fullwidth": "０１２３４５６７８９",
    "math_bold": "".join(chr(0x1D7CE + i) for i in range(10)),
}

CUES = [cue for cue in NZ._DIGIT_CUES.split("|")]
CALL_VERBS = NZ._CALL_VERB.split("|")
NOUNS = sorted(NZ._NO_CONSTRUCT | NZ.UNIT_NOUNS | NZ._SCALE_NOUNS | set(NZ._T_PLURAL)) + [
    "كتب", "أيام", "ساعات", "سنين", "طلبات", "مرات", "أرقام", "دقايق", "قطع", "شهور", "كتاب", "جنيهات",
]
LABELS = sorted(NZ._LABEL_BEFORE)
DATE_WORDS = sorted(NZ._DATE_BEFORE) + ["يَوْم", "بِتاريخ", "الموافقِ"]
CONTEXT = [
    "النتيجة", "الماتش", "مباراة", "كسب", "خسروا", "اتعادل", "هدف", "أهداف", "جون", "مواعيد", "الساعة",
    "ساعات", "الساعه", "الصبح", "بالليل", "مساء", "صباح", "ص", "م", "سنة", "عام", "سنه", "الدور",
    "الفصل", "يوم", "تليفون", "اتصل", "ابعت", "على", "رقم", "كود", "من", "في", "و", "ب", "ال", "لل",
    "بال", "وبال", "فال", "وال", "ل", "ف", "ك", "بِ", "وَ", "محمد", "الفاتورة", "بتاعك", "دفعت", "جنيه",
]
NUMBER_SLOTS = ["", "", ""]
LATIN_SLOTS = ["", ""]
SEPARATORS = [" ", "  ", "", "\t", "\n", " , ", "، ", ". ", ": ", "؟ ", " "]


def number(picks):
    kind = picks.randrange(14)
    if kind == 0:
        return str(picks.randrange(0, 13))
    if kind == 1:
        return str(picks.randrange(13, 32))
    if kind == 2:
        return str(picks.randrange(32, 100))
    if kind == 3:
        return str(picks.randrange(100, 1000))
    if kind == 4:
        return str(picks.choice([100, 200, 300, 500, 900, 1000, 3000, 5000, 10000, 11000, 2000]))
    if kind == 5:
        return str(picks.randrange(1000, 10000))
    if kind == 6:
        return str(picks.randrange(10000, 1000000))
    if kind == 7:
        return "19" + "".join(picks.choice("0123456789") for _ in range(3))
    if kind == 8:
        return "0" + "".join(picks.choice("0123456789") for _ in range(picks.randrange(1, 12)))
    if kind == 9:
        return "".join(picks.choice("123456789") for _ in range(picks.randrange(7, 16)))
    if kind == 10:
        return picks.choice("123456789") + "0" * picks.randrange(6, 40)
    if kind == 11:
        return picks.choice("123456789") + "".join(picks.choice("0123456789") for _ in range(picks.randrange(16, 40)))
    if kind == 12:
        return str(picks.choice([1900, 1999, 2000, 2024, 2099, 2100, 1445, 1500, 500, 120]))
    return str(picks.randrange(0, 61))


def small(picks, top):
    return str(picks.randrange(0, top + 1))


def two(picks, top):
    return small(picks, top).zfill(picks.choice([1, 2]))


def digit_run(picks, low, high):
    return "".join(picks.choice("0123456789") for _ in range(picks.randrange(low, high + 1)))


def phone(picks):
    separator = picks.choice([" ", ".", "-"])
    groups = ["0" + digit_run(picks, 0, 4)] + [digit_run(picks, 1, 8) for _ in range(picks.randrange(1, 6))]
    return separator.join(groups)


TEMPLATES = [
    lambda p: f"{number(p)}{p.choice([' + ', '+', ' × ', 'x', ' X ', '*', ' ÷ ', '=', ' = '])}{number(p)}",
    lambda p: f"{two(p, 40)}{(s := p.choice('/.-'))}{two(p, 15)}{s}{p.choice([small(p, 99).zfill(2), str(p.randrange(1900, 2100))])}",
    lambda p: f"{p.randrange(1900, 2100)}{(s := p.choice('/-'))}{two(p, 15)}{s}{two(p, 40)}",
    lambda p: f"{two(p, 31)}/{two(p, 12)}/{p.randrange(1990, 2030)}{p.choice(['', '/', '-5', ' م'])}",
    lambda p: f"+{p.choice(['', ' '])}{digit_run(p, 1, 3)} {digit_run(p, 2, 4)} {digit_run(p, 3, 4)}{p.choice(['', ' ' + digit_run(p, 2, 4)])}",
    lambda p: phone(p),
    lambda p: f"{p.choice(['0 100', '0.5', '0 1 0 0 1 2 3 4', '0 3 5 7 11 13', '0100 1 2 3 4567', '02-2345-6789', '012 34', '0100.123.4567', '0100.1234567'])}",
    lambda p: f"{p.choice(CUES)}{p.choice(['', ' الطلب', ' خدمة العملاء', ' التفعيل'])}{p.choice(['', ' هو', ' بتاعك', ' على'])}{p.choice(['', ':', ' :', '#', '：'])} {digit_run(p, 2, 14)}",
    lambda p: f"{p.choice(CUES)} {digit_run(p, 2, 5)}{p.choice([' ', '-'])}{digit_run(p, 2, 5)}",
    lambda p: f"{p.choice(['', 'و', 'ف'])}{p.choice(CALL_VERBS)}{p.choice(['', ' بينا', ' خدمة العملاء', ' يا محمد بسرعة'])} {p.choice(['على', 'علي', 'ع'])}{p.choice(['', ':', ' #'])} {digit_run(p, 2, 11)}{p.choice(['', ' أرقام', ' من', ' دلوقتي', ' جنيه', '.5'])}",
    lambda p: (lambda g: f"{g[0]}{p.choice([' ', '-'])}{g[1]} {g[2]} {g[3]}")(
        p.choice([[digit_run(p, 4, 4) for _ in range(4)], [str(p.randrange(1900, 2100)) for _ in range(4)], ["2008"] * 4])),
    lambda p: f"{p.choice(['', '+', '.', 'رقم '])}19{digit_run(p, 3, 3)}{p.choice(['', ' جنيه', ' دلوقتي', ' من', '00', '.5', ' بس'])}",
    lambda p: f"{p.choice(['', 'الساعة ', 'بكره '])}{small(p, 14)}{p.choice(['', ' '])}{p.choice(['ص', 'صباحا', 'صباحاً', 'صباحًا', 'م', 'مساء', 'مساءً', 'مساءا', 'مساءًا', 'مصر'])}{p.choice(['', ' الصبح', ' في البيت'])}",
    lambda p: f"{small(p, 30)}{p.choice([':', ' :', ': ', ' : '])}{small(p, 70).zfill(2)}{p.choice(['', ':' + small(p, 59).zfill(2)])}{p.choice(['', ' ', ' ص', 'م', ' الصبح', ' بالليل', ' مساء', ' مساءً', ' صباحًا', ' مصر'])}",
    lambda p: f"{p.choice(['', 'ال', 'و', 'ف', 'ب', 'لل', 'بال'])}{p.choice(['ساعة', 'ساعه'])}{p.choice(['', ' '])}{small(p, 30)}{p.choice(['', ' ص', ' م', ' الصبح', ' بالليل', ':30', '.5', ' كتب'])}",
    lambda p: f"{small(p, 999)}{p.choice([':', ' : ', ': '])}{small(p, 999)}{p.choice(['', ':', ' هدف'])}",
    lambda p: f"{number(p)} {small(p, 9)}/{small(p, 12)}{p.choice(['', '/', ' كيلو'])}",
    lambda p: f"{p.choice(['', p.choice(DATE_WORDS) + ' ', 'محمد '])}{small(p, 40)}{p.choice(['/', ' / ', '/ '])}{small(p, 15)}",
    lambda p: f"{small(p, 9999)}/{p.choice([small(p, 9999), '0', '1000', '2025'])}",
    lambda p: f"{small(p, 999)}{''.join(',' + digit_run(p, 3, 3) for _ in range(p.randrange(1, 7)))}{p.choice(['', '.' + digit_run(p, 1, 4), ',5', '.'])}",
    lambda p: f"{small(p, 999)}{''.join('.' + digit_run(p, 3, 3) for _ in range(p.randrange(1, 6)))}{p.choice(['', ' جنيه', '.5'])}",
    lambda p: f"{p.choice([small(p, 20), '0', '99', number(p)])}{p.choice(['.', ',', chr(0xE0F0)])}{p.choice(['5', '50', '25', '75', '2', '125', '0', '05', '1', '2345', '333', '500', '250', '001'])}{p.choice([' ', ''])}{p.choice(['مليون', 'مليار', 'ألف', 'الف', 'ملايين', 'مليونين'])}",
    lambda p: f"{p.choice([small(p, 99), '0', number(p)])}{p.choice(['.', ',', chr(0xE0F0)])}{digit_run(p, 2, 2)}{p.choice([' ', ''])}{p.choice(['جنيه', 'جنية', 'دولار', 'يورو', 'جنيهات', 'ريال'])}",
    lambda p: f"{number(p)}{p.choice(['.', ',', chr(0xE0F0)])}{p.choice(['5', '50', '25', '75', '0', '00', '000', '05', '500', '1250', digit_run(p, 1, 6)])}{p.choice(['', '.5', ',3', ' كيلو'])}",
    lambda p: p.choice([f"{number(p)}{p.choice(['%', ' %', '%%'])}", f"%{p.choice(['', ' '])}{number(p)}", f"{p.choice(NUMBER_SLOTS)}%", "% بس"]),
    lambda p: f"{number(p)}{p.choice(['', ' '])}°{p.choice(['', ' ', 'C', ' c', 'F', 'f', ' س', 'م', 'مصر', 'Cx'])}",
    lambda p: f"{p.choice(['', p.choice(CONTEXT) + ' '])}{number(p)}{p.choice(['-', ' - ', '–', ' –'])}{number(p)}{p.choice(['', '-3', '.5', ' جنيه'])}",
    lambda p: f"{p.choice(['', 'x', 'محمد ', '5', p.choice(NUMBER_SLOTS), 'ـ'])}{p.choice(['-', '−', '- '])}{number(p)}",
    lambda p: f"{p.choice(['', 'سنة ', 'عام ', 'سنه ', 'في '])}{p.choice([number(p), str(p.randrange(1, 2100))])}{p.choice(['', ' '])}{p.choice(['م', 'هـ', 'ه', 'م²', 'م2', 'مصر', 'ه3'])}",
    lambda p: f"{p.choice([number(p), p.choice(NUMBER_SLOTS)])}{p.choice(['', ' '])}{p.choice(['كم/س', 'كم / ساعة', 'م²', 'م 2', 'متر مربع', 'كجم', 'كغ', 'كيلوجرام', 'كيلو جرام', 'كم', 'سم', 'مم', 'ملم', 'مل', 'جم', 'غم', 'غ', 'لتر', 'م', 'مصر', 'مَ', 'كمان'])}",
    lambda p: f"{number(p)} {p.choice(['آلاف', 'الاف', 'ألاف', 'ألف', 'الف', 'الفين', 'ألفين'])}{p.choice(['', ' جنيه'])}",
    lambda p: f"{p.choice(['', p.choice(['الدور', 'الفصل', 'بالصف', 'للمرة', 'كتاب']) + ' '])}{p.choice(['وبال', 'وال', 'بال', 'فال', 'لل', 'ال'])}{p.choice(['', ' '])}{number(p)}{p.choice(['', ' ' + p.choice(NOUNS)])}",
    lambda p: f"{p.choice(['', 'محمد '])}{p.choice('بلوفك')}{p.choice(['', 'َ', 'ِ', 'ُ', 'ْ'])}{p.choice(['', ' '])}{number(p)}{p.choice(['', ' ' + p.choice(NOUNS)])}",
    lambda p: f"{p.choice(['', p.choice(LABELS) + ' ', p.choice(['الساعة ', 'ساعة ', 'وساعه ', 'بالساعة'])])}{number(p)}{p.choice(['', ' ' + p.choice(NOUNS), ' ' + p.choice(NOUNS) + 'ٌ', ' ' + p.choice(NOUNS) + '5'])}",
    lambda p: f"{number(p)} {p.choice(NOUNS)}{p.choice(['', ' ' + p.choice(NOUNS), p.choice(LATIN_SLOTS)])}",
]

EDGE_TEXTS = [
    "", " ", "5", "0", "00", "٥", "١٢:٣٠ م", "١٢/٥/٢٠٢٤", "०१२३४५६७", "１２３", "𝟏𝟐𝟑", "𝟏𝟐/𝟓/𝟐𝟎𝟐𝟒",
    "1" + "0" * 400, "9" * 400, "9" * 400 + ".1 مليون", "9" * 400 + ".5 مليون", "9" * 400 + ".25 مليار",
    "1,000,000,000,000,000,000,000", "12,345,678,901,234,567,890", "100 مليون", "300 مليار", "150 مليون",
    "3 جنيه", "3 كتب", "300 جنيه", "11 جنيه", "3 أيام", "3 ايام", "3 إيام", "11 أيام", "التلات أيام", "ال3 أيام",
    "يوم 4 هسافر", "رقم 5", "صفحة 10", "الساعة 3", "ساعة 25", "الساعة 0", "بالساعة 12",
    "الدور ال5", "الدور ال11", "لل5 أيام", "بال3 كتب", "ب20", "بِ 20 جنيه", "و3 أيام", "ك5", "ل100 مليون",
    "النتيجة 0-1", "الماتش خلص 1-3", "مواعيد العمل 9-5", "من 15-20 سنة", "4-1", "5-5", "0-3",
    "15.50 جنيه", "12.40 جنيه", "0.99 دولار", "12.00 يورو", "1.5 مليون", "2.25 مليار", "1.333 مليون",
    "1.5 ألف", "0.5 مليون", "2.5 مليون", "1.2345 مليون", "3.14", "2.05", "0.5", "10.000", "1.000.000",
    "50%", "%50", "50 %", "30°", "30° C", "5°", "11°", "2024م", "1445هـ", "سنة 500 م", "120 م²",
    "100 كم/س", "5 كجم", "10 سم", "3 ألف", "1500 الف", "999 ألف", "1000 آلاف",
    "اتصل على 19777", "ابعت على 3 أرقام", "كلمنا على 0100", "19500 جنيه", "19777 دلوقتي", "19777",
    "رقم الطلب 12345", "كود التفعيل 123", "كود 12", "رمز 1 2 3", "كود 1 2", "رقم 1 23", "الكود 12-3","الرقم القومي 29801011234567",
    "1234 5678 9012 3456", "2008 2008 2008 2008", "1999 2000 2001 2002", "+20 100 123 4567",
    "0100 123 4567", "0100.123.4567", "0 100", "0 1 0 0 1 2 3", "0.5.6", "007", "0000000",
    "3 + 4 = 7", "3×4", "10 ÷ 2", "2 * 3", "-5", "−5", "x-5", "5 -3", "-5",
    "1/2", "3/4", "1 1/2", "2 3/4 كيلو", "يوم 1/1", "بتاريخ 5/12", "2024/2025", "5/0", "13/12", "12/13",
    "5 ص", "5 م", "13 م", "الساعة 5 م", "الساعة 5 مساء", "12:30", "24:00", "25:61", "7:05 الصبح",
    "9:45 بالليل", "10:30:15 ص", "الساعة 3 الصبح", "وساعة 4 م", "3:2", "100:200",
    "5م", " كم", "م²", "5" + "" + "5",
]


def unicode_digits(text, picks):
    table = DIGIT_SETS[picks.choice(sorted(DIGIT_SETS))]
    return "".join(table[int(char)] if "0" <= char <= "9" else char for char in text)


def template_texts(picks):
    texts = []
    for _ in range(TEMPLATE_ROUNDS):
        for template in TEMPLATES:
            text = template(picks)
            texts.append(text)
            if picks.random() < 0.1:
                texts.append(unicode_digits(text, picks))
    return texts


def random_text(picks, pool):
    parts = [picks.choice(pool) if picks.random() < 0.6 else picks.choice(CONTEXT)
             for _ in range(picks.randrange(2, 7))]
    text = parts[0]
    for part in parts[1:]:
        text += picks.choice(SEPARATORS) + part
    return unicode_digits(text, picks) if picks.random() < 0.05 else text


def slot_entry(slot):
    return [list(slot.ipa), slot.display, slot.numeric, slot.hand]


def evaluate(text):
    slots = NZ._Slots()
    try:
        out = NZ._numbers(text, slots)
    except Exception as error:
        return {"input": text, "raises": type(error).__name__}
    return {"input": text, "output": out, "slots": [slot_entry(slot) for slot in slots.items]}


def main():
    picks = random.Random(SEED)
    pool = template_texts(picks)
    texts = set(EDGE_TEXTS) | set(pool)
    texts |= {random_text(picks, pool) for _ in range(RANDOM_TEXTS)}
    texts.add(" ".join(str(i % 97 + 1) for i in range(4000)))
    cases = [evaluate(text) for text in sorted(texts)]
    fixture = {
        "meta": {
            "seed": SEED,
            "source": "arz_frontend.normalize._numbers at the golden image's model revision, called with a fresh _Slots",
            "case": "input = the text _numbers receives; output/slots = what it returns and every slot it added",
        },
        "tables": {
            "no_construct": sorted(NZ._NO_CONSTRUCT),
            "unit_nouns": sorted(NZ.UNIT_NOUNS),
            "date_before": sorted(NZ._DATE_BEFORE),
            "label_before": sorted(NZ._LABEL_BEFORE),
        },
        "cases": cases,
    }
    body = json.dumps(fixture, ensure_ascii=False, separators=(",", ":")) + "\n"
    with open(OUTPUT, "wb") as raw, gzip.GzipFile(fileobj=raw, mode="wb", compresslevel=9, mtime=0, filename="") as packed:
        packed.write(body.encode("utf-8"))
    raising = sum("raises" in case for case in cases)
    print(f"cases={len(cases)} raising={raising} -> {OUTPUT}")


if __name__ == "__main__":
    main()
