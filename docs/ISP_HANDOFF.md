# ISP / OLT Provisioning Hand-off · سند تحویل به اپراتور (ISP)

> **Bilingual document — English first, فارسی در ادامه.**
> A single-page, evidence-backed request to the fiber operator (ISP) to complete
> the **OLT-side data-service provisioning** for an ONU that is already registered
> but has **no upstream data path**.
>
> **این یک سند دوزبانه است:** ابتدا انگلیسی (برای ارائه مستقیم به اپراتور) و سپس
> نسخه فارسی. تمام اطلاعات حساس (سریال، مک، رمز، آی‌پی، نام میزبان) در این مخزن
> **پوشانده (masked)** شده است.

Related documents · اسناد مرتبط:
[English README](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/README.md) ·
[README فارسی](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/README.fa.md) ·
[Full investigation log](https://github.com/0xRadikal/pppoe-vlan-gpon-diagnostics/blob/main/docs/SESSION_LOG.md)

---

# 🇬🇧 English — Provisioning Request to the ISP

## 1 · One-sentence summary

The ONU is **optically synced and fully GPON-registered (state `O5`, `ONU-ID 43`)**,
but the OLT has **not provisioned a data-service GEM port / T-CONT / service-VLAN /
bridge (line-profile) via OMCI** for it — so **no user data can travel upstream**,
`PPPoE` never completes (**Windows error 651 / no `PADO`**), and the line has been
down for **~8 months**. **Please add / repair the data service for this ONU on the OLT.**

## 2 · What is already proven working (please do NOT change)

| Item | Measured value | Meaning |
|------|----------------|---------|
| Optical link | `LinkStatus = ok` | Fiber path is good |
| Rx optical power | **≈ −24.2 dBm** | Within normal GPON range |
| Tx optical power | **≈ +2.3 dBm** | Within normal GPON range |
| Access mode | `gpon` | Correct |
| Rogue-ONU status | `off` | ONU is not rogue-blocked |
| PLOAM registration | `O1 → O2 → O3 → O4 → O5` | Ranging + SN authentication **succeeded** |
| Registration state | `display onu info` → `onuid:43  reg status:O5` | **OLT already accepted the SN and assigned ONU-ID 43** |
| PLOAM errors | `Rx ploam wrong = 0`, `Rx ploam drop = 0` | PLOAM channel is clean |

➡️ **The SN / PLOAM authentication is NOT the problem. Please do not re-register or
change the SN** — it is already accepted by the OLT.

## 3 · The defect — no upstream data service

Measured over the ONU's own GPON engineering counters (telnet engineer shell):

| Command | Result | Interpretation |
|---------|--------|----------------|
| `display pon statistics` (two snapshots ~15 s apart) | **Rx gem `1355511 → 1370685` (+~15 000)**; **Tx gem `262 → 262` (frozen)** | Downstream broadcast/flood **arrives**; nothing is sent **upstream** except OMCI management |
| `display pon statistics` | **`Tx octets = 0`**, `Tx unicast = 0`, `Tx packets = 0` | Over the whole uptime the ONU has sent **zero** user bytes upstream |
| `display poncnt gemport upstatistic` | **`ERROR 0xfc000105`** | **No upstream data GEM port exists** on this ONU |
| `display poncnt upstatistic` / `dnstatistic` | *(empty)* | No per-GEM data flows are configured |
| `display wan layer all` | *(empty)* | Pure bridge (expected for this unit) |
| `display macaddress` | Customer PC MAC learned on `Port 1 / VLAN 1` | The **LAN → ONT bridge path is healthy**; the break is strictly **ONT → OLT** |

**The single most decisive number:** `Tx octets = 0`. The ONU has an OMCI
management channel (that is how it registered), but **no data GEM port** bound to a
T-CONT, so the customer's `PADI` has **no upstream pipe to travel through** and is
dropped **at the PON layer**, before it can reach the BRAS.

## 4 · Client-side elimination (so you can rule us out)

We proved the problem is **not** on the customer side, with packet-level evidence:

- A **full VLAN 1–4094 sweep** was performed — one 802.1Q-tagged `PADI` per VLAN.
  **Result: `0 PADO` / `0 PADS` on all 4094 VLANs.** So it is **not** a "wrong VLAN"
  problem — **no** VLAN answers.
- The capture analyzer was validated with a **positive control** (synthetic
  `PADO`/`PADS` injected and correctly detected: `PADO = 6 / PADS = 6`), so the
  "zero replies" result is **trustworthy**, not a blind/false negative.
- Our outgoing `PADI` frames were confirmed **well-formed** (`eth.type = 0x8100`,
  `vlan.etype = 0x8863`) before concluding "no reply".

## 5 · Exactly what we request from the OLT

Please provision (or repair) the **data service** for `ONU-ID 43` on the OLT, i.e.:

1. **A GEM port** for user data, bound to a **T-CONT** (upstream bandwidth allocation).
2. **The correct service VLAN** for this subscriber's PPPoE service.
3. **A bridge / line-profile mapping** (service-profile + line-profile) so that
   PPPoE Discovery/Session frames — EtherType **`0x8863`** (discovery) and
   **`0x8864`** (session) — are carried **upstream** to the BRAS.

After provisioning, the ONU's `Tx octets` / `Tx unicast` counters should start
incrementing, `display poncnt gemport upstatistic` should return data instead of
`ERROR 0xfc000105`, and the customer's PPPoE dial should receive a `PADO` and complete.

## 6 · Reference identifiers (masked in this public repo)

| Field | Value (masked here) |
|-------|---------------------|
| ONU-ID | `43` |
| Registration state | `O5` (operational) |
| GPON SN | `<REDACTED_SN>` *(provide the real SN privately)* |
| ONT model | Huawei HG8310M (pure bridge) |
| Service | Residential PPPoE (VLAN 827 configured on the customer side) |

> **Note on VLAN 827:** the customer side is currently configured for VLAN 827, but
> since the sweep proved *no* VLAN gets a reply, the operative VLAN is whatever the
> service-profile on the OLT specifies. Please provision the VLAN that matches this
> subscriber's PPPoE service; the customer side will be re-tagged to match.

## 7 · Why a modem firmware upgrade will not fix this

The missing element — the GEM port / T-CONT / service-VLAN / bridge profile — is
**pushed by the OLT to the ONU via OMCI after registration**. No ONT firmware
version can *synthesise* an upstream data service that the OLT has not provisioned.
A firmware upgrade may help stability, but it **cannot** substitute for the
OLT-side service configuration. This is therefore an **operator-side task**.

---

# 🇮🇷 فارسی — درخواست پیکربندی سرویس از اپراتور (ISP)

> این سند برای ارائه‌ی مستقیم به اپراتور فیبر نوری تهیه شده است. تمام ادعاها بر پایه‌ی
> **شواهد سطح‌پکت و شمارنده‌های مهندسی خودِ دستگاه** است؛ هیچ حدس یا فرضی در کار نیست.

## ۱ · خلاصه در یک جمله

مودم (ONU) از نظر نوری کاملاً **سینک شده و در شبکه‌ی GPON به‌طور کامل ثبت شده است
(وضعیت `O5`، شناسه‌ی `ONU-ID 43`)**، اما OLT برای این مودم یک **سرویس داده‌ی معتبر
(GEM port + T-CONT + VLAN سرویس + bridge/line-profile) از طریق OMCI تخصیص نداده است**؛
به همین دلیل **هیچ داده‌ای نمی‌تواند به سمت بالا (upstream) ارسال شود**، اتصال `PPPoE`
هرگز کامل نمی‌شود (**خطای ۶۵۱ ویندوز / نبود `PADO`**) و خط حدود **۸ ماه** قطع بوده است.
👈 **لطفاً سرویس داده‌ی این مودم را روی OLT ایجاد یا اصلاح کنید.**

## ۲ · آنچه قطعاً سالم است (لطفاً تغییر ندهید)

| مورد | مقدار اندازه‌گیری‌شده | معنا |
|------|----------------------|------|
| لینک نوری | `LinkStatus = ok` | مسیر فیبر سالم است |
| توان نوری دریافتی (Rx) | **حدود −۲۴٫۲ dBm** | در محدوده‌ی نرمال GPON |
| توان نوری ارسالی (Tx) | **حدود +۲٫۳ dBm** | در محدوده‌ی نرمال GPON |
| حالت دسترسی | `gpon` | صحیح |
| وضعیت Rogue | `off` | مودم مسدود (rogue) نیست |
| ثبت PLOAM | `O1 → O2 → O3 → O4 → O5` | فرآیند ranging و احراز هویت سریال **موفق** بوده |
| وضعیت ثبت | `display onu info` → `onuid:43  reg status:O5` | **OLT سریال را پذیرفته و شناسه‌ی ۴۳ را تخصیص داده است** |
| خطاهای PLOAM | `Rx ploam wrong = 0`، `Rx ploam drop = 0` | کانال PLOAM تمیز است |

➡️ **مشکل از سریال یا احراز هویت PLOAM نیست. لطفاً سریال را دوباره ثبت یا تغییر
ندهید** — سریال هم‌اکنون توسط OLT پذیرفته شده است.

## ۳ · ایراد اصلی — نبود سرویس داده‌ی upstream

بر اساس شمارنده‌های مهندسی GPON خودِ مودم (از طریق کنسول تلنت مهندسی):

| فرمان | نتیجه | تفسیر |
|-------|-------|-------|
| `display pon statistics` (دو نمونه با فاصله‌ی ~۱۵ ثانیه) | **Rx gem از `1355511` به `1370685` (+حدود ۱۵٬۰۰۰)**؛ **Tx gem از `262` به `262` (ثابت / بدون تغییر)** | ترافیک downstream (flood) **می‌رسد**؛ اما به‌جز مدیریت OMCI هیچ چیز به سمت بالا **ارسال نمی‌شود** |
| `display pon statistics` | **`Tx octets = 0`**، `Tx unicast = 0`، `Tx packets = 0` | در کل مدت روشن‌بودن، مودم **صفر بایت** داده‌ی کاربر به بالا فرستاده است |
| `display poncnt gemport upstatistic` | **`ERROR 0xfc000105`** | **هیچ GEM port داده‌ای در upstream وجود ندارد** |
| `display poncnt upstatistic` / `dnstatistic` | *(خالی)* | هیچ جریان داده‌ای per-GEM تعریف نشده است |
| `display wan layer all` | *(خالی)* | حالت bridge خالص (برای این مودم طبیعی است) |
| `display macaddress` | مک PC مشتری روی `Port 1 / VLAN 1` یاد گرفته شده | **مسیر LAN → مودم سالم است**؛ گسست دقیقاً در مسیر **مودم → OLT** است |

**تعیین‌کننده‌ترین عدد:** `Tx octets = 0`. مودم یک کانال مدیریتی OMCI دارد (که با
همان ثبت شده)، اما **هیچ GEM port داده‌ای** متصل به یک T-CONT ندارد؛ بنابراین بسته‌ی
`PADI` مشتری **هیچ مسیر upstream برای عبور ندارد** و در **لایه‌ی PON** — پیش از رسیدن
به BRAS — دور ریخته می‌شود.

## ۴ · حذف سمت مشتری (تا مطمئن شوید ایراد از ما نیست)

با شواهد سطح‌پکت اثبات کردیم که مشکل **از سمت مشتری نیست**:

- یک **جاروب کامل روی VLANهای ۱ تا ۴۰۹۴** انجام شد — به‌ازای هر VLAN یک `PADI`
  با تگ 802.1Q ارسال شد. **نتیجه: `0 PADO` / `0 PADS` روی هر ۴۰۹۴ VLAN.**
  پس مشکل «VLAN اشتباه» **نیست** — **هیچ** VLAN پاسخ نمی‌دهد.
- درستی آنالایزر با **کنترل مثبت (positive control)** اثبات شد (تزریق مصنوعی
  `PADO`/`PADS` و تشخیص صحیح آن‌ها: `PADO = 6 / PADS = 6`)؛ بنابراین نتیجه‌ی
  «صفر پاسخ» **قابل‌اعتماد** است و یک منفیِ کاذب (کور بودن ابزار) نیست.
- درست‌ساخت بودن (well-formed) بسته‌های `PADI` خروجی هم تأیید شد
  (`eth.type = 0x8100`، `vlan.etype = 0x8863`) پیش از نتیجه‌گیری «پاسخی نیست».

## ۵ · دقیقاً چه چیزی از OLT درخواست می‌کنیم

لطفاً برای `ONU-ID 43` روی OLT سرویس **داده** را ایجاد (یا اصلاح) کنید، یعنی:

1. **یک GEM port** برای داده‌ی کاربر، متصل به یک **T-CONT** (تخصیص پهنای‌باند upstream).
2. **VLAN سرویس صحیح** برای سرویس PPPoE این مشترک.
3. **یک نگاشت bridge / line-profile** (service-profile + line-profile) به‌گونه‌ای که
   فریم‌های PPPoE — با EtherType **`0x8863`** (کشف) و **`0x8864`** (نشست) — به سمت
   **بالا** و به BRAS حمل شوند.

پس از پیکربندی، شمارنده‌های `Tx octets` / `Tx unicast` مودم باید شروع به افزایش کنند،
فرمان `display poncnt gemport upstatistic` باید به‌جای `ERROR 0xfc000105` داده برگرداند،
و اتصال PPPoE مشتری باید یک `PADO` دریافت کند و کامل شود.

## ۶ · شناسه‌های مرجع (در این مخزن عمومی پوشانده شده‌اند)

| فیلد | مقدار (اینجا پوشانده‌شده) |
|------|---------------------------|
| ONU-ID | `43` |
| وضعیت ثبت | `O5` (عملیاتی) |
| سریال GPON | `<REDACTED_SN>` *(سریال واقعی به‌صورت خصوصی ارائه می‌شود)* |
| مدل مودم | Huawei HG8310M (bridge خالص) |
| سرویس | PPPoE خانگی (VLAN 827 سمت مشتری پیکربندی شده) |

> **درباره‌ی VLAN 827:** سمت مشتری در حال حاضر روی VLAN 827 تنظیم شده است، اما چون
> جاروب اثبات کرد **هیچ** VLANای پاسخ نمی‌دهد، VLAN عملیاتی همان است که service-profile
> روی OLT مشخص می‌کند. لطفاً VLANای را تخصیص دهید که با سرویس PPPoE این مشترک هم‌خوان
> باشد؛ سمت مشتری متناسب با آن دوباره تگ‌گذاری خواهد شد.

## ۷ · چرا ارتقای فریم‌ور مودم این مشکل را حل نمی‌کند

عنصر گم‌شده — یعنی GEM port / T-CONT / VLAN سرویس / پروفایل bridge — پس از ثبت،
**توسط OLT و از طریق OMCI به مودم push می‌شود**. هیچ نسخه‌ای از فریم‌ور مودم نمی‌تواند
سرویس داده‌ی upstreamی را که OLT تخصیص نداده است **بسازد**. ارتقای فریم‌ور شاید به
پایداری کمک کند، اما **جایگزین** پیکربندی سرویس در سمت OLT نمی‌شود. بنابراین این یک
**وظیفه‌ی سمت اپراتور** است.

---

<div align="center">

*Evidence-first · no guessing · every claim backed by a captured frame or a device-CLI counter.*
*مبتنی بر شواهد · بدون حدس · هر ادعا با یک فریم ضبط‌شده یا شمارنده‌ی CLI دستگاه پشتیبانی می‌شود.*

</div>
