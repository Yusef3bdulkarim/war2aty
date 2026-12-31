# CLAUDE.md — Project

<!--
Global rules are in ~/.claude/CLAUDE.md — don't repeat them here.
Only project-specific overrides and Flutter rules go here.
The binding specification is: .claude/doc/war2aty_product_engineering_master_plan.md
When this file and the master plan disagree, the master plan wins.
-->

# Project Context
- **App:** «ورقتي بتقول إيه؟» (War2aty) — يصوّر المستخدم ورقة مطبوعة، فالتطبيق يقراها أونلاين ويشرحها له **بصوته**: دي ورقة إيه، المطلوب منه، والمواعيد التي تحتاج تذكيرًا. مفيش قراية من غير إنترنت؛ الورق المحفوظ بس بيتسمع من غيره.
- **Market / Users:** مصر — المستخدم المصري العادي (مع مراعاة كبار السن وضعاف القراءة/البصر). اللهجة المصرية البسيطة.
- **Platforms:** Android + iOS فقط. Portrait فقط. لا Tablet/Web في الـMVP.
- **Language / Direction:** واجهة عربية بالكامل، **RTL** بالكامل. المستند نفسه قد يكون عربي/إنجليزي/مختلط.
- **Backend:** Supabase Edge Functions (TypeScript/Deno) + Supabase Postgres (عداد الاستخدام فقط). **لا يوجد Firebase.** القراءة والشرح في طلب واحد خلف `explain-document` (بـflag `explain_enabled`، F36): Gemini (Flash-Lite) بيقرا الصورة، وبعده الشرح **Structured Output من النص بس** — Gemini (Flash-Lite) وبعده Groq وبعده Gemma على Cloudflare في نفس الطلب (F48)؛ طلب الشرح ما بيتبعتش معاه الصورة أبدًا. مفيش OCR على الجهاز (Tesseract اتشال في F39-T45)، و`ocr-document` و`analyze-document` فاضلين على السيرفر لنسخ 1.0.x المنشورة بس. الصوت (F42): موديل ONNX جوّه التطبيق، و`speech-tokens` على سيرفرنا بتحوّل نص الكروت لمدخلات الموديل من غير أي مزوّد خارجي. كل المزوّدين على free tier — راجع §7. Azure و Google Document AI اتشالوا (F20-T16).
- **Auth:** Supabase **Anonymous Auth** — لا توجد شاشة تسجيل دخول ظاهرة. هوية تقنية فقط لحماية الخدمة + `installationId` في `flutter_secure_storage`.
- **Privacy (non-negotiable):** صورة الورقة ونصها بيتبعتوا لخدمات خارجية على free tier ممكن تحتفظ بيهم فترة ويراجعهم موظفين عندها — فـ**ممنوع ندّعي إن محدش بيشوف الصورة أو بيقرا النص** (§7). إحنا مابنحفظش الصورة ولا النص على سيرفراتنا ومابنسجّلهمش. الشرح والصورة (مشفّرة) بيتحفظوا لوحدهم على موبايل المستخدم مع كل ورقة. لا تذكير تلقائي بدون مراجعة المستخدم. لا تُسجَّل محتويات المستند في أي Log. النصوص اللي بتظهر للمستخدم متسميش أي مزوّد خدمة.
- **Local data:** Drift + SQLite (مصدر الحقيقة المحلي)، صورة كل ورقة مشفّرة (AES-256-GCM) داخل Application Private Directory، Local Notifications، صوت بموديل على الجهاز.
- **Usage limit:** 4 ورقات ناجحة يوميًا في 1.1.0 (`explain_daily_limit`) و3 في 1.0.x (`daily_limit`)، قابلين للتعديل من Backend runtime config، بحساب يوم `Africa/Cairo`.
- **Status:** MVP جديد من الصفر. التنفيذ **Vertical-Slice-first** (مسار فاتورة كهرباء كامل)، ثم توسعة الميزات. لا تُبنى كل الشاشات دفعة واحدة.

---

# Design System (Waraqti.dc.html) — MANDATORY reference

- **Approved design source:** Claude Design project `Waraqti.dc.html` (imported via DesignSync / MCP). This **supersedes** any old reference to "Casaback" or "Stitch".
- **Font:** Cairo (weights 400–800).
- **Colors:**
  - Brand teal `#0E7C86` · Deep teal `#0A5C64`
  - Ink `#1D2B30` · Secondary text `#5A686E` · Muted `#8A969B`
  - Surfaces (warm off-white): `#E9E6DF` · `#F5F4EF` · `#F2EFE8`
  - Success `#2E9E63` / mint `#34D0B4` · Warning amber `#C77B12` on `#FBEFD8` · Error `#C4362A` on `#FBECEA`
