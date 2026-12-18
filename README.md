# مذاكرة — Mudakara · Spaced-Repetition Flashcards

> **▶️ جرّب التطبيق مباشرة في المتصفح:** https://jasser7.github.io/mudakara/

تطبيق Flutter عربي (RTL) للمذاكرة بالتكرار المتباعد (spaced repetition)،
مع ديكين جاهزين لأسئلة مقابلات Flutter وDart. التطبيق بيحدد لك إيه اللي
تراجعه النهارده، وبيتابع انت فاكر قد إيه فعلًا — وكل بياناتك على جهازك،
من غير حساب ومن غير شبكة.

An Arabic, right-to-left Flutter app for studying with spaced repetition. It ships
with two ready-made decks of Flutter and Dart interview questions, decides what you
should review today, and keeps score of how much you actually remember.
Everything lives on the device. No account, no backend, no network calls.

## ✨ المميزات

- **مراجعة النهارده** — الشاشة الرئيسية بتعد الكروت المستحقة والجديدة وبتبدأ
  الجلسة بزرار واحد. المستحق الأول (الأقدم الأول)، وبعده الجديد لحد حد يومي
  تقدر تغيّره (الافتراضي 15).
- **ديكين جاهزين** — 24 سؤال مقابلة Flutter و10 أسئلة Dart، مكتوبين بالعربي
  المصري والمصطلحات التقنية بالإنجليزي.
- **جلسة المراجعة** — السؤال الأول، «اعرض الإجابة» عشان تشوف الحل، وبعدها
  أربع درجات تقييم كل واحدة مكتوب عليها الكارت هيرجع إمتى («بكرة»،
  «بعد 6 أيام»). وملخص الجلسة بيوريك راجعت كام كارت ونسبة تذكّرك.
- **ديكاتك وكروتك** — ضيف ديك، وضيف أو عدّل كروت، واحذف أي حاجة. كل كارت
  ليه جدول مراجعته الخاص.
- **إحصائيات** — سلسلة أيام متتالية (streak)، مراجعات النهارده، نسبة
  التذكّر، إجمالي المراجعات، رسم لآخر سبعة أيام، وتقدّم كل ديك.
- **وضع ليلي ونهاري**، واجهة عربية بخط IBM Plex Sans Arabic مضمّن في التطبيق.
- **تخزين محلي** — الديكات والكروت وسجل المراجعة ملف JSON واحد في
  `shared_preferences`؛ أول تشغيل بيجهّز الديكين الجاهزين.

## How the scheduler works

Each card carries its own scheduling state: an ease factor, the last interval and the
day it is due. Grading a card moves all three (SM-2 style):

| Grade | Effect on the interval | Effect on ease |
| --- | --- | --- |
| مش فاكر | back today (relearn), counts as a lapse | −0.20 |
| صعب | ×1.2, at least one day | −0.15 |
| تمام | first day, then 3 days, then ×ease | unchanged |
| سهل | first 3 days, then ×ease×1.3 | +0.15 |

Ease is clamped to 1.3 – 3.0, so a card you keep forgetting gets shown more often but
never collapses to a zero-length interval.

## 📱 Screens

| Today | Decks and cards | Statistics |
| --- | --- | --- |
| ![today](source/screenshots/home.png) | ![deck](source/screenshots/deck.png) | ![statistics](source/screenshots/stats.png) |

| Review | Answer revealed |
| --- | --- |
| ![question](source/screenshots/question.png) | ![answer](source/screenshots/answer.png) |

Screenshots come from the compiled web build, driven in a headless browser.

## 🛠️ التشغيل · Running it

الكود في مجلد `source/`، وجذر الريبو هو بيلد الويب الجاهز اللي GitHub Pages
بيقدّمه على رابط التجربة اللي فوق.

```bash
cd source
flutter pub get
flutter run              # phone or emulator
flutter run -d chrome    # web
flutter test             # unit and widget tests
flutter analyze
```

## Tech stack

`Flutter` · `Dart` · `shared_preferences` (local persistence) · Arabic RTL ·
light/dark themes · GitHub Pages live demo

## Licence

MIT © Jasser Ramadan
