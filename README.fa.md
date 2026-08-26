<div align="center">

# عیب‌یابی PPPoE و VLAN و GPON — رفع خطای 651 روی فیبر نوری

### رفع خطای ۶۵۱ در PPPoE · عیب‌یابی «نبود PADO» · جاروب VLAN از ۱ تا ۴۰۹۴ · تحلیل GPON / ONU / OLT

**یک جعبه‌ابزار PowerShell در سطح پکت و از پایین‌به‌بالا، همراه با یک مطالعهٔ موردی کاملاً
مستند از یک خط فیبر که هرگز احراز هویت نشد — و علت ریشه‌ای آن در OLT اپراتور اثبات شد.**

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%20%7C%207%2B-5391FE?logo=powershell&logoColor=white)](#۹--مرجع-کامل-ابزارها)
[![Tools](https://img.shields.io/badge/diagnostic%20tools-116-blue)](#۹--مرجع-کامل-ابزارها)
[![Self-test](https://img.shields.io/badge/self--test-22%2F22%20passing-brightgreen)](#۳--روش‌شناسی--به-هیچ-چیز-اعتماد-نکن-همه-چیز-را-راستی‌آزمایی-کن)
[![Approach](https://img.shields.io/badge/approach-bottom--up%20L1→L7-blue)](#۳--روش‌شناسی--به-هیچ-چیز-اعتماد-نکن-همه-چیز-را-راستی‌آزمایی-کن)
[![Evidence](https://img.shields.io/badge/evidence-packet%20%2B%20device%20CLI-success)](#۵--یافته‌های-کلیدی)
[![Root Cause](https://img.shields.io/badge/root%20cause-OLT%20provisioning%20gap-critical)](#۶--علت-ریشه‌ای-راستی‌آزمایی‌شده-نه-حدسی)
[![Secrets](https://img.shields.io/badge/secrets-masked-informational)](#۱۱--امنیت-و-حریم-خصوصی)
[![PRs welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)](CONTRIBUTING.md)

🌐 **زبان / Language:** [**English**](README.md) · **فارسی (این سند)**

</div>

---

**PPPoE VLAN GPON Diagnostics** یک **جعبه‌ابزار متن‌باز برای عیب‌یابی PPPoE و فیبر نوری GPON** روی ویندوز است
که با **PowerShell** نوشته شده. با آن می‌فهمید *چرا* یک خط فیبر وصل نمی‌شود — وقتی مودم
نوری لینک سالم نشان می‌دهد اما **اتصال PPPoE با خطای ۶۵۱ ویندوز شکست می‌خورد** و
**هیچ بستهٔ `PADO`ای برنمی‌گردد**.

این مخزن **۱۱۶ ابزار عیب‌یابی** دارد که:

- **همهٔ شناسه‌های VLAN استاندارد 802.1Q را از ۱ تا ۴۰۹۴ جاروب می‌کنند** تا یک Access Concentrator پیدا کنند،
- **فریم‌های خام PPPoE Discovery را می‌سازند و رمزگشایی می‌کنند** (`PADI` / `PADO` / `PADR` / `PADS` / `PADT`)،
- **توان نوری، وضعیت PON/PLOAM، پورت‌های GEM و T-CONT مودم Huawei را** از طریق HTTP و کنسول مهندسی تلنت می‌خوانند،
- و **پیش از آنکه به یک نتیجهٔ خالی اعتماد کنید، اثبات می‌کنند که خودِ مسیر ضبط پکت کور نیست**.

این مخزن همچنین شامل **بررسی کامل و بازتولیدپذیری** است که با همین ابزارها یک قطعی
۸ ماهه را به **کاستی در تخصیص سرویس سمت OLT اپراتور** محدود کرد — به‌همراه یک
**نامهٔ آمادهٔ ارسال** برای تحویل به اپراتور.

> 🔎 **دنبال یکی از این‌ها هستید؟** &nbsp;
> `خطای ۶۵۱ فیبر` · `PADO نمی‌آید` · `مودم GPON ثبت شده ولی اینترنت ندارد` ·
> `ISP من از چه VLAN استفاده می‌کند` · `اسکنر VLAN برای ویندوز` ·
> `فرمان‌های تلنت Huawei HG8310M` · `وضعیت O5 اما PPPoE کار نمی‌کند` ·
> `GEM port تخصیص نیافته` — **بخش [پرسش‌های متداول](#۱۳--پرسش‌های-متداول-pppoe--gpon) را ببینید.**

---

> **خلاصهٔ فوری (TL;DR)** — پس از یک بررسی کامل **از پایین‌به‌بالا و در سطح پکت**
> (جاروب VLAN از ۱ تا ۴۰۹۴، یک آنالایزرِ اصلاح‌ و اثبات‌شده، و تشخیص از راه کنسول
> مهندسی تلنت)، علت ریشه‌ایِ راستی‌آزمایی‌شده این است که **OLT مودم را ثبت کرده
> (وضعیت `O5`، شناسهٔ `ONU-ID 43`) اما هرگز یک سرویس داده — یعنی GEM port / T-CONT /
> VLAN سرویس / bridge — را از طریق OMCI تخصیص نداده است**. در نتیجه بستهٔ `PADI`
> در سمت بالا **در لایهٔ PON دور ریخته می‌شود** و **هیچ `PADO`ای روی هیچ VLANای
> برنمی‌گردد**. این یک **کاستی در پیکربندی سمت ISP / OLT** است — *نه* ایراد مودم،
> VLAN، فریم‌ور یا نوری، و **هیچ ارتقای فریم‌ور مودمی آن را حل نمی‌کند**.

> ⚠️ **حریم خصوصی:** هر گواهی، سریال، آدرس MAC، آی‌پی عمومی و نام میزبان در این مخزن
> **پوشانده (masked)** شده است (`<REDACTED_*>`). بخش [§۱۱](#۱۱--امنیت-و-حریم-خصوصی) را ببینید.

> 📄 **سند تحویل به اپراتور:** برای ارائهٔ مستقیم به ISP، سند دوزبانهٔ
> [`docs/ISP_HANDOFF.md`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/docs/ISP_HANDOFF.md)
> را ببینید.

---

## ⚡ شروع سریع

> **پیش‌نیازها:** ویندوز با **PowerShell 5.1+** (یا `pwsh` نسخهٔ ۷ به بالا)،
> نصب [**Npcap**](https://npcap.com/) در حالت سازگار با WinPcap، و
> [**Wireshark**](https://www.wireshark.org/) (برای `tshark` / `dumpcap`).

```powershell
# ۰. کلون کنید و نگهبان جلوگیری از لو رفتن مقادیر واقعی را فعال کنید (توصیه‌شده)
git clone https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics.git
cd pppoe-vlan-gpon-diagnostics
git config core.hooksPath .githooks

# ۱. نخست: اثبات کنید مجموعه‌ابزار واقعاً می‌تواند یک پاسخ را تشخیص دهد.
#    یک جاروب VLAN خالی وقتی آنالایزر کور باشد، هیچ معنایی ندارد.
pwsh -File tools/fvselftest.ps1        # انتظار: 22 passed, 0 failed

# ۲. ابزارها را به ماشین خودتان معرفی کنید (هیچ مقداری hard-code نشده است)
$env:FV_MODEM_IP = '192.168.100.1'     # آی‌پی مدیریتی مودم نوری شما
$env:FV_MODEM_PW = '<رمز-عبور-شما>'    # هرگز کامیت نمی‌شود؛ از محیط خوانده می‌شود

# ۳. همهٔ VLANها را برای یافتن Access Concentrator جاروب و سپس تحلیل کنید
pwsh -File tools/vlan_scanner.ps1
```

**روی هیچ VLANای `PADO` نگرفتید؟** پس مشکل *بالادستِ تگ VLAN شما* است —
مستقیم به [§۶ · علت ریشه‌ای](#۶--علت-ریشه‌ای-راستی‌آزمایی‌شده-نه-حدسی) و
[§۷ · اپراتور چه باید بکند](#۷--اپراتور-isp-چه-باید-بکند) بروید.

---

## 📑 فهرست مطالب

1. [مرور کلی](#۱--مرور-کلی)
2. [توپولوژی](#۲--توپولوژی)
3. [روش‌شناسی — به هیچ چیز اعتماد نکن، همه چیز را راستی‌آزمایی کن](#۳--روش‌شناسی--به-هیچ-چیز-اعتماد-نکن-همه-چیز-را-راستی‌آزمایی-کن)
4. [آموزش مختصر PPPoE / GPON](#۴--آموزش-مختصر-pppoe--gpon)
5. [یافته‌های کلیدی](#۵--یافته‌های-کلیدی)
6. [علت ریشه‌ای (راستی‌آزمایی‌شده، نه حدسی)](#۶--علت-ریشه‌ای-راستی‌آزمایی‌شده-نه-حدسی)
7. [اپراتور (ISP) چه باید بکند](#۷--اپراتور-isp-چه-باید-بکند)
8. [ساختار مخزن](#۸--ساختار-مخزن)
9. [مرجع کامل ابزارها (هر فایل، با لینک)](#۹--مرجع-کامل-ابزارها)
10. [فهرست فرمان‌های تلنت](#۱۰--فهرست-فرمان‌های-تلنت)
11. [امنیت و حریم خصوصی](#۱۱--امنیت-و-حریم-خصوصی)
12. [وضعیت و کارهای باقی‌مانده](#۱۲--وضعیت-و-کارهای-باقی‌مانده)
13. [پرسش‌های متداول PPPoE / GPON](#۱۳--پرسش‌های-متداول-pppoe--gpon)
14. [واژه‌نامه](#۱۴--واژه‌نامه)
15. [مشارکت، مجوز و ارجاع](#۱۵--مشارکت-مجوز-و-ارجاع)

---

## ۱ · مرور کلی

یک خط **فیبر نوری GPON** خانگی موفق به برقراری نشست **PPPoE** نمی‌شود
(**خطای ۶۵۱ ویندوز = «رایانهٔ راه دور پاسخ نداد»**) و این وضعیت حدود **۸ ماه** ادامه
داشته است، در حالی که لایهٔ نوری کاملاً سالم است (**وضعیت PLOAM برابر `O5`**، توان
Rx/Tx نرمال).

این مخزن **سابقهٔ کامل و قابل‌ممیزی** بررسی است:

* **ابزارهایی** که برای تولید و ضبط شواهد سطح‌پکت ساخته شد (PowerShell +
  فراخوانی C# به `wpcap.dll` از طریق P/Invoke، که از راه دور روی یک تونل reverse-SSH
  اجرا می‌شوند — چون میزبان ویندوزی **هیچ Python**ای ندارد)؛
* **آزمایش‌هایی** که اجرا شد (یک جاروب کامل کشف روی VLANهای ۱ تا ۴۰۹۴، کنترل‌مثبت،
  و اثبات درست‌ساخت بودن فریم‌ها)؛
* و **شواهد سطح دستگاه** از کنسول مهندسی تلنتِ خودِ مودم.

هدف: پاسخ به این پرسش با ادعای صفر و شاهد صد در صد — *«چرا `PADI` ما هرگز یک `PADO`
دریافت نمی‌کند؟»*

---

## ۲ · توپولوژی

```text
┌────────┐   ┌──────────────────┐   reverse SSH    ┌────────────────────┐
│ Agent  │──▶│ Ubuntu server     │──127.0.0.1:2222─▶│ Windows 10 host     │
└────────┘   │ <REDACTED_SERVER_IP> │   tunnel        │ <REDACTED_HOSTNAME> │
             └──────────────────┘                    └─────────┬──────────┘
                                                               │ Realtek Ethernet NIC
                                                               ▼
                                              ┌──────────────────────────────┐
                                              │ Hyper-V External vSwitch       │
                                              │  "PPPoE-VLAN827"  (+ MonTrunk) │
                                              └───────────────┬────────────────┘
                                                              ▼
                                              ┌──────────────────────────────┐
                                              │ Huawei HG8310M ONT             │
                                              │ 192.168.100.1 · pure bridge    │
                                              └───────────────┬────────────────┘
                                                              ▼ GPON fiber
                                              ┌──────────────────────────────┐
                                              │ Fiberhome OLT (ISP)            │
                                              └───────────────┬────────────────┘
                                                              ▼
                                                         Internet / BRAS
```

**صفحهٔ تزریق / شنود:** چون کارت شبکهٔ فیزیکی زیر vSwitchِ Hyper-V پنهان است و برای
Npcap دیده نمی‌شود، یک vNIC مدیریتی دوم در **حالت trunk** — به‌نام **`MonTrunk`** —
به همان vSwitch به‌عنوان درگاه تزریق‌وشنود متصل شده است
(دستگاه Npcap: `\Device\NPF_{…E684ADD}`). تمام فریم‌های خام PPPoE با تگ 802.1Q از
همان‌جا ارسال و ضبط می‌شوند.

---

## ۳ · روش‌شناسی — به هیچ چیز اعتماد نکن، همه چیز را راستی‌آزمایی کن

بررسی، پشتهٔ OSI را **از پایین‌به‌بالا** (L1 → L7) دنبال کرد و دو تکنیک مستقل به کار
گرفت تا هر نتیجه به‌جای «محتمل» بودن، **قابل‌اعتماد** باشد:

| # | اصل | چگونه اعمال شد |
|---|-----|----------------|
| ۱ | **کنترل مثبت** | پیش از اعتماد به هر نتیجهٔ «۰ PADO»، فریم‌های مصنوعی `PADO`/`PADS` روی VLAN 827 تزریق شد تا **اثبات شود آشکارساز کور نیست** (نگاه کنید به [`positive_control.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/positive_control.ps1)). |
| ۲ | **هم‌سنجی بین‌لایه‌ای** | نتیجهٔ جاروب لایهٔ ۲ با شمارنده‌های مهندسی GPON خودِ مودم روی تلنت مقایسه شد — دو منبع مستقل که با هم می‌خوانند. |
| ۳ | **اثبات درست‌ساخت بودن** | پیش از نتیجه‌گیری «پاسخی نیست»، خودِ `PADI`های ما به‌درستی با تگ 802.1Q راستی‌آزمایی شدند (`eth.type==0x8100`, `vlan.etype==0x8863`) (نگاه کنید به [`deep_frame_probe.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/deep_frame_probe.ps1)). |
| ۴ | **راستی‌آزمایی نام فیلد** | خودِ فیلدهای فیلترِ tshark راستی‌آزمایی شدند — که یک باگ واقعی در آنالایزر را آشکار کرد (پایین‌تر). |

### 🐞 باگ آنالایزری که پیدا و اصلاح شد

آنالایزر اولیه روی `pppoed.code==0x07` فیلتر می‌کرد. این فیلد **وجود ندارد**:
فیلترِ *پروتکل* برابر `pppoed` است، اما فیلدِ *کد* روی لایهٔ والدِ PPPoE قرار دارد
و نامش **`pppoe.code`** است (و Host-Uniq برابر `pppoed.tags.host_uniq` است).

حالت شکست، **بدتر** از برگرداندن صفر است — tshark **کل دستور را لغو می‌کند**:

```console
$ tshark -r capture.pcapng -Y "pppoed.code==0x07"
tshark: Neither "pppoed.code" nor "0x07" are field or protocol names.

$ tshark -r capture.pcapng -T fields -e pppoed.code
tshark: Some fields aren't valid:
        pppoed.code            # ← هیچ خروجی‌ای تولید نمی‌شود
```

چون فراخوان‌ها `stderr` را به `$null` هدایت می‌کنند و با
`$ErrorActionPreference='SilentlyContinue'` اجرا می‌شوند، آن خطا **دیده نمی‌شد**:
اپراتور یک نتیجهٔ خالی می‌دید و آن را «PADO ای نیست» تفسیر می‌کرد، در حالی که در
واقعیت *هیچ جست‌وجویی اجرا نشده بود*. یک `PADO` واقعی از دست می‌رفت.

* پس از اصلاح، کنترل مثبت به‌درستی **`PADO=6 / PADS=6`** را گزارش کرد و
  `vlan.id=827` را استخراج کرد — که ثابت می‌کند آنالایزر اکنون درست کار می‌کند.
* سپس کل جاروب ۴۰۹۴-VLANای **دوباره تحلیل شد** و همچنان **۰ PADO در همه‌جا** را
  نشان داد — این‌بار یک صفرِ *قابل‌اعتماد*.

> دقیقاً به همین دلیل دستور «اسکنر خودت را چک کن، شاید باگ داشته باشد» اهمیت داشت:
> این ظن **درست** بود و باگ **واقعی** بود.

#### ⚠️ بازرسی بعدی: اصلاح در ابتدا **کامل نبود**

بازرسی بعدیِ درختِ منتشرشده نشان داد که این اصلاح فقط روی **۲ فایل از ۳۲** اعمال
شده بود — **۲۶ فایل هنوز از `pppoed.code` نامعتبر استفاده می‌کردند**، و
`scanner_selfcheck.ps1` هم از `pppoed.tag.host_uniq` استفاده می‌کرد که وجود ندارد
(نام درست جمع است: `pppoed.tags.host_uniq`). آن فایل‌ها بی‌صدا هیچ خروجی تولید
نمی‌کردند. همهٔ آن‌ها اکنون اصلاح شده‌اند و مجموعه‌ابزار یک **خودآزمون** دارد که
بازگشتِ بی‌سروصدای این دسته از باگ‌ها را ناممکن می‌کند:

```powershell
.\tools\fvselftest.ps1     # خروجِ ۰ ⇒ نتیجهٔ «۰ PADO» معنادار است
```

`fvselftest.ps1` یک کپچرِ مصنوعی می‌سازد که **به‌طور اثبات‌شده** مجموعهٔ
PADI/PADO/PADR/PADS/PADT را در خود دارد، سپس بررسی می‌کند که هر نام‌فیلد و هر
فیلترِ نمایشیِ به‌کاررفته در این مخزن، دقیقاً همان چیزی را پیدا کند که باید
(۲۲ گزاره). تنها به tshark نیاز دارد — بدون ONT، بدون Npcap، بدون سخت‌افزار.
اگر شکست بخورد، **به هیچ نتیجهٔ کپچری از این ابزارها نمی‌توان اعتماد کرد.**

> `diag_fields.ps1` **به‌عمد** هنوز *هر دو* املا را آزمایش می‌کند — کارِ آن ابزار
> همین است که نشان دهد کدام نام درست است.

---

## ۴ · آموزش مختصر PPPoE / GPON

<details>
<summary><b>مرحلهٔ کشف PPPoE (برای باز کردن کلیک کنید)</b></summary>

| فریم | کد | EtherType | جهت |
|------|----|-----------|-----|
| **PADI** — آغاز | `0x09` | `0x8863` (کشف) | کلاینت → پخش همگانی |
| **PADO** — پیشنهاد | `0x07` | `0x8863` | سرور → کلاینت |
| **PADR** — درخواست | `0x19` | `0x8863` | کلاینت → سرور |
| **PADS** — تأیید نشست | `0x65` | `0x8863` | سرور → کلاینت |
| **PADT** — خاتمه | `0xa7` | `0x8863` | هر دو |
| *دادهٔ نشست* | — | `0x8864` (نشست) | هر دو |

اگر کلاینت `PADI` بفرستد و **هرگز `PADO` دریافت نکند**، ویندوز **خطای ۶۵۱** می‌دهد.
کل این بررسی در اصل همین است: *«چرا `PADI` ما هرگز یک `PADO` به‌دست نمی‌آورد؟»*

</details>

<details>
<summary><b>تگ‌گذاری VLAN با 802.1Q و ماشین‌حالت PLOAM در GPON (برای باز کردن کلیک کنید)</b></summary>

* EtherType تگِ **802.1Q** برابر `0x8100`؛ **VLAN 827** برابر `0x033b`.
* **ثبت PLOAM در GPON:** `O1 → O2 → O3 (ranging / SN) → O4 → O5 (عملیاتی)`.
  شناسهٔ ONU-ID در گذارِ `O3 → O4` تخصیص می‌یابد.
* پس از ثبت، OLT **سرویس داده** (GEM port + T-CONT + VLAN سرویس + نگاشت bridge) را
  از طریق **OMCI** به مودم push می‌کند. *همین گام است که اینجا غایب است.*

</details>

---

## ۵ · یافته‌های کلیدی

### ۵٫۱ جاروب کامل VLAN (۱ تا ۴۰۹۴)

به‌ازای **هر VLAN** یک `PADI` با تگ 802.1Q ارسال شد (Host-Uniq شناسهٔ VLAN را کد
می‌کند تا هر پاسخ به VLAN خودش نسبت داده شود). نتیجه:

> ### **۰ PADO / ۰ PADS روی هر ۴۰۹۴ VLAN.**

پس VLAN 827 **«VLAN اشتباه» نیست** — *هیچ* VLANای اصلاً پاسخ نمی‌دهد. ایراد
**پایین‌تر** از لایهٔ PPPoE/VLAN قرار دارد.

### ۵٫۲ تشخیص از راه کنسول مهندسی تلنت (شاهد تعیین‌کننده)

تلنت (پورت ۲۳) باز است؛ کنسول مهندسی از راه `<TELNET_USER>` → `su` → `SU_WAP>`:

| فرمان | نتیجه | تفسیر |
|-------|-------|-------|
| `display onu info` | `onuid:43 · reg status:O5` | **مودم کاملاً ثبت شده است**؛ OLT سریال را پذیرفته و شناسهٔ ۴۳ را داده |
| گزارش PLOAM | `O1→O2→O3→O4→O5` | ranging و ثبت موفق بوده → **مشکل از احراز هویت SN/PLOAM نیست** |
| `display optic` | Rx ≈ −۲۴٫۲ dBm / Tx ≈ +۲٫۳ dBm | توان نوری نرمال |
| `display pon statistics` (۲ نمونه) | **Rx gem +۱۵٬۰۰۰**، **Tx gem ثابت**، `Tx octets = 0`، `Tx unicast = 0` | downstream می‌رسد؛ **هیچ دادهٔ کاربری به بالا نمی‌رود** |
| `display poncnt gemport upstatistic` | `ERROR 0xfc000105` | **هیچ GEM port دادهٔ upstream وجود ندارد** |
| `display wan layer all` | *(خالی)* | bridge خالص (مورد انتظار) |
| `display macaddress` | مک PC روی Port 1 / VLAN 1 یاد گرفته شده | مسیر LAN → مودم سالم است |

تعیین‌کننده‌ترین عدد: **`Tx octets = 0`** — مودم در کل مدت روشن‌بودنش **صفر** بایت
دادهٔ کاربر به بالا فرستاده است (فقط ترافیک مدیریتی OMCI). به‌سادگی هیچ مسیر دادهٔ
upstreamی برای عبور یک `PADI` وجود ندارد.

---

## ۶ · علت ریشه‌ای (راستی‌آزمایی‌شده، نه حدسی)

> مودم از نظر نوری **سینک و در GPON ثبت شده است** (`O5`، `ONU-ID 43`)، اما OLT یک
> **سرویس داده — GEM port + T-CONT + VLAN سرویس + نگاشت bridge —** (که معمولاً پس
> از ثبت از راه **OMCI** push می‌شود) برای این مودم **تخصیص نداده است**.
>
> در نتیجه `PADI` در سمت بالا **در لایهٔ PON دور ریخته می‌شود**، پس **هیچ `PADO`ای
> برنمی‌گردد — روی هیچ VLANای**. این یک **کاستی پیکربندی سرویس در سمت OLT (ISP)**
> است، نه ایراد پیکربندی مودم، VLAN، فریم‌ور یا نوری.

### چرا ارتقای فریم‌ور نمی‌تواند این را حل کند

عنصر گم‌شده (پروفایل GEM / T-CONT / VLAN سرویس) توسط **OLT از راه OMCI** push
می‌شود. هیچ نسخهٔ فریم‌ور مودمی نمی‌تواند سرویس دادهٔ upstreamی را که OLT تخصیص
نداده است **بسازد**. فریم‌ور شاید برای پایداری ارتقا یابد، اما **جایگزین** پیکربندی
سرویس در سمت OLT نمی‌شود.

---

## ۷ · اپراتور (ISP) چه باید بکند

مودم **ثبت شده است** — `ONU-ID 43`، وضعیت `O5`، سریال `<REDACTED_SN>`، Rx ≈ −۲۴٫۲ dBm.

لطفاً سرویس **داده** را برای این مودم روی OLT **اضافه / اصلاح** کنید:

- یک **GEM port** متصل به یک **T-CONT**،
- که **VLAN سرویس** صحیح را حمل کند،
- با یک **نگاشت bridge / line-profile** تا PPPoE (با EtherType `0x8863` / `0x8864`)
  به سمت **بالا** و به BRAS حمل شود.

در حال حاضر **هیچ GEM دادهٔ upstreamی وجود ندارد** (`Tx octets = 0`)، بنابراین
`PADI` هرگز به BRAS نمی‌رسد و هیچ `PADO`ای برنمی‌گردد.

> 📄 نسخهٔ آمادهٔ ارائه به اپراتور (دوزبانه) در
> [`docs/ISP_HANDOFF.md`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/docs/ISP_HANDOFF.md).

---

## ۸ · ساختار مخزن

```text
pppoe-vlan-gpon-diagnostics/
├── README.md                 ← گزارش کامل (انگلیسی)
├── README.fa.md              ← این سند (فارسی)
├── .gitignore                ← استثنا کردن اسرار و فایل‌های ضبط پکت
├── docs/
│   ├── SESSION_LOG.md        ← گزارش کامل و زمان‌دار بررسی + علت ریشه‌ای
│   └── ISP_HANDOFF.md        ← سند دوزبانهٔ تحویل به اپراتور
├── telnet-cmds/              ← فهرست فرمان‌های تلنت فقط‌خواندنی (بخش ۱۰)
│   ├── tcmds_read.txt
│   ├── tcmds_omci.txt
│   ├── tcmds_omci2.txt
│   ├── tcmds_flow.txt
│   └── tcmds_gem.txt
└── tools/                    ← ۱۱۶ ابزار PowerShell + shell (بخش ۹)
    ├── fvconfig.ps1          ← پیکربندی مشترک: تعیین MAC / tshark / Npcap / اعتبارنامه‌ها
    └── fvselftest.ps1        ← اثبات می‌کند مجموعه‌ابزار کور نیست (اول این را اجرا کنید)
```

### ۸٫۱ · پیکربندی — هیچ مقدار حساسی hard-code نشده است

هر مقدارِ وابسته به محیط (مکِ میزبان، GUID دستگاه Npcap، مسیر Wireshark،
رمزها) **در زمان اجرا** توسط
[`tools/fvconfig.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/fvconfig.ps1)
تعیین می‌شود. نسخه‌های قبلی یک مکِ واقعی و یک GUID مخصوصِ همان دستگاه را hard-code
کرده بودند و — پس از پاک‌سازیِ عمومیِ اسرار — رشته‌های تحت‌اللفظیِ
`<REDACTED_MAC>` / `<REDACTED_WEB_PW>` به‌عنوان **مقدار واقعی** به‌کار می‌رفتند، که
نتیجه‌اش `tshark: Syntax error near "<"` و شکستِ ورودِ وب بود. اکنون هیچ‌چیز
hard-code نیست و مقداری که قابل تعیین نباشد، به‌جای شکستِ بی‌صدا، **خطای روشن**
تولید می‌کند.

| متغیر | کاربرد | پیش‌فرض |
|---|---|---|
| `FV_SRC_MAC` | مکی که PADI با آن فرستاده می‌شود / فریم‌های خودمان با آن شناسایی می‌شوند | تشخیص خودکار از نخستین آداپتور فیزیکیِ Up |
| `FV_ADAPTER` | نام آداپتور برای استخراج مک و GUID مربوط به Npcap | — |
| `FV_MONTRUNK_MAC` | مکِ vNIC مانیتور/ترانکِ Hyper-V | تعیین‌نشده ⇒ آن شرط از فیلترها حذف می‌شود |
| `FV_NPCAP_DEV` | دستگاه ضبط/تزریق، مثلاً `\Device\NPF_{GUID}` | مشتق‌شده از `FV_ADAPTER` |
| `FV_NPCAP_DEV_PHYS` / `FV_PHYS_ADAPTER` | کارت فیزیکی **زیرِ** vSwitch (جایی که تگ 802.1Q اعمال‌شده توسط vSwitch دیده می‌شود) | نخستین آداپتور فیزیکیِ Up، وگرنه `FV_NPCAP_DEV` |
| `FV_NPCAP_DEV_VNIC` / `FV_VNIC_ADAPTER` | vNIC نوع vEthernet مربوط به VLAN، **بالای** vSwitch | `FV_NPCAP_DEV` |
| `FV_WIRESHARK_DIR` | پوشهٔ Wireshark | `PATH`، سپس مسیرهای نصب استاندارد |
| `FV_MODEM_IP` / `FV_MODEM_USER` | رابط وب ONT | `192.168.100.1` / `telecomadmin` |
| `FV_MODEM_PW` | رمز وب ONT — **الزامی**، هرگز کامیت نمی‌شود | ندارد (خطا می‌دهد) |
| `FV_TELNET_CREDS` / `FV_TELNET_CREDS_FILE` | اعتبارنامهٔ تلنت به شکل `user:pass` | بازگشت به اعتبارنامهٔ وب |

```powershell
# ۱. راستی‌آزمایی اینکه مجموعه‌ابزار واقعاً می‌تواند پاسخ را تشخیص دهد (بدون نیاز به سخت‌افزار)
.\tools\fvselftest.ps1

# ۲. ابزارها را به این ماشین معرفی کنید
$env:FV_ADAPTER  = 'MonTrunk'
$env:FV_MODEM_PW = '<ont-web-password>'
. .\tools\fvconfig.ps1 ; Show-FvConfig      # مقادیرِ تعیین‌شده را چاپ می‌کند، هرگز رمز را نه

# ۳. جاروب، سپس تحلیل
.\tools\vlan_scanner.ps1 -Start 1 -End 4094
.\tools\scan_analyze.ps1 -Pcap C:\Windows\Temp\scan_1_4094.pcapng
```

> ⚠️ [`do_reboot.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/do_reboot.ps1)
> تنها ابزاری است که **سرویس را قطع می‌کند**. اکنون تأیید صریح لازم دارد —
> برای پیش‌نمایش از `-WhatIf` و برای اجرای بدون‌نظارت از `-Force` استفاده کنید.

📄 **روایت کامل:** [`docs/SESSION_LOG.md`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/docs/SESSION_LOG.md)

---

## ۹ · مرجع کامل ابزارها

هر فایل داخل [`tools/`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/tree/main/tools) در
زیر آمده است، گروه‌بندی‌شده بر اساس هدف، همراه با لینک مستقیم و توضیح اینکه **چه
می‌کند و چرا وجود دارد**. این ابزارها به‌صورت تکرارشونده و در جریان یک بررسی زنده
ساخته شدند، بنابراین برخی گروه‌ها چند نسخهٔ تکاملیِ یک ایده را در خود دارند — همه
برای یک سابقهٔ کامل و قابل‌ممیزی نگه داشته شده‌اند و به‌همان شکل علامت‌گذاری شده‌اند.

راهنمای نشانه‌ها: ⭐ = ابزار اصلی/تعیین‌کننده · 🔁 = نسخهٔ تکاملی/تکرار · 🧪 = آزمایش یک‌باره

### ۹٫۰ · ابزارهای ستاره‌دار (از اینجا شروع کنید)

| ابزار | چه می‌کند |
|------|-----------|
| ⭐ [`fvselftest.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/fvselftest.ps1) | **اول این را اجرا کنید.** یک کپچرِ مصنوعی می‌سازد که **به‌طور اثبات‌شده** شامل PADI/PADO/PADR/PADS/PADT است، سپس بررسی می‌کند هر نام‌فیلد و هر فیلترِ نمایشیِ این مخزن دقیقاً همان چیزی را پیدا کند که باید (۲۲ گزاره). فقط به tshark نیاز دارد — بدون ONT، بدون Npcap، بدون سخت‌افزار. **خروجِ ۰ پیش‌شرطِ اعتماد به هر نتیجهٔ «۰ PADO» است.** |
| ⭐ [`fvconfig.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/fvconfig.ps1) | **ماژول پیکربندی مشترک** (همهٔ ابزارها آن را dot-source می‌کنند). مکِ مبدأ، دستگاه Npcap، مسیرهای `tshark`/`dumpcap` و اعتبارنامه‌های مودم/تلنت را **در زمان اجرا** از متغیرهای محیطی یا کشفِ زندهٔ آداپتور تعیین می‌کند و اگر مقداری قابل تعیین نباشد **خطا می‌دهد** — پس هیچ placeholderی نمی‌تواند به‌عنوان مقدار واقعی به‌کار رود. `Show-FvConfig` مقادیر تعیین‌شده را چاپ می‌کند (هرگز رمز را نه). نگاه کنید به بخش ۸٫۱. |
| ⭐ [`vlan_scanner.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/vlan_scanner.ps1) | **اسکنر VLAN.** فراخوانی C# به `wpcap.dll` از راه P/Invoke؛ به‌ازای **هر VLAN** یک `PADI` با تگ 802.1Q روی درگاه trunkِ `MonTrunk` می‌فرستد و شناسهٔ VLAN را در تگ Host-Uniq کد می‌کند (`"VL"+hi+lo`) تا پاسخ‌ها قابل‌انتساب باشند. پارامترها `-Start 1 -End 4094`، فاصلهٔ ۸ میلی‌ثانیه. این موتور جاروب کامل ۱ تا ۴۰۹۴ است. |
| ⭐ [`scan_analyze.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/scan_analyze.ps1) | **آنالایزر (باگ‌اصلاح‌شده).** مبتنی بر tshark؛ `PADO`/`PADS` را می‌شمارد و VLAN + Host-Uniq را استخراج می‌کند. حاوی اصلاح حیاتی **`pppoed.code` → `pppoe.code`** برای Wireshark 4.6.5 — که اکنون در **همهٔ** اسکریپت‌های آنالایزر اعمال شده است، نه فقط این یکی (نگاه کنید به «بازرسی بعدی» در بخش ۳). کاربرد: `scan_analyze.ps1 -Pcap <capture.pcapng>`. |
| ⭐ [`positive_control.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/positive_control.ps1) | **اثبات می‌کند آنالایزر کور نیست.** فریم‌های مصنوعی `PADO (0x07)` + `PADS (0x65)` را روی VLAN 827 (مک سرور جعلی → مک ما) از راه `wpcap` تزریق می‌کند و سپس تأیید می‌کند که `scan_analyze.ps1` آن‌ها را تشخیص می‌دهد. تأیید شد: `PADO=6/PADS=6`. |
| ⭐ [`diag_fields.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/diag_fields.ps1) | **کشف نام فیلد.** pcap کنترل‌مثبت را از هر دو فیلتر `pppoed.code` و `pppoe.code` عبور می‌دهد تا ثابت کند کدام نام فیلد در tshark 4.6.5 درست است. باگ آنالایزر این‌گونه دقیق پیدا شد. |
| ⭐ [`deep_frame_probe.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/deep_frame_probe.ps1) | **اثبات درست‌ساخت بودن `PADI`های ما.** تأیید می‌کند `eth.src==مک ما`، `eth.type==0x8100`، `vlan.etype==0x8863` — یعنی پیش از نتیجه‌گیری «پاسخی نیست»، probeهای ما واقعاً فریم‌های PPPoE-discovery با تگ VLAN درست هستند. |
| ⭐ [`telnet_login2.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/telnet_login2.ps1) | **کلید تلنت.** کلاینت تلنت خام روی TCP (بدون وابستگی به `telnet.exe`) با مذاکرهٔ IAC و فهرست پشتیبانِ گواهی‌ها؛ در صورت موفقیت `?` را برای شمارش CLI اجرا می‌کند و `su` (حالت مهندسی) را می‌آزماید. فقط‌خواندنی. *(گواهی‌های کاری پوشانده شده.)* |
| ⭐ [`telnet_run.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/telnet_run.ps1) | **اسب‌بارکش تلنت.** اجراکنندهٔ عمومی: وارد می‌شود، `su` می‌زند (`SU_WAP>`)، سپس فهرستی از فرمان‌ها را از یک `-CmdFile` اجرا می‌کند و هر فرمان + خروجی را چاپ می‌کند. گواهی‌ها را از یک فایل بیرونی می‌خواند (نه hard-code). با فهرست‌های [`telnet-cmds/`](#۱۰--فهرست-فرمان‌های-تلنت) استفاده می‌شود. |
| ⭐ [`finalize.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/finalize.ps1) | **بازگردانی به حالت پایدار.** vNIC اصلی را به حالت *untagged* برمی‌گرداند (تا پنل وب مودم + مسیر مدیریت در دسترس بماند)، `MonTrunk` را فعال نگه می‌دارد، و یک اسکریپت آمادهٔ اجرای **«go-live»** می‌نویسد تا لحظه‌ای که ISP سرویس را تخصیص داد، VLAN 827 دوباره تگ‌گذاری و اتصال برقرار شود. |

### ۹٫۱ · محیط و راه‌اندازی vSwitch

| ابزار | چه می‌کند |
|------|-----------|
| [`caps.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/caps.ps1) | نسخهٔ ویندوز، وضعیت قابلیت/ماژول Hyper-V و اطلاعات درایور NIC را گزارش می‌کند — یک عکس‌فوری از قابلیت‌های میزبان. |
| [`mkvsw.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/mkvsw.ps1) | vSwitch خارجی Hyper-V را متصل به NIC رئل‌تک می‌سازد (`AllowManagementOS=true`) و `RegVlanid` سطح‌درایور را به ۰ ری‌ست می‌کند. |
| [`vsw.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/vsw.ps1) | سوییچ‌های VM موجود، vNICهای میزبان و همهٔ آداپتورهای شبکه (از جمله پنهان/مجازی) را فهرست می‌کند. |
| [`trunkcap.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/trunkcap.ps1) | vNIC مدیریتی دومِ **`MonTrunk`** را روی همان vSwitch در حالت **trunk** اضافه می‌کند (`AllowedVlanIdList 1-1000`) تا تگ‌های 802.1Q برای ضبط دیده شوند. |
| [`cleanmon.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/cleanmon.ps1) | همهٔ اتصالات پروتکل L3 را روی `MonTrunk` غیرفعال می‌کند (اما نه Npcap) تا RAS/PPPoE به‌اشتباه از آن استفاده نکند — آن را یک شنودگر خالص نگه می‌دارد. |
| [`chkmon.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/chkmon.ps1) | اتصالات پروتکل فعلی روی `MonTrunk` و `PPPoE-VLAN827` را چاپ می‌کند. |
| [`whichnic.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/whichnic.ps1) | مک/ifIndex/وضعیت/توضیح هر آداپتور را نگاشت می‌کند — برای تشخیص اینکه کدام vNIC کدام است. |
| [`iflist.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/iflist.ps1) | رابط‌های ضبط dumpcap را فهرست می‌کند و نام NetAdapter → GUID را نگاشت می‌کند (برای ساخت مسیر `\Device\NPF_{GUID}`). |
| [`caplist.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/caplist.ps1) | نسخهٔ dumpcap و فهرست شماره‌دار رابط‌های ضبط آن را چاپ می‌کند. |
| [`pychk.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/pychk.ps1) | بررسی می‌کند آیا Python / Scapy روی میزبان هست یا نه — که نیست، و *همین* دلیل انتخاب رویکرد C#/wpcap است. |
| [`inspect.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/inspect.ps1) | پشته‌شدن درایور فیلتر NIC، پروسه‌های ESET/فایروال، پروفایل‌های Windows Firewall و ورودی‌های phonebook مربوط به RAS/PPPoE را بازرسی می‌کند. |

### ۹٫۲ · پیکربندی و راستی‌آزمایی VLAN

| ابزار | چه می‌کند |
|------|-----------|
| [`setvlan.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/setvlan.ps1) | ویژگی پیشرفتهٔ سطح‌درایور `RegVlanid` (VLAN 827) را روی آداپتور اترنت فیزیکی می‌خواند و تنظیم می‌کند. |
| [`vlandef.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/vlandef.ps1) | مقدار فعلی `RegVlanid` و پیکربندی IP روی اترنت را نشان می‌دهد. |
| [`vlanverify.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/vlanverify.ps1) | `RegVlanid` را تأیید می‌کند و آداپتور را ری‌استارت می‌کند تا تنظیم VLAN اعمال شود. |
| [`vlanproof.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/vlanproof.ps1) | ARP را پاک می‌کند و مودم را پینگ می‌کند تا کارکرد مسیر vNIC مربوط به VLAN اثبات شود. |
| [`vlantest.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/vlantest.ps1) 🧪 | می‌شمارد چند فریم واقعاً تگ VLAN دارند — یک بررسی اولیه که تگ‌گذاری در حال انجام است. |
| [`untag.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/untag.ps1) | vNIC مربوط به `PPPoE-VLAN827` را به حالت **untagged** برمی‌گرداند و HTTP GET مودم را دوباره تست می‌کند (بازگردانی دسترسی). |
| [`vsweep.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/vsweep.ps1) 🔁 | تنظیم‌کنندهٔ پارامتری VLAN در حالت access/trunk (`-Mode access -Vlan 827`) که به‌عنوان بلوک سازنده در اسکریپت‌های جاروب استفاده می‌شود. |
| [`multisweep.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/multisweep.ps1) 🔁 | روی یک فهرست کوچک و صریح از VLANها (مثلاً `838,10,11,20,100`) اتصال برقرار می‌کند و نتایج PPPoE را گزارش می‌دهد — پیش‌درآمد اسکنر کامل. |
| [`quicksweep.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/quicksweep.ps1) 🔁 | جاروب سریع اتصال روی دو/سه VLAN برای بررسی‌های نقطه‌ای فوری. |
| [`bgsweep.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/bgsweep.ps1) 🔁 | جاروب پس‌زمینه: یک VLAN تنظیم می‌کند، اتصال می‌گیرد، ضبط می‌کند و تحلیل می‌کند — یک بستر خودکارسازی. |
| [`run_827.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/run_827.ps1) 🔁 | vNIC را روی VLAN 827 تنظیم می‌کند، اتصال می‌گیرد، روی MonTrunk ضبط می‌کند و کدهای PPPoE را گزارش می‌دهد. |
| [`run_311.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/run_311.ps1) 🔁 | همان بستر با هدف VLAN 311 (تست VLAN نامزد). |
| [`run_312.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/run_312.ps1) 🔁 | همان بستر با هدف VLAN 312 (تست VLAN نامزد). |
| [`run_unt.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/run_unt.ps1) 🔁 | همان بستر در حالت **untagged** (PC بدون تگ، مودم تگ می‌زند). |
| [`run827.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/run827.ps1) 🔁 | wrapper تک‌خطی مینیمال که اجرای VLAN 827 را فراخوانی می‌کند. |

### ۹٫۳ · اتصال + ضبط (تولید PADI برای PPPoE)

این اسکریپت‌ها VLAN 827 را تنظیم می‌کنند، یک ضبط `dumpcap` روی `MonTrunk` آغاز
می‌کنند، سپس یک اتصال PPPoE را (`rasdial "Broadband Connection"`) راه می‌اندازند تا
یک `PADI` واقعی صادر شود و هر پاسخی ضبط گردد. تفاوت‌شان عمدتاً در میزان تهاجمی‌بودن
اتصال و پهنای پنجرهٔ ضبط است.

| ابزار | چه می‌کند |
|------|-----------|
| [`cap_dial.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/cap_dial.ps1) 🔁 | پایه: شروع ضبط ← یک تلاش اتصال ← توقف ← نگه‌داشتن pcap برای تحلیل. |
| [`cap2.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/cap2.ps1) 🔁 | ضبط + یک اتصال، با فیلتر خروجی rasdial برای کدهای خطا/موفقیت. |
| [`cap2way.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/cap2way.ps1) 🔁 | نسخهٔ ضبط دوطرفه که گواهی‌ها را می‌خواند و خط اتصال + فریم‌های PPPoE را گزارش می‌دهد. |
| [`cap3.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/cap3.ps1) 🔁 | ضبط + اتصال به‌طور مشخص روی VLAN 827. |
| [`cap827.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/cap827.ps1) 🔁 | ضبط روی **رئل‌تک فیزیکی** (زیر vSwitch) برای دیدن تگی که vSwitch اعمال می‌کند. |
| [`captest.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/captest.ps1) 🧪 | تست سلامت خودِ `dumpcap`، با هدایت stderr به یک فایل برای اشکال‌زدایی راه‌اندازی ضبط. |
| [`dial827.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/dial827.ps1) 🔁 | فقط روی vSwitch مربوط به VLAN 827 اتصال می‌گیرد و وضعیت rasdial را چاپ می‌کند (بدون ضبط). |
| [`dbg_dial.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/dbg_dial.ps1) 🔁 | اتصال اشکال‌زدایی پارامتری (`-Vlan`): MonTrunk را فعال می‌کند، VLAN را تنظیم می‌کند، ۱۶ ثانیه ضبط می‌کند، اتصال می‌گیرد، سپس همهٔ فریم‌های PPPoED + مک‌های مبدأ PADI متمایز را می‌ریزد. |
| [`mondial.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/mondial.ps1) 🔁 | دستگاه NPF مربوط به MonTrunk را می‌یابد، ضبط می‌کند و اتصال می‌گیرد — بستر اتصال روی درگاه مانیتور. |
| [`megadial.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/megadial.ps1) 🔁 | **اتصال چکشی**: ۴۵ ثانیه ضبط، ۶ بار اتصال برای تضمین چند رگبار PADI، سپس خلاصه‌کردن `our_PADI / PADO / inbound_real_PPPoED` (با حذف مک خودمان + MonTrunk). |
| [`proof_padi.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/proof_padi.ps1) ⭐ | در یک پنجرهٔ ۲۲ ثانیه‌ای ۳ بار اتصال می‌گیرد و اثبات می‌کند فریم‌های `PADI (0x09, vlan 827)` تگ‌دار ما واقعاً روی سیم ظاهر می‌شوند، سپس تعداد `PADO` را گزارش و حالت untagged را بازمی‌گرداند. |
| [`final_probe.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/final_probe.ps1) 🔁 | probe ترکیبی مرحلهٔ پایانی: تنظیم VLAN ← ضبط ← اتصال ← تحلیل. |
| [`passive_listen.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/passive_listen.ps1) 🧪 | فقط شنود غیرفعال: vNIC اصلی untagged، فقط مشاهدهٔ آنچه شبکه/مودم بدون درخواست می‌فرستد. |
| [`physcap_test.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/physcap_test.ps1) 🧪 | MonTrunk را غیرفعال می‌کند تا RAS مجبور به استفاده از مسیر تگ‌دار شود، سپس ضبط می‌کند — کنترلی برای «آیا MonTrunk اختلال ایجاد می‌کند؟». |
| [`scenarioB.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/scenarioB.ps1) 🧪 | **سناریوی B** (PC بدون تگ، مودم تگ می‌زند): بدون تگ اتصال می‌گیرد و آنچه PC می‌فرستد (`vEthernet-827`) را با آنچه روی trunk ظاهر می‌شود مقایسه می‌کند — تست اینکه آیا خودِ مودم باید تگ را اضافه کند. |
| [`scenarioB2.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/scenarioB2.ps1) 🧪 | پالایش سناریوی B: ۲۲ ثانیه ضبط، **دو بار** اتصال برای تولید چند رگبار PADI، سپس فهرست همهٔ فریم‌های PPPoE + شناسه‌های VLAN متمایز دیده‌شده. |

### ۹٫۴ · آنالایزرهای ضبط (tshark)

| ابزار | چه می‌کند |
|------|-----------|
| [`analyze.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/analyze.ps1) 🔁 | مینیمال: تعداد کل پکت‌ها در یک pcap. |
| [`analyze2.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/analyze2.ps1) 🔁 | فریم‌های PPPoE-Discovery را تفصیل می‌دهد و بایت کد را رمزگشایی می‌کند (`0x09/0x07/0x19/0x65`). |
| [`analyze3.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/analyze3.ps1) 🔁 | یک نمای سلسله‌مراتب پروتکل به‌علاوهٔ فهرست VLAN + کد PPPoE اضافه می‌کند. |
| [`analyze_ms.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/analyze_ms.ps1) 🔁 | شمارش per-file از PADI تگ‌دار، هر PADI، PADO و PPPoED ورودی (توجه: نام فیلدهای پیش از اصلاح). |
| [`analyze_sweep.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/analyze_sweep.ps1) 🔁 | آنالایزر دسته‌ای که هر pcap جاروب را می‌پیماید و دادهٔ خام فریم‌های PPPoED را می‌ریزد. |
| [`scanner_selfcheck.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/scanner_selfcheck.ps1) 🔁 | خودبررسیِ اولیهٔ زنجیرهٔ اسکنر/آنالایزر (با `deep_frame_probe` + `positive_control` جایگزین شد). |
| [`b2dump.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/b2dump.ps1) 🧪 | هر فریم در یک ضبط کوچک را با type/proto/src/dst/vlan می‌ریزد. |
| [`diag2.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/diag2.ps1) 🧪 | همهٔ فریم‌ها را با eth.type + src/dst + پروتکل فهرست می‌کند (تریاژ سریع). |
| [`montags.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/montags.ps1) 🧪 | همهٔ فریم‌ها را بر حسب جهت/vlan/ethertype فهرست می‌کند و فریم‌هایی را که مبدأشان مک ما **نیست** (یعنی واقعاً ورودی) جدا می‌کند. |
| [`inspect_inbound.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/inspect_inbound.ps1) 🧪 | روی فریم‌های PPPoED ورودی (نه مک ما) در یک ضبط تمرکز می‌کند. |
| [`ipv6_detail.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/ipv6_detail.ps1) 🧪 | مبدأ IPv6 + انواع ICMPv6 را بازرسی می‌کند (رد می‌کند که نویز IPv6 RA به‌اشتباه یک پاسخ تلقی شود). |
| [`framedump.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/framedump.ps1) 🧪 | آیتم‌های منوی `frame.asp` وب‌پنل مودم (اهداف/لینک‌ها) را می‌ریزد — کمک‌ابزار نگاشت وب‌پنل. |
| [`diag1.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/diag1.ps1) 🧪 | یک ضبط پس‌زمینه برای تشخیص موردی آغاز می‌کند. |

### ۹٫۵ · دسترسی به کنسول مهندسی تلنت

| ابزار | چه می‌کند |
|------|-----------|
| ⭐ [`telnet_login2.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/telnet_login2.ps1) | ورود تلنت خام روی TCP با مذاکرهٔ IAC + فهرست پشتیبان گواهی؛ CLI را شمارش می‌کند (`?`) و `su` را می‌آزماید. **فقط‌خواندنی.** |
| ⭐ [`telnet_run.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/telnet_run.ps1) | اجراکنندهٔ عمومی فرمان: ورود ← `su` (`SU_WAP>`) ← اجرای فرمان‌ها از یک `-CmdFile` ← چاپ خروجی. گواهی‌ها از یک فایل بیرونی خوانده می‌شوند. |
| [`telnet_probe.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/telnet_probe.ps1) 🔁 | نخستین probe تلنت (سوکت خام، بدون `telnet.exe`)؛ وارد می‌شود و فقط فرمان‌های امن خواندن/راهنما را برای شناختن CLI اجرا می‌کند. با `telnet_login2` + `telnet_run` جایگزین شد. |

### ۹٫۶ · probe وب‌پنل مودم (HTTP فقط‌خواندنی)

همهٔ این‌ها به وب‌پنل HG8310M احراز هویت می‌کنند (توکن `GetRandCount.asp` ← رمز
base64 ← `POST /login.cgi`، با حساب وب‌ادمین کاری) و سپس صفحات وضعیت را **GET**
می‌کنند. همه **فقط‌خواندنی** هستند؛ الگوی مشترک ورود در
[`hwlib.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/hwlib.ps1) قرار دارد.

| ابزار | چه می‌کند |
|------|-----------|
| [`hwlib.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/hwlib.ps1) ⭐ | **کتابخانهٔ مشترک**: `HW-Connect` (ورود، نشست در `$global:HWS`) + `HW-Get` (GET احرازهویت‌شده). با dot-source توسط probeهای زیر استفاده می‌شود. |
| [`modem_login_test.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/modem_login_test.ps1) | تأیید می‌کند جریان ورود وب‌پنل کار می‌کند و نتیجه را گزارش می‌دهد. |
| [`modem_inline.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/modem_inline.ps1) | ورود درون‌خطی خودبسنده (توالی دقیق توکن/base64/کوکی/POST را مستند می‌کند). |
| [`modemping.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/modemping.ps1) | تأخیر پینگ ICMP + تأخیر HTTP GET خام به مودم را زمان‌سنجی می‌کند. |
| [`modemretry.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/modemretry.ps1) | منتظر می‌ماند تا وب‌سرور از نشست‌های قفل‌شده بهبود یابد، سپس TCP 80 + یک GET تازه را دوباره امتحان می‌کند. |
| [`modemstat.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/modemstat.ps1) | وارد می‌شود و صفحات وضعیت کلی مودم را می‌کشد. |
| [`probe_modem.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/probe_modem.ps1) | تست می‌کند کدام صفحات device/optic/eth واقعاً محتوا برمی‌گردانند (کشف صفحه). |
| [`d2.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/d2.ps1) 🧪 | `index.asp` را برای frame/iframe و همهٔ لینک‌های `.asp/.html/.cgi` اسکرپ می‌کند (نقشهٔ سایت). |
| [`d3.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/d3.ps1) 🧪 | نسخهٔ ورود + گرفتن مکرر صفحه. |
| [`d4.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/d4.ps1) 🧪 | نسخهٔ ورود + گرفتن هدفمند صفحه. |
| [`discover.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/discover.ps1) 🧪 | ساختار frame/منو را از `index.asp` استخراج می‌کند. |
| [`menuscan.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/menuscan.ps1) 🧪 | درخت منوی وب‌پنل را پس از ورود شمارش می‌کند. |
| [`framefull.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/framefull.ps1) 🧪 | **همهٔ** مسیرهای `.asp` ارجاع‌شده در `frame.asp` را فهرست می‌کند. |
| [`wanpages.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/wanpages.ps1) 🧪 | صفحات نامزد پیکربندی WAN/PPPoE را می‌گیرد. |
| [`wancheck.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/wancheck.ps1) 🧪 | صفحه(های) پیکربندی WAN را برای تنظیمات موجود PPPoE/bridge بررسی می‌کند. |
| [`wan_deep_check.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/wan_deep_check.ps1) 🧪 | بازرسی عمیق‌تر لایهٔ WAN از راه وب‌پنل. |
| [`wan_urls_probe.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/wan_urls_probe.ps1) ⭐ | حدود ۲۴ مسیر استاندارد صفحهٔ پیکربندی WAN/PPPoE/VLAN هواوی را در نسخه‌های مختلف فریم‌ور می‌آزماید و گزارش می‌دهد کدام واقعاً **وجود دارند** (HTTP 200 + طول غیرجزئی). تأیید می‌کند این واحد bridge خالص هیچ صفحهٔ سرویس WAN ندارد. |
| [`read_reset_page.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/read_reset_page.ps1) 🧪 | `reset.asp` را می‌خواند تا فرم‌های reboot/restore-default و اکشن‌های CGI را شمارش کند (فقط‌خواندنی؛ چیزی اجرا نمی‌شود). |
| [`gpon_auth_probe.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/gpon_auth_probe.ps1) ⭐ | probe **فقط‌خواندنی** برای صفحهٔ پیکربندی auth مربوط به GPON (SN / PLOAM / LOID / equipment-id). نتیجه: چنین صفحه‌ای در این وب‌پنل نیست؛ `get.cgi` یک stub برمی‌گرداند. |
| [`modem_config_backup.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/modem_config_backup.ps1) ⭐ | دانلودگر **پشتیبان کامل پیکربندی**: وارد می‌شود و `hw_ctree.xml` رمزگذاری‌شده را می‌کشد (چند endpoint پشتیبان را امتحان می‌کند) و یک نسخهٔ زمان‌دار ذخیره می‌کند. فقط‌خواندنی — برای پشتیبان‌گیری *پیش از* هر تغییر آینده. |

### ۹٫۷ · خوانندگان اطلاعات نوری / SN / دستگاه

| ابزار | چه می‌کند |
|------|-----------|
| [`read_sn_optic.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/read_sn_optic.ps1) ⭐ | اطلاعات دستگاه (SN / مدل / نسخه‌ها) را از `deviceinfo.asp` و اطلاعات نوری (توان Tx/Rx، دما، bias) را از `opticinfo.asp` می‌خواند. |
| [`optic.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/optic.ps1) 🔁 | صفحهٔ اطلاعات نوری را می‌کشد و توان Tx/Rx را چاپ می‌کند. |
| [`optic2.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/optic2.ps1) 🔁 | نسخهٔ خوانندهٔ نوری (با دور زدن مسیریابی برای رسیدن مستقیم به مودم). |
| [`opticfind.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/opticfind.ps1) 🔁 | صفحهٔ درست اطلاعات نوری را در چیدمان‌های مختلف فریم‌ور می‌یابد. |
| [`optread.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/optread.ps1) 🔁 | مقادیر توان نوری را می‌خواند و تجزیه می‌کند. |
| [`optfinal.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/optfinal.ps1) 🔁 | خوانندهٔ نوری تجمیع‌شدهٔ نهایی. |
| [`fulloptic.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/fulloptic.ps1) 🔁 | ریختِ کامل نوری به‌علاوهٔ همهٔ hrefها/صفحات InitValue در `index.asp`. |
| [`deepoptic.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/deepoptic.ps1) 🔁 | خوانندهٔ نوری مقاوم با تلاش‌های مجدد ورود. |
| [`sninfo.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/sninfo.ps1) 🔁 | توکن‌های SN / سریال / equipment-id را از صفحات اطلاعات دستگاه استخراج می‌کند. |
| [`ponstate.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/ponstate.ps1) ⭐ | نشانگرهای وضعیت PON/ثبت را از وب‌پنل می‌خواند. |
| [`linkstate.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/linkstate.ps1) 🔁 | **LinkStatus / LinkTime** نوری را از وب‌پنل می‌خواند. |
| [`dump.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/dump.ps1) 🧪 | وارد می‌شود و صفحهٔ اطلاعات نوری را یک‌جا می‌گیرد (ریخت سریع). |
| [`extract_vals.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/extract_vals.ps1) 🧪 | انتساب‌های متغیر جالب JS (مقادیر) را از صفحات وب استخراج می‌کند. |
| [`media_check.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/media_check.ps1) 🧪 | وضعیت media/اتصال vNIC مربوط به `PPPoE-VLAN827` را در طول زمان پس از تنظیم VLAN 827 نظرسنجی می‌کند. |

### ۹٫۸ · وضعیت میزبان، مسیریابی و بازگردانی

| ابزار | چه می‌کند |
|------|-----------|
| [`backup.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/backup.ps1) ⭐ | وضعیت فعلی شبکه (آداپتورها، vSwitch، ویژگی‌های پیشرفته، `RegVlanid`) را ذخیره می‌کند تا هر تغییر قابل‌بازگشت باشد. |
| [`state.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/state.ps1) | وضعیت سریع: کدام رابط `192.168.100.2` را دارد، به‌علاوهٔ یک پینگ مودم. |
| [`state_now.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/state_now.ps1) | عکس‌فوری از vSwitch، حالت VLAN مربوط به vNIC ManagementOS و همهٔ آداپتورها. |
| [`verify_state.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/verify_state.ps1) ⭐ | مسیر مدیریت (Wi-Fi/Tailscale بالا) + وضعیت VLAN مربوط به vSwitch/vNIC را تأیید می‌کند — بررسی ایمنی پیش/پس از تغییر. |
| [`verify2.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/verify2.ps1) | زنده‌بودن SSH/میزبان + بالا بودن آداپتورهای مدیریت را تأیید می‌کند. |
| [`chk.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/chk.ps1) | تأیید می‌کند تگ‌گذاری کار می‌کند: IP روی NIC فیزیکی رفته، vNIC مربوط به VLAN 827 حاضر است، مودم untagged از vNIC تگ‌دار غیرقابل‌دسترس است. |
| [`routes.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/routes.ps1) | همهٔ رابط‌های IPv4 غیرloopback و مسیر به `192.168.100.1` را فهرست می‌کند. |
| [`fixroute.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/fixroute.ps1) | یک مسیر on-link با متریک پایین برای زیرشبکهٔ مودم از راه vNIC مربوط به VLAN 827 اضافه می‌کند. |
| [`xray.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/xray.ps1) | مسیرها/متریک‌های آداپتور `xray_tun` (یک تونل هم‌زیست روی میزبان) را بازرسی می‌کند. |
| [`do_reboot.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/do_reboot.ps1) ⚠️ | ابتدا untagged بودن را تضمین می‌کند (تا پنل پس از بوت در دسترس باشد) سپس مودم را از راه وب‌پنل ری‌بوت می‌کند. *تنها اقدام تغییردهندهٔ وضعیت مودم؛ عمداً و با حفظ مسیر مدیریت استفاده شده.* |
| ⭐ [`finalize.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/finalize.ps1) | بازگردانی به حالت پایدار + نوشتن اسکریپت «go-live» (بخش ۹٫۰ را ببینید). |

### ۹٫۹ · اولیه‌های تزریق فریم خام (C# / wpcap)

| ابزار | چه می‌کند |
|------|-----------|
| [`poc_send.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/poc_send.ps1) ⭐ | اثبات‌مفهوم فراخوانی C# به `wpcap.dll` از راه P/Invoke (`pcap_open_live` / `pcap_sendpacket` / `pcap_close`) که **یک** فریم خام PADI با تگ 802.1Q می‌فرستد — همان اولیهٔ تزریقی که اسکنر روی آن ساخته شده است. |
| [`poc_verify.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/poc_verify.ps1) ⭐ | یک فریم می‌فرستد **و** تأیید می‌کند که ضبط شده است — کارکرد حلقهٔ تزریق‌وشنود روی `MonTrunk` را سرتاسری اثبات می‌کند. |

### ۹٫۱۰ · کمک‌ابزارهای shell (اجرا روی تونل reverse-SSH)

این کمک‌ابزارهای Bash میزبان ویندوز را از سرور Ubuntu می‌رانند. آن‌ها گواهی‌ها را
از فایل‌های محلی `*.env` **در زمان اجرا** (از راه `awk`) می‌خوانند و هرگز آن‌ها را
hard-code یا چاپ نمی‌کنند.

| ابزار | چه می‌کند |
|------|-----------|
| [`win.sh`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/win.sh) ⭐ | یک فرمان تکی را روی میزبان ویندوز از راه تونل reverse-SSH اجرا می‌کند (`sshpass` + پورت 2222). |
| [`ps.sh`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/ps.sh) ⭐ | یک اسکریپت PowerShell را از **stdin** روی ویندوز اجرا می‌کند و آن را base64 می‌کند (UTF-16LE با `-EncodedCommand`) تا از مشکلات escaping پرهیز شود. |
| [`runfile.sh`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/runfile.sh) ⭐ | یک `.ps1` محلی را با **scp** به میزبان ویندوز می‌فرستد و اجرا می‌کند — مسیر مطمئن برای اسکریپت‌های بلند (برای اسکنر/آنالایزر استفاده شد). |
| [`putcreds.sh`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/putcreds.sh) | فایل drop گواهی PPPoE را روی ویندوز از راه stdin می‌نویسد (هرگز روی خط فرمان). |

---

## ۱۰ · فهرست فرمان‌های تلنت

فهرست‌های فرمانِ فقط‌خواندنی که به [`telnet_run.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/telnet_run.ps1)
(با `-CmdFile`) داده می‌شوند. هدف آن‌ها کنسول مهندسی HG8310M (`SU_WAP>`) است.

| فهرست | هدف / فرمان‌های کلیدی |
|-------|------------------------|
| [`tcmds_read.txt`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/telnet-cmds/tcmds_read.txt) | **خواندن‌های اصلی**: `display version` / `inner version` / `sysinfo` / `sn` / `optic` / `onu info` / `access mode` / `optmode`، `get rogue status`، `display pppoe_em result`، `omcicmd alarm show`، `display pon statistics`، `display wan layer all`، `display startup info`. |
| [`tcmds_omci.txt`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/telnet-cmds/tcmds_omci.txt) | ریختِ کمینهٔ MIB مربوط به OMCI: `omcicmd mib show`. |
| [`tcmds_omci2.txt`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/telnet-cmds/tcmds_omci2.txt) | MIB عمیق‌تر OMCI (`mib show 0/256/266/268/281`)، `show flow/qos`، `pm show`، `display oam l2shell ethvlan`، `display flow`. |
| [`tcmds_flow.txt`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/telnet-cmds/tcmds_flow.txt) | شمارنده‌های flow / port / MAC: `omcicmd show flow 0`، `display port statistics`، `display macaddress`، `display lanmac/wanmac/productmac`، `display onu info`، `display pon statistics`. |
| [`tcmds_gem.txt`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/telnet-cmds/tcmds_gem.txt) | **probeهای تعیین‌کنندهٔ GEM / T-CONT**: `omcicmd show flow/qos all`، `get poncnt upgemport`، `display poncnt gemport upstatistic`، `display poncnt up/dnstatistic`، `display wan layer all`، `display access mode`. *همین‌جا بود که `ERROR 0xfc000105` (نبود GEM دادهٔ upstream) ظاهر شد.* |

---

## ۱۱ · امنیت و حریم خصوصی

این یک مخزن **عمومی** است. پیش از انتشار، **هر راز پوشانده شد** و نبودِ آن از درخت
کاری، blobهای کامیت و remote زنده راستی‌آزمایی شد:

| راز | نحوهٔ برخورد |
|-----|--------------|
| رمز وب‌ادمین | ← `<REDACTED_WEB_PW>` (۳۰ فایل) |
| رمز(های) تلنت | ← `<REDACTED_TELNET_PW*>` |
| سریال GPON | ← `<REDACTED_SN>` / `<REDACTED_SN_SUFFIX>` |
| آدرس MAC میزبان | در زمان اجرا تعیین می‌شود (بخش ۸٫۱) |
| آی‌پی/نام میزبان سرور عمومی | ← `<REDACTED_SERVER_IP>` / `<REDACTED_HOSTNAME>` |
| مسیرهای فایل راز سمت سرور | عمومی‌سازی‌شده |

> **تصحیح بازرسی.** نخستین نسخهٔ عمومی ادعا می‌کرد همهٔ مک‌ها پوشانده شده‌اند، اما
> مکِ واقعیِ میزبان به‌شکل آرایهٔ بایت خام در چهار اسکریپت باقی مانده بود
> (`[byte[]]@(0x..,0x..,...)` در `vlan_scanner.ps1`، `positive_control.ps1`،
> `poc_send.ps1`، `poc_verify.ps1`) و مکِ vNIC مربوط به Hyper-V در پنج فایل دیگر
> دیده می‌شد — چون پاک‌سازی فقط نمادگذاریِ دونقطه‌دار را تطبیق می‌داد. آن مقادیر
> تحت‌اللفظی حذف شده‌اند: مک اکنون در زمان اجرا از آداپتور کشف می‌شود، پس آن ادعای
> پوشاندن سرانجام **دقیق** است. GUID دستگاه Npcap که مخصوص همان ماشین بود نیز به
> همین دلیل حذف شد.

* کمک‌ابزارهای shell گواهی‌ها را **در زمان اجرا** از فایل‌های محلی `*.env` می‌خوانند؛ هیچ چیز hard-code نیست.
* رمزها از متغیرهای محیطی (`FV_MODEM_PW`، `FV_TELNET_CREDS`) می‌آیند و مقدارِ
  نبوده خطا تولید می‌کند — اسکریپت‌ها دیگر نمی‌توانند یک رشتهٔ placeholder را
  به‌عنوان رمز بفرستند و شکستِ ورود را با «پاسخ خالی» اشتباه بگیرند.
* [`.gitignore`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/.gitignore) همهٔ
  `*.env`، فایل‌های drop گواهی (`pc.txt`, `mc*.txt`)، توکن‌ها و ضبط‌های پکت
  (`*.pcapng`) را استثنا می‌کند تا هرگز کامیت نشوند.
* توکن GitHubِ استفاده‌شده برای push **هرگز** در git config ذخیره یا کامیت نمی‌شود — فقط در زمان push در URL ارائه می‌شود.

> این اسکریپت‌ها **ابزارهای تشخیصی برای تجهیزات خودِ مالک** هستند. گواهی‌های پیش‌فرضی
> که به آن‌ها ارجاع می‌دهند، پیش‌فرض‌های به‌طور گسترده مستندشدهٔ سازنده‌اند؛ اینجا صرفاً
> از سرِ بهداشتِ خوب برای یک مخزن عمومی پوشانده شده‌اند.

### ۱۱.۱ · پاس تحلیل ایستا و قابلیت حمل

کل درخت با **PSScriptAnalyzer 1.25.0** به‌همراه یک parse کامل AST برای تمام
اسکریپت‌ها بررسی می‌شود. این پاس مکانیکی بود اما **صحت‌سنجی‌شده، نه فرض‌شده**: هر
بازنویسی با پیمایش **جریان توکن**‌های PowerShell انجام شد (هرگز با regex کور)، بنابراین
واژه‌هایی مثل `Select` داخل کامنت‌ها، رشته‌ها، here-string‌ها، کلیدهای hash و دسترسی به
property به‌طور اثبات‌شده دست‌نخورده ماندند و در پایان همهٔ فایل‌ها بایت‌به‌بایت مقایسه شدند.

| یافته | قبل | بعد | چرا مهم بود |
|---|---|---|---|
| **مجموع یافته‌ها** | **۱۵۰** | **۳۶** | تسویه‌حساب کامل باقیمانده در پایین |
| `PSAvoidUsingComputerNameHardcoded` (خطا) | ۴ | **۰** | IP مودم داخل `Test-Connection`/`Test-NetConnection` هارد‌کد شده بود |
| `PSAvoidUsingCmdletAliases` | ۷۱ ← در واقع **۷۳** | **۰** | `Select`/`Where`/`Sort` در هر host تعریف نشده‌اند؛ نام کامل همیشه هست |
| `PSUseBOMForUnicodeEncodedFile` | ۲۴ | **۰** | بنرهای فارسی زیر Windows PowerShell 5.1 به‌صورت mojibake نمایش داده می‌شدند، چون فایل بدون BOM با code page ANSI خوانده می‌شود |
| `PSUseDeclaredVarsMoreThanAssignments` | ۱۳ | **۰** | دو مورد از این‌ها **باگ واقعی** بودند (پایین) |
| `PSAvoidUsingEmptyCatchBlock` | ۲ | **۰** | خطاهای بلعیده‌شده عمدی‌اند و اکنون مستند شده‌اند |

> **خودِ آنالایزر هم کم‌شماری می‌کند، پس به آن هم اعتماد نشد.** PSScriptAnalyzer
> وقتی روی لینوکس اجرا شود **۷۱** alias گزارش می‌دهد؛ عدد واقعی **۷۳** است.
> `Sort`، `Group`، `cat`، `ls`، `sleep` و مشابه‌ها **فقط** روی هاست‌های
> *ویندوزیِ* PowerShell alias هستند، پس روی لینوکس این قاعده اصلاً نمی‌تواند
> آن‌ها را ببیند (`routes.ps1` و `xray.ps1` هرکدام یک `Sort` را پنهان کرده بودند).
> بنابراین اعداد جدول به‌طور مستقل و با پیمایش جریان توکن AST و تطبیق روی
> `TokenFlags.CommandName` — که مستقل از هاست است — بازمحاسبه شدند و همان عدد
> در جدول آمده است.

دو مورد از یافته‌های «متغیر بی‌استفاده» اصلاً آرایشی نبودند:

* **نتیجهٔ تلاش دوم دور ریخته می‌شد.** در `run_311/312/827/unt.ps1` و `vsweep.ps1`
  یک dial ناموفق تلاش دومی را در `$d2` اجرا می‌کرد، اما گزارش همان `$r1` تلاش
  **اول** را چاپ می‌کرد؛ یعنی یک **تلاش دومِ موفق به‌عنوان شکست گزارش می‌شد**.
  الان `$r1` از نتیجهٔ تلاش دوم بازمحاسبه می‌شود.
* **dial دوم هرگز گزارش نمی‌شد.** `scenarioB2.ps1` عمداً دو بار dial می‌کرد ولی
  فقط `dial1` را چاپ می‌کرد؛ حالا هر دو را چاپ می‌کند.

آدرس مودم دیگر هیچ‌جا هارد‌کد نیست: تمام **۸۷** مورد در **۴۶** فایل الان از طریق
`Get-FvModemIp` (`FV_MODEM_IP`) حل می‌شوند و تنها مقدار پیش‌فرض داخل خودِ
`fvconfig.ps1` باقی مانده است.

**حسابِ ادمین هم دقیقاً همین نقص را داشت، و آن را همین هوکِ تازهٔ کامیت پیدا کرد،
نه خواندنِ کد.** متغیر `FV_MODEM_USER` در §۸.۱ به‌عنوان یک اهرمِ override معرفی
شده بود، اما فقط ۳ اسکریپت از ۳۳ اسکریپت واقعاً `Get-FvModemUser` را صدا می‌زدند؛
۳۰ تای دیگر عبارتِ ثابتِ `UserName=telecomadmin` را POST می‌کردند، یعنی
export کردنِ آن متغیر **هیچ اثری نداشت** — یک no-opِ بی‌صدا، از همان جنسِ باگِ
IP مودم. الان تمام **۲۷** بدنهٔ لاگین از `$(Get-FvModemUser)` استفاده می‌کنند.
پیش از تغییر، راستی‌آزمایی شد که هر ۳۰ فایل از قبل `fvconfig.ps1` را dot-source
می‌کنند، و سپس override به‌صورت سرتاسری تأیید شد
(پیش‌فرض → `root` → `admin@isp` → پیش‌فرض).

> **یک تلهٔ ارزشمند برای ثبت.** نام متغیرها در PowerShell **حساس به بزرگی/کوچکی
> حروف نیست**، پس `$modemIp` و `$ModemIP` **یک متغیر واحد**اند. افزودن سادهٔ
> `$modemIp = Get-FvModemIp` به اسکریپت‌های telnet، مقداری را که کاربر با
> `-ModemIP` پاس داده بود **بی‌صدا بازنویسی می‌کرد**. آن اسکریپت‌ها الان از
> `if (-not $ModemIP) { $ModemIP = Get-FvModemIp }` استفاده می‌کنند و ترتیب اولویت
> (آرگومان صریح → `FV_MODEM_IP` → پیش‌فرض) با تست پوشش داده شده است.

#### آن ۳۶ یافته‌ای که باقی مانده‌اند — و دلیل ماندن هرکدام

این‌ها **صف کار عقب‌افتاده نیستند**. هر مورد در محل فراخوانی‌اش خوانده شد و
عامدانه سرِ جایش ماند، چون «اصلاح» مکانیکی‌اش کد را بدتر می‌کرد.

| قاعده | باقی | کجا | چرا می‌ماند |
|---|---|---|---|
| `PSAvoidUsingPositionalParameters` | ۲۱ | همه در `fvselftest.ps1` | تمام موارد، فراخوانی `Assert-Equal` است؛ یک **هِلپرِ تستِ محلی با سه پارامتر** که در همان فایل تعریف شده (`-Name -Actual -Expected`) — نه یک cmdlet. شکل `Assert-Equal 'PADI' (Count-Filter …) 1` خواناست؛ نام‌بردن هر سه، خودِ assertionها را زیر نویز گم می‌کرد. |
| `PSUseShouldProcessForStateChangingFunctions` | ۵ | `New-TestFrame`، `New-PADI` ×۳، `New-PPPoEDisc` | این قاعده روی **فعل** فعال می‌شود، نه روی رفتار. این‌ها **توابع خالص**اند: بایت‌ها را در یک `MemoryStream` می‌نویسند و `byte[]` برمی‌گردانند. هیچ فایل، رجیستری، سرویس یا NIC‌ای را دست نمی‌زنند، پس `-WhatIf` بی‌معنا بود. (توابعی که واقعاً وضعیت را تغییر می‌دهند — reboot و تنظیم VLAN — از قبل `ShouldProcess` دارند؛ §۸.۱.) |
| `PSAvoidGlobalVars` | ۴ | `$global:base`، `$global:HWS` (`hwlib.ps1`)، `$global:S` (`read_reset_page.ps1`) | استفادهٔ بین‌اسکوپی **خودِ قابلیت است**. `hwlib.ps1` از پنج probe به‌صورت dot-source استفاده می‌شود که باید یک نشستِ احرازهویت‌شدهٔ مودم را مشترک داشته باشند؛ `$global:S` هم عامدانه نشستِ لاگین‌شده را برای ادامهٔ کارِ تعاملی در شلِ کاربر باقی می‌گذارد. تبدیل به `$script:` قرارداد dot-source را می‌شکست. |
| `PSUseApprovedVerbs` | ۴ | `HW-Connect`، `HW-Get`، `HW-Try`، `Count-Filter` | تغییر نام یک **breaking change** در API منتشرشده است: هِلپرهای `HW-*` در §۱۰ همین فایل مستندند و از شش اسکریپت فراخوانی می‌شوند. `Count-Filter` هم یک تک‌خطیِ خصوصی داخل self-test است. هیچ فعل مصوبی مفهوم «GETِ احرازهویت‌شدهٔ وبِ هوآوی» را نمی‌رساند. |
| `PSUseSingularNouns` | ۲ | `Convert-FvMacToBytes`، `Get-FvSrcMacBytes` | جمع بودن **از نظر واقعیت درست است** — هر دو یک `byte[]` شش‌عضوی برمی‌گردانند و مفردِ `…ToByte` خواننده را فعالانه به اشتباه می‌انداخت که انتظار یک بایت داشته باشد. تغییر نام هم چهار محل فراخوانی را می‌شکست. |

خلاصه: هر ۴ خطا و هر یافته‌ای که نشانهٔ نقصِ **واقعی** بود اصلاح شد؛ آنچه مانده
۳۶ نظرِ سلیقه‌ای است که با درستیِ کد یا با یک interface مستند در تضادند، و به‌جای
دست‌کاریِ بی‌صدا، همین‌جا ثبت شده‌اند.

### ۱۱.۲ · نگهبانِ زمانِ کامیت برای جلوگیری از لو رفتنِ دوبارهٔ مقادیر واقعی

یک‌بار پاک کردنِ مقادیر لو‌رفته کافی نیست — هیچ چیزی جلوی بازگشتشان را
نمی‌گرفت. فایل [`.githooks/pre-commit`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/.githooks/pre-commit)
**فقط محتوای stage‌شده** را اسکن می‌کند و اگر مقداری واقعی برگشته باشد، کامیت را
رد می‌کند. فعال‌سازی، یک‌بار در هر clone:

```bash
git config core.hooksPath .githooks
```

این هوک جلوی IP هارد‌کدشدهٔ مودم، GUID آداپتور Npcap، هر GUID خام، پسوردِ ثابت،
MAC واقعی، عبارتِ ثابتِ `telecomadmin`، حسابِ مشترکِ PPPoE به‌صورت inline و هر
فایل `*.env` را می‌گیرد. در عوض عامدانه **اجازه می‌دهد**: واسطه‌های `Get-Fv*`،
تنها مقدار پیش‌فرضِ داخل `fvconfig.ps1`، جانگهدارهای مستندسازی
(`aa:bb:cc:dd:ee:ff`، `02:00:00:00:00:01`، `ff:ff:ff:ff:ff:ff`)،
زیرعبارت‌های `$(Get-FvModemUser)` و کامنت‌های توضیحی. فایل‌های Markdown **فقط**
از دو قاعدهٔ «کدام آدرس/حساب نام برده شده» مستثنا هستند — این گزارش دربارهٔ همین
تجهیزات است، پس متن می‌تواند آن‌ها را نام ببرد — اما GUID و MAC و پسورد در
Markdown هم همچنان مسدود می‌شوند.

این هوک یک کنترلِ امنیتی است، پس مثل یک کنترلِ امنیتی **تست** شد، نه آنکه فرض شود
کار می‌کند: **۱۳ ورودیِ خرابکارانه همه گرفته شدند و ۹ ورودیِ مشروع همه رد شدند،
با صفر false positive.** از همین راه دو نقصِ واقعی در خودِ هوک پیدا و اصلاح شد —
`grep -n` به هر خط پیشوندِ `<شمارهٔ خط>:` می‌چسباند که به‌طور بی‌صدا allow-listِ
`^\s*#` را بی‌اثر می‌کرد، و هوک تا زمانی که `.githooks/` مستثنا نشد، جدولِ الگوهای
خودش را هم به‌عنوان نشتی علامت می‌زد.

> `--no-verify` هوک را دور می‌زند. این برای یک جانگهدارِ جدیدِ واقعی عمدی است، اما
> یعنی این هوک یک **تورِ ایمنی است، نه یک مرز**: حفاظتِ اصلی این است که هیچ
> اسکریپتی دیگر به مقدارِ واقعی نیاز ندارد.

---

## ۱۲ · وضعیت و کارهای باقی‌مانده

| جنبه | نتیجه |
|------|-------|
| **نتیجهٔ VLAN** | همهٔ ۴۰۹۴ VLAN جاروب شد → **۰ PADO** (با یک کنترل مثبت راستی‌آزمایی شد). |
| **نتیجهٔ PPPoE** | همچنان ناموفق — مسدود در **بالادست در لایهٔ PON**. |
| **نتیجهٔ اینترنت** | از سمت مشتری به‌تنهایی دست‌یافتنی نیست. |
| **علت ریشه‌ای** | **کاستی پیکربندی سرویس داده در سمت OLT** (نبود GEM بالادست). |
| **فریم‌ور** | این کلاس از خرابی را نمی‌تواند حل کند (سرویس توسط OLT از راه OMCI push می‌شود). |

### کارهای باقی‌مانده / گام‌های بعدی

- [ ] **اقدام ISP:** تخصیص سرویس دادهٔ GEM/T-CONT/VLAN/bridge برای این مودم (بخش [§۷](#۷--اپراتور-isp-چه-باید-بکند) را ببینید).
- [ ] **پشتیبان کامل پیکربندی** مودم *پیش از* هر تغییر آینده (ابزار آماده است: [`modem_config_backup.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/modem_config_backup.ps1)).
- [ ] **ارتقای فریم‌ور** برای پایداری — *با این هشدار صادقانه که سرویس گم‌شدهٔ بالادست را نخواهد ساخت*.
- [ ] **راه‌اندازی (go-live):** به‌محض تخصیص سرویس توسط ISP، اسکریپتی را که [`finalize.ps1`](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/tools/finalize.ps1) تولید می‌کند اجرا کنید تا VLAN 827 دوباره تگ‌گذاری و اتصال برقرار شود.

---

## ۱۳ · پرسش‌های متداول PPPoE / GPON

<details>
<summary><strong>چه چیزی باعث خطای ۶۵۱ در PPPoE روی اتصال فیبر (GPON) می‌شود؟</strong></summary>

خطای **۶۵۱** ویندوز یعنی کلاینت PPPoE یک `PADI` (بستهٔ آغاز کشف PPPoE) را
منتشر کرده اما **هیچ پاسخ `PADO`ای دریافت نکرده**. این یک *نشانه* است، نه علت.
علت واقعی جایی در این زنجیره است:

1. **تگ VLAN اشتباه یا نبود آن** — اپراتور فریم تگ‌دار می‌خواهد و شما بی‌تگ می‌فرستید (یا برعکس). با [`vlan_scanner.ps1`](tools/vlan_scanner.ps1) جاروب کنید.
2. **کور بودن مسیر ضبط پکت** — شما در واقع `PADO` می‌گیرید ولی آنالایزر یا فیلترتان آن را نمی‌بیند. همیشه نخست [`fvselftest.ps1`](tools/fvselftest.ps1) را اجرا کنید.
3. **کارت شبکهٔ اشتباه** — فریم‌ها از کارتی خارج می‌شوند که روی آن ضبط نمی‌کنید. از [`whichnic.ps1`](tools/whichnic.ps1) استفاده کنید.
4. **نبود مسیر داده در لایهٔ PON** — مودم ثبت شده اما **هیچ پورت GEM / T-CONT سرویس داده** ندارد، پس `PADI` پیش از رسیدن به BRAS دور ریخته می‌شود. **این علت در مورد همین مخزن بود** — بخش [§۶](#۶--علت-ریشه‌ای-راستی‌آزمایی‌شده-نه-حدسی) را ببینید.
5. **اشتباه بودن واقعیِ نام کاربری/رمز** — اما توجه کنید این حالت خرابی *دیگری* می‌سازد: `PADO`/`PADS` را می‌گیرید و بعد در احراز هویت PPP شکست می‌خورید، که معمولاً خطای **۶۹۱** است، نه ۶۵۱.

</details>

<details>
<summary><strong>مودم من در وضعیت O5 با توان نوری خوب است، پس چرا اینترنت ندارم؟</strong></summary>

**`O5` تنها اثبات می‌کند مودم فرایند ranging در PLOAM را کامل کرده و در لایهٔ
*انتقال* عملیاتی است.** این هیچ چیزی دربارهٔ تخصیص یافتن یک *سرویس* نمی‌گوید.

برای جریان یافتن ترافیک، OLT باید علاوه بر آن، از طریق **OMCI** این‌ها را بفرستد:

- یک **T-CONT** (تخصیص پهنای باند بالادست)،
- یک **پورت GEM** که برای دادهٔ کاربر به آن T-CONT نگاشت شده باشد،
- یک **VLAN سرویس** و یک **bridge/mapper** که GEM را به پورت UNI متصل کند.

اگر اپراتور مودم شما را ثبت کرده باشد (و `O5` و یک ONU-ID گرفته باشید) اما نیمهٔ
*سرویس داده* را هرگز کامل نکرده باشد، دقیقاً همین امضا را می‌بینید: نور کامل،
وضعیت PON سالم، **و صفر ترافیک**. بخش‌های [§۵](#۵--یافته‌های-کلیدی) و [§۶](#۶--علت-ریشه‌ای-راستی‌آزمایی‌شده-نه-حدسی) را ببینید.

</details>

<details>
<summary><strong>چطور بفهمم ISP من برای PPPoE از چه شناسهٔ VLANای استفاده می‌کند؟</strong></summary>

آن را تجربی جاروب کنید. این جعبه‌ابزار یک `PADI` تگ‌دار روی **همهٔ** شناسه‌های VLAN
از **۱ تا ۴۰۹۴** می‌فرستد و منتظر `PADO` می‌ماند:

```powershell
pwsh -File tools/fvselftest.ps1     # ۱. اثبات کنید آنالایزر کور نیست
pwsh -File tools/vlan_scanner.ps1   # ۲. جاروب ۱ تا ۴۰۹۴
```

هر پروب یک تگ **Host-Uniq** با قالب `"VL" + <بایت بالای vlan> + <بایت پایین vlan>`
می‌زند (برای VLAN 827 می‌شود `564c033b`)، پس `PADO`ی بازگشتی **دقیقاً** می‌گوید کدام
VLAN پاسخ داده — حتی اگر چند پاسخ خارج از ترتیب برسند.

⚠️ **یک جاروب خالی تنها وقتی معنا دارد که کنترل مثبت شما پاس شده باشد.** به همین
دلیل است که self-test وجود دارد و باید نخست اجرا شود.

</details>

<details>
<summary><strong>آیا ارتقای فریم‌ور مودم می‌تواند این را حل کند؟</strong></summary>

**نه** — برای این دسته از خرابی، نه. پورت GEM / T-CONT / VLAN سرویسِ گم‌شده
**توسط OLT و از طریق OMCI به مودم فرستاده می‌شود**. این وضعیتِ پیکربندیِ سمت
اپراتور است، نه فریم‌ورِ سمت مودم. فلش دوباره، ریست فکتوری، یا حتی تعویض مودم
نمی‌تواند سرویسی را بسازد که OLT هرگز تخصیص نداده است.

</details>

<details>
<summary><strong>آیا این فقط برای Huawei HG8310M کاربرد دارد؟</strong></summary>

نه. **لایه‌های PPPoE Discovery و 802.1Q مستقل از سازنده‌اند** — جاروب VLAN،
سازندهٔ فریم و آنالایزر با هر Access Concentrator ای کار می‌کنند.

فقط ابزارهای **خواندن وضعیت دستگاه** (نقاط انتهایی HTTP و کنسول مهندسی تلنت)
مخصوص Huawei هستند و روی یک **HG8310M** توسعه یافته‌اند. سایر مودم‌های نوری
Huawei (HG8010، HG8240، HG8245، HG8145) معمولاً نقاط مشابهی دارند، اما این
موضوع **اینجا راستی‌آزمایی نشده** — آن را آزمایش‌نشده در نظر بگیرید.

</details>

<details>
<summary><strong>آیا این ابزارها مودم من یا تجهیزات ISP را تغییر می‌دهند یا آسیب می‌زنند؟</strong></summary>

ابزارهای عیب‌یابی **فقط-خواندنی** هستند: فریم‌های استاندارد PPPoE Discovery
می‌فرستند و وضعیت را از HTTP/تلنت می‌خوانند. آن‌ها **OLT را بازتخصیص نمی‌کنند**.

دو ابزار *واقعاً* وضعیت دستگاه را تغییر می‌دهند و نامشان همین را می‌گوید —
`do_reboot.ps1` و مسیرهای پشتیبان‌گیری/بازگردانی پیکربندی. پیش از اجرای چنین
اسکریپتی آن را مرور کنید و نخست [`SECURITY.md`](SECURITY.md) را بخوانید.

⚠️ **فقط روی خطی اجرا کنید که مالک یا مدیر آن هستید.**

</details>

<details>
<summary><strong>گواهی‌ها کجا نگه‌داری می‌شوند؟ آیا چیز محرمانه‌ای کامیت شده است؟</strong></summary>

هیچ چیز محرمانه‌ای کامیت نشده، و این طراحیِ عمدی است:

- هر مقدار حساس از یک **متغیر محیطی `FV_*`** و از طریق [`tools/fvconfig.ps1`](tools/fvconfig.ps1) خوانده می‌شود.
- تابع `Get-FvModemPassword` به‌جای بازگشت به یک مقدار پیش‌فرض، **خطا می‌دهد (throw)**.
- یک **[نگهبان pre-commit](.githooks/pre-commit)** هر کامیتی را که شامل آی‌پی مودم، GUID کارت شبکه، MAC واقعی، نام حساب به‌صورت لفظی، گواهی PPPoE درون‌خطی، یا فایل `*.env` باشد مسدود می‌کند.
- همه چیز در مستندات با `<REDACTED_*>` پوشانده شده است.

بخش [§۱۱ · امنیت و حریم خصوصی](#۱۱--امنیت-و-حریم-خصوصی) و [`SECURITY.md`](SECURITY.md) را ببینید.

</details>

---

## ۱۴ · واژه‌نامه

| اصطلاح | معنا |
|--------|------|
| **PPPoE** | پروتکل نقطه‌به‌نقطه روی اترنت — روشی شبیه دایال‌آپ که بیشتر اپراتورهای DSL/فیبر برای احراز هویت مشترک به‌کار می‌برند. |
| **PADI / PADO / PADR / PADS / PADT** | پنج نوع بستهٔ کشف PPPoE (کدهای `0x09`، `0x07`، `0x19`، `0x65`، `0xa7`). کلاینت `PADI` منتشر می‌کند؛ سرور باید `PADO` پاسخ دهد. |
| **خطای ۶۵۱** | خطای دایال‌آپ ویندوز به‌معنای «مودم خطا گزارش کرد» — در عمل یعنی **هیچ `PADO`ای دریافت نشد**. |
| **802.1Q / تگ VLAN** | یک سرآیند ۴ بایتی اترنت (TPID `0x8100`) که یک شناسهٔ ۱۲ بیتی VLAN (۱ تا ۴۰۹۴) را حمل می‌کند. بسیاری از اپراتورها شناسهٔ مشخصی می‌خواهند. |
| **GPON** | شبکهٔ نوری غیرفعال گیگابیتی — فناوری دسترسی فیبر (استاندارد ITU-T G.984). |
| **ONT / ONU** | پایانه/واحد شبکهٔ نوری — همان مودم فیبر در محل مشترک. |
| **OLT** | پایانهٔ خط نوری — دستگاه سمت اپراتور که همهٔ ONUهای یک PON را کنترل می‌کند. |
| **وضعیت PLOAM از O1 تا O5** | ماشین وضعیت فعال‌سازی ONU. **`O5` = عملیاتی**، یعنی ranged و در حال کار — اما *لزوماً نه* دارای سرویس داده. |
| **OMCI** | واسط مدیریت و کنترل ONU — پروتکلی که **OLT** با آن ONU را پیکربندی می‌کند. پیکربندی سرویس همیشه از بالا *فرستاده* می‌شود، نه محلی. |
| **پورت GEM** | پورت روش کپسوله‌سازی GPON — یک کانال منطقی که ترافیک کاربر را حمل می‌کند. **بدون پورت GEM ⇒ بدون مسیر داده.** |
| **T-CONT** | ظرف انتقال — تخصیص پهنای باند بالادست که ONU برای فرستادن به آن نیاز دارد. |
| **BRAS / BNG** | سرور دسترسی راه دور پهن‌باند — دستگاهی که واقعاً PPPoE را پایان می‌دهد و `PADO` پاسخ می‌دهد. |
| **Npcap** | درایور ضبط پکت ویندوز که برای فرستادن/گرفتن فریم خام به‌کار می‌رود. |
| **Host-Uniq** | تگی در PPPoE که سرور آن را بازمی‌گرداند؛ این جعبه‌ابزار شناسهٔ VLAN پروب‌شده را در آن کدگذاری می‌کند تا پاسخ‌ها را تطبیق دهد. |

---

## ۱۵ · مشارکت، مجوز و ارجاع

| | |
|---|---|
| 🤝 **مشارکت** | [`CONTRIBUTING.md`](CONTRIBUTING.md) را ببینید. قاعده این است: *ادعا باید اثبات‌پذیر باشد، نه محتمل* — یک ضبط پکت یا خروجی CLI بیاورید. |
| 🐛 **گزارش باگ / درخواست کمک** | از [قالب‌های issue](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/issues/new/choose) استفاده کنید. **نخست همهٔ اطلاعات محرمانه را بپوشانید.** |
| 🔒 **امنیت** | [`SECURITY.md`](SECURITY.md) را ببینید. لطفاً آسیب‌پذیری‌ها را **خصوصی** گزارش کنید. |
| 📜 **مجوز** | [MIT](LICENSE) — استفاده، تغییر و توزیع آزاد است. |
| 🤗 **منشور رفتار** | [`CODE_OF_CONDUCT.md`](CODE_OF_CONDUCT.md) |
| 📚 **ارجاع علمی** | فراداده‌های ماشین‌خوان در [`CITATION.cff`](CITATION.cff). گیت‌هاب از آن دکمهٔ «Cite this repository» می‌سازد. |

### اگر این کار وقت شما را ذخیره کرد

اگر این جعبه‌ابزار یا این مطالعهٔ موردی به عیب‌یابی خط خودتان کمک کرد، لطفاً
**⭐ به مخزن ستاره بدهید** — این کار به دیگرانی که روی خطای ۶۵۱ گیر کرده‌اند
کمک می‌کند آن را پیدا کنند.

**کلیدواژه‌ها:** PPPoE، خطای ۶۵۱، نبود PADO، PADI، کشف PPPoE، GPON، PON،
ONU، ONT، OLT، OMCI، پورت GEM، T-CONT، 802.1Q، تگ‌گذاری VLAN، اسکنر VLAN،
جاروب VLAN، عیب‌یابی فیبر نوری، تخصیص سرویس ISP، Huawei HG8310M، Npcap،
tshark، Wireshark، تحلیل پکت، شبکه با PowerShell، عیب‌یابی شبکه.

---

<div align="center">

*ساخته‌شده با روش‌شناسی از پایین‌به‌بالا و شاهدمحور — بدون حدس، هر ادعا با یک فریم ضبط‌شده یا خروجی CLI دستگاه پشتیبانی می‌شود.*

**[⬆ بازگشت به بالا](#عیب‌یابی-pppoe-و-vlan-و-gpon--رفع-خطای-651-روی-فیبر-نوری)**

</div>
