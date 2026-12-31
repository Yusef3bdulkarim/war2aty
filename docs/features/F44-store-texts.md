# F44 · The texts of the Play page for 1.1.0

Approved by the owner on 2026-12-29. For the console on the day of the release; until then the page keeps the 1.0.x texts of [F27-T21](F27-T21-play-console.md), whose other answers still stand.

## Arabic (default)

**Short description** (80 characters at most)

```
صوّر ورقتك، والتطبيق يشرحهالك بصوته: دي إيه، والمطلوب منك، وميعادها
```

**Full description**

```
وصلتك ورقة ومش عارف هي بتقول إيه؟ صوّرها، و«ورقتي» يقراها ويشرحهالك بصوته، بالمصري وبكلام بسيط.

إزاي بيشتغل؟
• صوّر الورقة، أو اختار صورتها من الموبايل، أو ابعتها من واتساب على ورقتي.
• استنى ثواني، والشرح يبدأ لوحده بالصوت.
• هتعرف دي ورقة إيه، والمطلوب منك، والميعاد، وتكلم مين أو تروح فين لو مكتوب.

وكمان
• تذكير بالميعاد قبل ما يفوت.
• كل ورقك محفوظ على موبايلك، وتسمع شرحه تاني حتى من غير إنترنت.
• صوت ست أو صوت راجل، وتقدر تبطأ الكلام أو تسرعه.
• فيديو قصير بيوريك تستخدم التطبيق إزاي.
• زراير كبيرة وخط تقدر تكبره.

خصوصيتك
• صورة الورقة ونصها بيتبعتوا لخدمات خارجية علشان تتقري وتتشرح، ومابنحفظهمش عندنا.
• ورقك المحفوظ على موبايلك، وتقدر تمسحه في أي وقت.
• مافيش حساب ولا إعلانات.
التفاصيل كاملة: https://yusef3bdulkarim.github.io/war2aty/privacy.html

مهم تعرف
«ورقتي» بيساعدك تفهم ورقتك، ومش استشارة قانونية ولا طبية ولا مالية، ومالوش علاقة بأي جهة حكومية. وممكن يغلط في رقم أو تاريخ. قبل أي قرار أو دفع، راجع الورقة الأصلية أو اسأل الجهة اللي طلعتها.

التطبيق مجاني، ومحتاج إنترنت علشان يشرح ورقة جديدة، وليك 4 ورقات في اليوم.

للتواصل: war2aty.support@gmail.com
```

**What's new** (500 at most)

```
ورقتي بقى يشرحلك الورقة بصوته!
• صوّر، والشرح يبدأ لوحده، بصوت ست أو راجل.
• ابعت الورقة من واتساب على ورقتي على طول.
• شكل جديد أسهل، وفيديو يوريك تستخدمه إزاي.
• قراية أدق للتواريخ.
• 4 ورقات كل يوم بدل 3.

مهم: الورق المحفوظ في النسخة القديمة والتذكيرات المربوطة بيه هيتمسحوا مع التحديث. لو محتاج حاجة منهم، اكتبها عندك قبل ما تحدّث.
```

## English (en-US)

**Short description**

```
Photograph a paper and hear it explained: what it is, what to do, and by when.
```

**Full description**

```
Got a paper and don't know what it says? Photograph it, and War2aty reads it and explains it out loud, in simple Egyptian Arabic.

How it works
• Photograph the paper, choose its photo from your phone, or share it from WhatsApp.
• Wait a few seconds, and the explanation starts speaking by itself.
• You learn what the paper is, what you must do, the date, and whom to call or where to go if the paper says so.

Also
• A reminder before the date passes.
• Your papers are kept on your phone, and you can hear them again even without internet.
• A woman's or a man's voice, slower or faster.
• A short video that shows how to use the app.
• Big buttons, and text you can make larger.

Your privacy
• The photo and its text are sent to outside services to be read and explained. We don't keep them.
• Your saved papers are on your phone, and you can delete them at any time.
• No account and no ads.
Full details: https://yusef3bdulkarim.github.io/war2aty/privacy.html

Please note
War2aty helps you understand your paper. It is not legal, medical or financial advice, and it is not connected to any government body. It can get a number or a date wrong. Before any decision or payment, check the original paper or ask whoever issued it.

The app is free, needs internet to explain a new paper, and explains 4 papers a day.

Contact: war2aty.support@gmail.com
```

**What's new**

```
War2aty now explains your paper out loud!
• Take a photo and the explanation starts by itself, in a woman's or a man's voice.
• Share a paper straight from WhatsApp.
• A simpler look, and a short video that shows you how.
• Dates are read more accurately.
• 4 papers a day instead of 3.

Important: papers saved in the old version, and their reminders, are deleted by this update. If you need anything from them, write it down before you update.
```

## Data safety

On 2026-12-31 the form in the console did not match F27-T21 §6B: its preview showed only photos as shared, and "no data collected". It was filled in again that day, and the preview was checked before saving:

| Type | Collected | Shared | Ephemeral | Required | Purposes |
|---|---|---|---|---|---|
| Photos | yes | yes | no | yes | App functionality |
| Files and docs (the text of the paper) | yes | yes | no | yes | App functionality |
| Crash logs | yes | no | no | yes | App functionality, Analytics |
| Diagnostics | yes | no | no | yes | App functionality, Analytics |
| Device or other IDs | yes | no | no | yes | App functionality, Fraud prevention, security and compliance |

Two answers differ from §6B:

- **Files and docs is required.** The switch that stopped the text from being sent was removed in F35.
- **Photos and text are not ephemeral.** We keep neither, but the outside services may keep them for a while, as the policy says.

## Screenshots

Seven new pictures, approved by the owner on 2026-12-30, in `store/screenshots/ar/`, to be uploaded in this order. The wide picture (`store/feature-graphic.png`) stays the old one: his choice.

1. ورقة مش فاهمها؟
2. اسمعها بتتشرح
3. اعرف المطلوب منك
4. ما يفوتكش ميعاد
5. ابعتها من واتساب
6. وورقتي يشرحها
7. ورقك كله معاك

- They are one strip: a phone is split over 1 and 2, and over 5 and 6. The owner checked the store on 2026-12-30: a phone in Arabic starts from the right, a phone in English from the left. So there are two sets, each for its own listing: `ar/` runs from right to left, and `en-US/` from left to right. **Never put one set in the other listing: the halves of the phone would not meet.**
- The words are Arabic in both sets, because the app is only in Arabic (the owner, 2026-12-30). Only the direction changes.
- The screens are the app's own pages, taken from its code, with made-up papers. The chat in 5 is a plain drawing.
- To draw them again: put `docs/design/F44-store/tools/capture.dart.txt` in `test/` as a Dart file and run it with `--dart-define=OUT=<folder>`, then `cut.py`, then `gofull.sh`. The set for the English listing is `full.html?from-left`. The words are in `full.html`, and `store_captions_test` compares them with its list.
- For iPhone the same strip is drawn with an iPhone's frame and sizes, when that version exists.