- **Before building any screen/Widget:** match the corresponding design screen precisely — colors, spacing, typography, and states (empty / loading / error / partial).
- **If no design exists for a screen:** stop, tell the user which screen is missing, and wait for the design before writing any UI.
- **Never rely on color alone** to convey state (accompanying text/icon). Large buttons, readable text, support for Large Text.

---

# Section B — Flutter / Dart Specific Rules

<!--
Follow official Dart style guide, Effective Dart, and flutter_lints defaults.
Rules below only cover things that OVERRIDE defaults or encode project decisions.
-->

## 1) Architecture (Feature-Based Clean Architecture)
- Layers: `presentation → domain → data`. Never cross boundaries or mix responsibilities.
- Domain is **completely free of any Flutter/Supabase/Drift/Dio/OCR plugin imports**.
- Code shared across features lives in `core/` or `shared/` — no random cross-feature imports.

## 2) State Management
- **Cubit/Bloc** only — no Riverpod/Provider/GetX.
- Cubits depend on **Use Cases only** — never repositories/data sources/Dio/SQL/Supabase/OCR directly.
- No `BuildContext` inside a Cubit. No single app-wide Cubit.
- `setState` for local UI state only (toggles, focus), scoped to the smallest possible Widget.

## 3) Code Generation — Drift ONLY (strict; narrows global "no build_runner" rule)
- `build_runner` is allowed **exclusively for Drift** (schema/DAOs). Nothing else.
- **`json_serializable` is forbidden** — every DTO writes `fromJson`/`toJson` **manually** (no `.g.dart` files for DTOs).
- **Freezed is forbidden.** Use `sealed class` + pattern matching (Dart 3) for all Cubit states and domain unions (Failures, analysis stages, result variants). Entities/UI models are manually written immutable classes.

## 4) Feature Folder Structure
```
features/{feature_name}/
├── data/         (datasources, models[DTOs], mappers, repositories impl)
├── domain/       (entities, repositories[interfaces], usecases)
└── presentation/ (cubit, screens, widgets, models[UI models])
```

## 5) Error Handling Contract
- Data layer: catch exceptions and convert them into a classified `AppFailure` (`sealed class AppFailure`).
- Domain/Repositories/Use cases: return **`Result<T, AppFailure>`** — never throw Exceptions upward.
- Presentation: convert the Failure into an appropriate Arabic message and UI state. Never rely on the English error text coming from the server.

## 6) Dependency Injection
- **`get_it`** as the service locator. Registration lives in `app/dependency_injection/` (modules).
- Cubits/UseCases/Repositories are resolved via `get_it`, never manually.

