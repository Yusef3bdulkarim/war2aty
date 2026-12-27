# F47 · The voice says what each card is

- **Status:** done. The PR is open; the owner merges it.
- **Branch:** `feature/spoken-card-intros`, cut from `feature/share-from-whatsapp` (F45), and merged after it.
- **Depends on:** F42 (the on-device voice), F45.

## Why

The owner's words (2026-12-27): someone who cannot read hears the text of a card without knowing which card it is. The title is only written on the screen. So the voice speaks to the listener and says what is coming.

## What the voice says

| Card | Said before | Said now |
|---|---|---|
| شرح الورقة | the title, then the explanation | «هشرحلك الورقة.» then the same |
| أعمل إيه؟ | the text | «المفروض تعمل إيه؟» then the text |
| ميعاد | the text | «عندك ميعاد.» then the text |
| خلي بالك | the text | «خلي بالك.» then the text, unless the text already starts with it |
| تكلم مين | the name | «لو عايز تستفسر، كلّم» then the name, «على رقم» and the number. When the paper gives a purpose and no name («للاستفسار»): «للاستفسار، اتصل على رقم» and the number. Both end with «وعندك زرار تتصل بيه على طول.» |
| تروح فين | the address | «هتروح فين؟ العنوان:» then the address, then «وعندك زرار يكبّر العنوان للسواق.» |

## Notes

- One file changes: `lib/core/papers/build_paper_voice_segments.dart`. The titles on the screen, the server and the highlighted card stay as they are.
- **Papers already saved keep their old voice,** because their script was saved with them.
- The six lines add about 200 characters. The server keeps a page under 850, and `speech-tokens` accepts 2000.
- **The phone number is spoken** (the owner, 2026-12-27; before, the voice said the name only). It is sent as single digits, in the groups shown on the screen, so every digit is said and there is a short stop after each group. A short number such as 121 needs this: sent whole, the server says «مية واحد وعشرين».
