<p align="center">
  <img src="assets/aysa_logo_256.png" alt="Aysa Trade" width="128">
</p>

<h1 align="center">Aysa Trade (آیسا ترید)</h1>

<p align="center">
  <b>A free, open-source trade-management panel for MetaTrader 5</b><br>
  <a href="https://aysatrade.ir">aysatrade.ir</a> · <a href="../../releases/latest">Download</a> · <a href="docs/AysaTrade-Guide-EN.pdf">Guide (EN)</a> · <a href="docs/AysaTrade-Guide-FA.pdf">راهنما (FA)</a>
</p>

---

Aysa Trade is an Expert Advisor that puts a graphical trade panel on your MT5 chart. It calculates the lot size from your risk, lets you place and manage trades by dragging lines, and takes care of trailing, breakeven, partial closes and prop-firm limits for you. It works on any symbol.

**Free forever, no time limit, no paid version.** It is published under the GPL-3.0 licence so that it stays free for everyone who needs it.

## Features

- **Risk-based lot size** – fixed money, or % of balance, equity, free margin, a custom base, or the balance at the start of the day / week / month
- **Drag-and-drop lines** – Entry, SL and TP on the chart, each with its own lock; Market, Stop and Limit orders chosen automatically from where you drop the entry
- **Virtual orders** – virtual pending orders and virtual SL / TP, hidden from the broker
- **OCO** orders and order expiration
- **7 trailing types** (pips, fractal, MA, SAR, ATR, partial, high/low), **breakeven** and trailing limit
- **Partial close plans** – TP1–TP5 and SL1–SL5 levels, draggable on the chart
- **Trade Time Manager** – scheduled actions per symbol
- **Prop-firm guard** – daily and total loss limits, max spread, max lot, max trades per day, kept separately for each account
- **Stats page** – trades, win rate, net profit and profit factor for today / week / month / 12 months
- **Compact dashboard** – a slim horizontal bar when you want more chart
- **Telegram alerts** (optional) – order opened, SL / TP hit, prop and alert messages
- Hotkeys, S/R break alerts, screenshots, Dark / Light / Color / Custom themes
- **Bilingual** – every text, tooltip and message in English and Persian
- Runs on several charts of the same account at once, and under Wine on macOS

## Safety and privacy

You can check all of this in the source:

- The **only** network connection the EA makes is the optional Telegram alert, sent to *your own* bot (`WebRequest` to `api.telegram.org`). It is off until you enter your bot token and chat id.
- No data is sent to the author or anyone else. No DLLs are used.
- Files are written only inside MT5's own `MQL5\Files` folder (settings, virtual orders, stats).

## Installation

**Ready-made file (easiest)**
1. Download `AysaTrade.ex5` from the [latest release](../../releases/latest) or from [aysatrade.ir](https://aysatrade.ir).
2. In MT5: *File › Open Data Folder*, then copy the file to `MQL5\Experts`.
3. Restart MT5 (or refresh the Navigator) and drag **AysaTrade** onto a chart. Turn on *Algo Trading*.

**From source**
1. Copy `src/AysaTrade.mq5` to `MQL5\Experts`.
2. Open it in MetaEditor and compile (F7). The file is UTF-8 with BOM; keep that encoding if you edit it.

For Telegram alerts, add `https://api.telegram.org` under *Tools › Options › Expert Advisors › Allow WebRequest*.

The full guide with screenshots is in [`docs/`](docs) and on the website.

## Official sources

The **only** official sources of Aysa Trade are **[aysatrade.ir](https://aysatrade.ir)** and **this repository**. Aysa Trade is always free: if someone sells it to you, or a copy of it under another name, it is not an official version.

## Bug reports and ideas

Please open an [issue](../../issues). You can also write to **info@aysatrade.ir** or find us on Instagram: **[@aysa_expert](https://instagram.com/aysa_expert)**.

## Licence

Copyright (C) 2026 Kourosh Kamali. Released under the [GNU General Public License v3.0](LICENSE). You may use, study, share and change it; if you distribute a changed version, it must also be free software under the GPL-3.0 with its source code available.

## Risk warning

Trading carries a high risk of loss. Aysa Trade is a tool that helps you manage your own trades; it is not a trading strategy and does not give trade signals. Test it on a demo account first. It is provided without any warranty (see the licence).

---

<div dir="rtl">

## فارسی

**آیسا ترید** یک اکسپرت رایگان و متن‌باز برای متاتریدر ۵ است که یک پنل گرافیکی مدیریت معاملات روی نمودار قرار می‌دهد: محاسبه حجم از روی ریسک، خطوط ورود / حد ضرر / حد سود قابل درگ، سفارش‌های مجازی، OCO، هفت نوع تریلینگ، سربه‌سر، بستن جزئی، مدیریت زمان، محافظ قوانین پراپ فرم و هشدار تلگرام. روی هر نمادی کار می‌کند.

- **همیشه رایگان**، بدون محدودیت زمانی و بدون نسخه پولی. با مجوز GPL-3.0 منتشر شده تا برای همه رایگان بماند.
- **امنیت:** تنها ارتباط اینترنتی اکسپرت، هشدار اختیاری تلگرام به ربات خود شماست. هیچ اطلاعاتی برای سازنده یا شخص دیگری فرستاده نمی‌شود. کد کامل در همین مخزن قابل بررسی است.
- **دانلود:** فایل `AysaTrade.ex5` را از بخش [Releases](../../releases/latest) یا سایت [aysatrade.ir](https://aysatrade.ir) بگیرید و در پوشه `MQL5\Experts` کپی کنید. [راهنمای فارسی](docs/AysaTrade-Guide-FA.pdf)
- **منبع رسمی** فقط سایت aysatrade.ir و همین مخزن است. اگر کسی آیسا ترید یا نسخه‌ای از آن را با نام دیگر به شما فروخت، نسخه رسمی نیست.
- گزارش ایراد و پیشنهاد: بخش [Issues](../../issues) یا ایمیل info@aysatrade.ir

**هشدار ریسک:** معامله در بازارهای مالی ریسک بالای زیان دارد. آیسا ترید ابزار مدیریت معامله است، نه استراتژی یا سیگنال. ابتدا روی حساب دمو امتحان کنید.

</div>