## 7) Privacy & Security (hard rules)
- **المسار الوحيد للورقة:** الصورة نفسها فقط (بدون Thumbnail/EXIF/GPS) تُرسَل لـ`explain-document`، وهو بيبعتها لخدمة القراءة، وبعدها النص بس لخدمة الشرح. إحنا مابنخزّنش الصورة ولا النص على أي سيرفر عندنا.
- `ocr-document` و`analyze-document` شغّالين لنسخ 1.0.x المنشورة بس. **متتلمسش ومتتغيّرش عقودها** من غير قرار من المالك.
- أي نص يظهر للمستخدم (شاشات الخصوصية، رسائل الخطأ...) متسميش مزوّد خدمة (Azure/Google/Gemini/Mistral/Groq/Cloudflare) ومتدّعيش إن الصورة "متطلعش من الموبايل خالص".
- **لا الصورة ولا النص فيهم «محدش بيشوفه/بيشوفها» (F18-T02 للنص، F20-T24 للصورة):** الصورة بتروح لـGemini free tier، وشروطه بتسمح بالاحتفاظ بالمحتوى ومراجعته بشريًا ([Gemini API terms](https://ai.google.dev/gemini-api/terms) — Unpaid Services)؛ والنص بيروح لـGemini وGroq وCloudflare على free tier (F48)، وشروط Gemini المجانية بتسمح بمراجعة النص كمان، فمانقدرش نضمن إن محدش بيشوفه. فممنوع أي نص للمستخدم يدّعي إن الصورة أو النص محدش بيشوفهم، أو إن الصورة "مش بتتحفظ" من غير ما يحدّد إن ده عندنا/على الموبايل. اختبار `app_strings_test` بيفرض ده على كل نصوص `AppStrings`.
  - الصياغة المعتمدة جوه التطبيق (نقطتين بس): «علشان نشرح ورقتك، بنبعت صورتها ونصها لخدمات خارجية. إحنا مابنحفظهمش عندنا، بس الخدمات دي ممكن تحتفظ بيهم فترة ويراجعهم موظفين عندها.» و«الشرح والصورة بيتحفظوا على موبايلك، وتقدر تمسحهم في أي وقت.»
  - سياسة الخصوصية (`legal/privacy.html`) قصيرة عن قصد: على قد اللي Google Play بيطلبه، من غير زيادة (قرار المالك، F44).
  - اللي إحنا فعلًا بنضمنه: مانحفظش الصورة ولا النص على سيرفراتنا، ومانسجّلهمش في أي Log، وبنبعتهم مشفّرين، والصورة على الموبايل مشفّرة. مش «محدش بيشوفهم».
  - لو التطبيق اتحوّل لـpaid tier عند كل المزوّدين (مثلًا Gemini Tier 1 بيلغي حق الاستخدام والمراجعة البشرية) يجوز ساعتها بس مراجعة الصياغة — والقرار للمالك.
- لا Secrets داخل Flutter/Git (كل الـAPI keys داخل Supabase Secrets فقط؛ الـPublishable key فقط هو المسموح في التطبيق).
- لا تُسجِّل OCR text أو Prompt أو AI response أو أرقام/مبالغ/أسماء في الـLogs.
- الصور المحفوظة محليًا (مع كل ورقة، تلقائيًا) مشفّرة؛ تُحذف النسخة غير المشفّرة والملفات المؤقتة بعد الانتهاء.
- لا تعرض تاريخًا/مبلغًا/رقمًا غير مؤكد كأنه حقيقة: السيرفر بيشيل من الشرح اللي ما لقاهوش على الورقة، والتطبيق بيقول للمستخدم بصوته يراجع الورقة.
- **مفيش إعداد موافقة على التحليل، واتشال عن قصد.** كان فيه «السماح بإرسال النص للتحليل» (F11-T02)، وF35 حذفه بالكامل: الصف في الإعدادات، الـstore، الـuse cases، وصفحة «الشرح الذكي مقفول» ونصوصها. النص دلوقتي بيتبعت من غير بوابة إعداد من المستخدم. **متضفهاش تاني من غير قرار من المالك** — لو لقيت كلام عنها في F11 أو F23، ده تاريخ مش وصف للكود الحالي. البوابة الوحيدة الباقية هي فلاج `explain_enabled` في runtime config (F36)، وده مفتاح تشغيل من السيرفر مش اختيار للمستخدم.

## 8) Build Method Discipline
- Prefer `const`. Don't create `TextEditingController`/`AnimationController`/`FocusNode` inside `build()`; dispose of them in `dispose()`.
- Keep heavy operations (image processing / OCR / encryption / large JSON parsing) off the UI thread as much as possible.
- `BlocBuilder`/`BlocSelector` on the smallest Widget that needs the state, not higher up the tree.

## 9) OCR & Analysis boundaries
- There is no on-device OCR (removed in F39-T45). Reading and explaining flow exclusively through the `explain-document` Edge Function; cubits reach it through `PaperExplainRunner` / the `ExplainAndSavePaper` use case.
- Contract before Integration, Mock before the real service: the result screen is built against a Mock analyze-document before wiring up any real AI provider.
- The app never knows or calls an AI provider directly, and never learns which provider (Gemini, Groq or Cloudflare) served it.
- The voice is on-device (F42): `speech-tokens` turns the cards' text into model input on our own server, and the ONNX model inside the app speaks it behind `SpeechSynthesizer`; the device's TTS is the fallback. The GPL-3.0 espeak code stays on the server and never ships in the app.

## 10) Testing & Quality Gate (before any task is "done")
```
dart format .
flutter analyze
flutter test
```
- Tests for domain/data (extractors, mappers, validators, cubits). Every bug fix must include a test that reproduces it.
- RTL and Large Text support for any new screen. Explicit Loading/Empty/Error/Partial states.

## 11) Comments — none (YOU MUST FOLLOW)
- **Write no comments in code.** No `//` comments, no `///` doc comments, no file headers, no section banners, no `TODO`/`FIXME` notes. This applies to Dart, Kotlin, TypeScript (Edge Functions), SQL migrations and tests alike.
- The code explains itself through **names**: descriptive class, method, variable and test names, and small functions. If a block needs explaining, rename or split it — don't annotate it.
- Reasoning, trade-offs, decisions, traps and privacy rules belong in the **feature task file** under `docs/features/` and in `docs/API_CONTRACT.md`, not in the source.
- Do not add comments back while editing a file. Existing comments in untouched code are left alone — don't go on a cleanup pass unless asked.
