<div align="center">

<img src="assets/banner.png" alt="فنی‌یار" width="100%">

# فنی‌یار | Fanni Yar

**اپلیکیشن برنامه‌ریزی درسی، آزمون و دستیار مطالعه‌ی دانش‌آموزان هنرستانی**

![Platform](https://img.shields.io/badge/platform-Android-3DDC84?logo=android&logoColor=white)
![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?logo=dart&logoColor=white)
![Version](https://img.shields.io/badge/version-2.0.0-2563EB)
![Offline First](https://img.shields.io/badge/offline-first-059669)
![Backend](https://img.shields.io/badge/backend-Cloudflare%20Workers-F38020?logo=cloudflare&logoColor=white)

[دانلود از مایکت](https://myket.ir/app/ir.fanniyar.app) · [کانال تلگرام](https://t.me/FanniyarApp)

</div>

<div dir="rtl" align="right">

## 📖 فهرست

- [معرفی](#-معرفی)
- [اسکرین‌شات‌ها](#-اسکرینشاتها)
- [قابلیت‌ها](#-قابلیتها)
- [تکنولوژی‌ها](#-تکنولوژیها)
- [معماری](#-معماری)
- [بیلد و انتشار](#-بیلد-و-انتشار)
- [ساخته‌شده با هوش مصنوعی](#-ساختهشده-با-هوش-مصنوعی)
- [سازنده](#-سازنده)
- [License](#-license)
- [English Summary](#-english-summary)

---

## 🎯 معرفی

**فنی‌یار** یک اپلیکیشن اندروید برای دانش‌آموزان شاخه‌ی فنی و حرفه‌ای (هنرستان) است. تمرکز اولیه‌ی اپ روی رشته‌های **شبکه و نرم‌افزار** و **حسابداری** بوده و همه‌چیز را که یک دانش‌آموز برای آماده شدن به کنکور فنی لازم دارد، در یک جا جمع می‌کند:

- 🗓️ **برنامه‌ی درسی اختصاصی** بر اساس هدف، ساعت مطالعه و نقاط قوت و ضعف
- 📝 **بانک بیش از ۱۱,۰۰۰ سوال** با آزمون‌بندی، کارنامه و تحلیل پاسخ‌ها
- ⏱️ **ثبت مطالعه** و آمار هفتگی
- 🎒 **کوله‌پشتی ابزارها** (پومودورو، فلش‌کارت، دفترچه یادداشت و…)
- 🤖 **دستیار هوشمند AI**
- ☁️ **بک‌آپ خودکار** حساب کاربری

اپ به‌صورت **آفلاین‌محور (Offline-First)** ساخته شده؛ یعنی سوالات و برنامه‌ی درسی روی خود گوشی ذخیره‌اند و برای بخش‌هایی مثل ثبت‌نام و بک‌آپ، از یک بک‌اند Serverless استفاده می‌شود. رابط کاربری کاملاً فارسی و **راست‌چین (RTL)** است و از **حالت روشن و حالت شب (Dark Mode)** پشتیبانی می‌کند.

| | |
|---|---|
| **نام پکیج** | `ir.fanniyar.app` |
| **نسخه‌ی فعلی** | 2.0.0 (کد نسخه: 2) |
| **پلتفرم** | اندروید (نسخه‌ی وب در حال توسعه) |
| **انتشار** | [مایکت](https://myket.ir/app/ir.fanniyar.app) |
| **مخاطب** | دانش‌آموزان هنرستان (پایه‌های دهم تا دوازدهم) |

---

## 📱 اسکرین‌شات‌ها

</div>

<table>
  <tr>
    <td align="center"><img src="assets/screenshots/01-home.jpg" width="200"><br><sub><b>صفحه‌ی اصلی</b><br>شمارش معکوس کنکور و آمار هفته</sub></td>
    <td align="center"><img src="assets/screenshots/02-plan.jpg" width="200"><br><sub><b>برنامه‌ی درسی</b><br>جلسه‌های هر روز و هفته‌های بعد</sub></td>
    <td align="center"><img src="assets/screenshots/03-quiz.jpg" width="200"><br><sub><b>بخش تست</b><br>آزمون سریع و آزمون درسی</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="assets/screenshots/04-history.jpg" width="200"><br><sub><b>تاریخچه‌ی آزمون‌ها</b><br>نمودار روند پیشرفت</sub></td>
    <td align="center"><img src="assets/screenshots/05-question-bank.jpg" width="200"><br><sub><b>بانک سوال</b><br>پودمان‌به‌پودمان</sub></td>
    <td align="center"><img src="assets/screenshots/06-settings.jpg" width="200"><br><sub><b>تنظیمات</b><br>حالت شب و یادآوری‌ها</sub></td>
  </tr>
</table>

<div dir="rtl" align="right">

---

## ✨ قابلیت‌ها

### 🏠 صفحه‌ی اصلی
- شمارش معکوس تا کنکور فنی با نوار پیشرفت زمانی
- دسترسی سریع به **دستیار AI**، **راهنمای کنکور** و **کوله‌پشتی**
- آمار این هفته: ساعت کل مطالعه، میانگین ساعت، روزهای پیوسته
- پیشرفت کل بر اساس جلسه‌های برنامه‌ی درسی

### 🗓️ برنامه‌ریزی درسی (Scheduler)
- **الگوریتم‌های جداگانه** برای کنکور ۱۴۰۶ و ۱۴۰۷
- **شخصی‌سازی کامل** بر اساس هدف، ساعت مطالعه، روزهای هفته و نقاط قوت/ضعف
- **انتخاب دروس تکی:** کاربر در پرسشنامه مشخص می‌کند دقیقاً کدام کتاب‌ها و پودمان‌ها را می‌خواهد
- **سیستم جبران (Catch-up):** اگر کاربر یک روز عقب بیفتد، جلسات عقب‌افتاده به‌صورت هوشمند در روزهای آینده جبران می‌شوند
- نمای هفتگی، درصد انجام هر روز، هفته‌های بعدی (قفل تا رسیدن زمانشان) و جلسات ردشده
- برنامه‌ریزی دوساله برای دانش‌آموزان پایه‌ی یازدهم

### 📝 بخش تست و آزمون (Quiz)
- **بیش از ۱۱,۰۰۰ سوال** در چهار دسته: تخصصی، پایه، عمومی و غیرفنی
- **آزمون سریع:** ۱۰ سوال تصادفی از همه‌ی درس‌ها
- **آزمون درسی:** انتخاب درس یا کتاب دلخواه
- **آزمون‌بندی هوشمند:** تقسیم سوالات هر پودمان به آزمون‌های ۵۰ تایی، با **ذخیره‌ی خودکار وسط آزمون**
- **کارنامه‌ی حرفه‌ای:** محاسبه‌ی درصد با **نمره‌ی منفی کنکور**، دقت (Accuracy)، نمودار و افکت Confetti برای نمرات بالای ۸۵٪
- **مرور و تحلیل پاسخ‌ها**
- **تاریخچه‌ی آزمون‌ها:** فیلتر دسته‌بندی، جستجو در درس یا پودمان، نمودار روند پیشرفت (میانگین، بهترین، ضعیف‌ترین) و حذف با Swipe
- **رندر دقیق فرمول‌ها (LaTeX):** پردازشگر ۶ لایه‌ای که فرمول‌های ریاضی را بدون خطای نمایشی رندر می‌کند
- **تشخیص و نمایش تمیز کد:** موتور اختصاصی برای C#، PHP، SQL و JS

### ⏱️ مطالعه
- تایمر و ثبت ساعت مطالعه
- آمار هفتگی و روزهای پیوسته

### 🎒 کوله‌پشتی (Toolbox)
| ابزار | توضیح |
|---|---|
| ⏲️ **تایمر پومودورو** | تایمر تمرکز ۲۵ دقیقه‌ای با اعلان‌های زمان‌بندی‌شده |
| 🃏 **فلش‌کارت** | مرور سریع مفاهیم با فیلتر سوالات (مسلط / نمی‌دانم / مرورشده) |
| 📕 **دفترچه‌ی غلط‌ها** | ذخیره‌ی خودکار سوالاتی که اشتباه زده‌ای |
| 📓 **دفترچه‌ی یادداشت** | یادداشت‌برداری با ایموجی، رنگ، Pin و جستجو |
| 🧮 **محاسبه‌گر درصد** | محاسبه‌ی تراز و درصد کنکور |
| 🧠 **تکنیک‌های مطالعه** | آموزش ۹ تکنیک علمی مطالعه |

### 📖 راهنمای کنکور
فهرست کامل دروس، ضرایب هر رشته، اطلاعات دانشگاه‌ها و شرایط و زمان‌بندی آزمون.

### 🤖 دستیار هوشمند (AI)
میانبر «بپرس!» در صفحه‌ی اصلی و یک تب اختصاصی برای پرسیدن سوال‌های درسی.

### ⚙️ حساب کاربری و تنظیمات
- ثبت‌نام و ورود، **بک‌آپ و بازیابی خودکار** پیشرفت و برنامه (با هر گوشی جدید فقط لاگین کن)
- **حالت شب (Dark Mode)** برای چشم راحت‌تر
- یادآوری مطالعه، یادآوری در زمان دلخواه و **یادآوری شبانه** (اگر تا ساعت ۱۰ شب تیک نزده باشی)

---

## 🧰 تکنولوژی‌ها

| بخش | تکنولوژی |
|---|---|
| فریم‌ورک | **Flutter** 3.47.3 (Stable) |
| زبان | **Dart** 3.13.3 |
| مدیریت وضعیت | `ValueNotifier` + `ValueListenableBuilder` (بدون پکیج‌های سنگین مثل Provider یا Riverpod) |
| دیتابیس محلی | **SQLite** (`sqflite`) + `SharedPreferences` |
| شبکه | `http` |
| نمودار | `fl_chart` |
| فرمول‌های ریاضی | `flutter_math_fork` + KaTeX (در WebView) |
| فونت | **Vazirmatn** (فارسی) + **Roboto** (اعداد و کد) با `tabularFigures` برای تراز اعداد |
| بک‌اند | **Cloudflare Workers** + **KV** |
| آنالیتیکس | Firebase Analytics |
| گزارش خطای سوالات | Fikaro |

---

## 🏗️ معماری

برنامه **آفلاین‌محور** است: محتوای اصلی (سوالات و برنامه) روی دستگاه است و بک‌اند فقط برای حساب کاربری، بک‌آپ و اعلان‌ها استفاده می‌شود.

```mermaid
flowchart LR
    subgraph Device["📱 گوشی (Flutter App)"]
        UI["UI<br/>ValueNotifier"]
        SP["SharedPreferences<br/>تنظیمات، برنامه، تیک‌ها"]
        C["content.db<br/>۱۱,۰۰۰+ سوال"]
        Q["quiz_exam.db<br/>آزمون‌ها"]
        N["notebook.db<br/>یادداشت‌ها"]
        F["flashcards_progress.db<br/>فلش‌کارت"]
        UI --- SP & C & Q & N & F
    end

    subgraph Cloud["☁️ Serverless"]
        W["Cloudflare Worker"]
        KV[("Cloudflare KV")]
        W --- KV
    end

    UI -- "register / login<br/>backup / restore" --> W
    W -. "proxy" .-> TG["Telegram Bot"]
    UI -. "گزارش خطا" .-> FK["Fikaro"]
    UI -. "آمار" .-> FB["Firebase Analytics"]
```

---

## 📦 بیلد و انتشار

برای کاهش حجم دانلود و جلوگیری از خطای ناسازگاری روی گوشی‌های ۳۲ بیتی (مثل برخی سامسونگ‌ها)، خروجی به‌صورت **سه APK جداگانه** ساخته می‌شود:

```bash
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols
```

| خروجی | معماری |
|---|---|
| `app-arm64-v8a-release.apk` | گوشی‌های ۶۴ بیتی (اکثر گوشی‌های امروزی) |
| `app-armeabi-v7a-release.apk` | گوشی‌های ۳۲ بیتی |
| `app-x86_64-release.apk` | شبیه‌سازها و دستگاه‌های x86 |

نسخه‌گذاری از **Semantic Versioning** پیروی می‌کند (نسخه‌ی فعلی: `2.0.0+2`).

---

## 🤖 ساخته‌شده با هوش مصنوعی

این پروژه به‌صورت **وایب کدینگ (Vibe Coding)** ساخته شده و حاصل همکاری من با هوش مصنوعی **DeepSeek** است. هوش مصنوعی در نوشتن کدهای پیچیده‌ی Flutter، طراحی معماری بک‌اند (Cloudflare) و رفع باگ‌ها نقش همکار فنی را داشته است.

---

## 👨‍💻 سازنده

**رضا رمضان‌نژاد**

📢 کانال تلگرام برنامه: [@FanniyarApp](https://t.me/FanniyarApp)

---

## 📄 License

</div>

<div dir="ltr" align="left">

**Copyright (c) 2026 Reza Ramezannezhad. All Rights Reserved.**

This project and its source code are proprietary. You are welcome to view and learn from the code, but you may not copy, modify, distribute, or use it for commercial purposes without explicit written permission from the author. The application, database, and all related assets are the exclusive property of the developer.

</div>

<div dir="rtl" align="right">

---

## 🌍 English Summary

**Fanni Yar** is a Persian (RTL) Android study companion for Iranian vocational high-school students preparing for the technical Konkur exam. Built with **Flutter/Dart** in an **offline-first** architecture, it ships a personalised study scheduler with catch-up logic, a bank of **11,000+ questions** with exams, scorecards (negative marking) and progress charts, a study toolbox (Pomodoro, flashcards, mistake notebook, notes, percentage calculator), an AI assistant, and automatic cloud backup powered by a **serverless Cloudflare Workers + KV** backend. It supports light and dark mode and is available on [Myket](https://myket.ir/app/ir.fanniyar.app). The project was built through vibe coding in collaboration with the AI assistant DeepSeek.

</div>
