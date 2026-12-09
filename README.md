<div align="right">

# AntarLinuxOS

**توزيعة لينكس عربية خفيفة، هدفها أن تُقلع من فلاشة وتعمل على الأجهزة القديمة (لم يُتحقق من ذلك بعد).**

مبنية على [Alpine Linux](https://alpinelinux.org) 3.25.

</div>

---

> **Untested pre-release.** None of these images has been booted or tested on real hardware yet. They are experimental builds made to be tried, not a finished system. Expect bugs, and try them in a virtual machine first if you can. Feedback and bug reports are welcome in the [Issues](../../issues) tab.
>
> **تحذير: إصدارات تجريبية لم تُختبر.** لم يُشغَّل أي من هذه الصور على جهاز حقيقي بعد. جرّبها في آلة افتراضية أولاً إن أمكن.

<div align="center">

<img src="docs/preview.jpg" alt="سطح مكتب AntarLinuxOS داخل آلة افتراضية بدقة 1920×1080 مع الطرفية مفتوحة" width="820">

<sub>لقطة حقيقية من النظام الحيّ داخل آلة افتراضية (QEMU بكرت VESA): سطح مكتب LXQt مع الطرفية مفتوحة تعرض ملخص النظام، والأيقونات الأربع، وشريط المهام بالعربية. الذاكرة المستخدمة 218 ميجابايت من 739.</sub>

</div>

## ما هذه؟

AntarLinuxOS مشروع توزيعة لينكس عربية، هدفه إعادة الحياة إلى الأجهزة التي لم تعد تُحتمل عليها التوزيعات الحديثة.

- **الذاكرة:** جذر النظام يُركَّب من الـ ISO للقراءة فقط (squashfs)، وكل كتابة تذهب إلى طبقة tmpfs صغيرة فوقه، فلا تُنسخ الحزم إلى الرام عند الإقلاع. الهدف أن يبقى النظام مع تطبيق مفتوح تحت جيجابايت، والحد الأدنى المستهدف 512 ميجابايت. المقيس: الصورة 1.87 جيجابايت، و`free -m` داخل آلة افتراضية بذاكرة 768 ميجابايت مع الجلسة والطرفية مفتوحتين: 218 ميجابايت مستخدمة من 739 يراها النظام، والباقي متاح، والـ swap معطّل. القياس من داخل الآلة الافتراضية في تشغيل الاختبار، لا على جهاز حقيقي.
- **المعالج:** 32 بت في النسخة العادية (صور x86)، و64 بت في نسخة Pro (x86_64).
- **القرص:** 8 جيجابايت على الأقل. الصور الحالية لا تتحقق من حجم القرص، وما دونه لا يكفي النظام مع برامجه.
- **الإقلاع:** الهدف صورة واحدة هجينة تُقلع على BIOS القديم وعلى UEFI معاً. مسارا BIOS وUEFI مُتحقَّق منهما في آلة افتراضية، والصورة تُقلع أيضاً من فلاشة Ventoy بنظام BIOS.
- **سطح المكتب:** LXQt مع Openbox، بتخطيط يشبه ويندوز 10. نسخة Pro تستخدم KDE Plasma.
- **العربية أولاً:** خطوط Noto Arabic، وتشكيل حروف عبر HarfBuzz وFriBidi، وحزم ترجمة LXQt (لم يُتحقق من سلامة الشكل على جهاز حقيقي بعد).
- **المتصفح والمتجر:** فايرفوكس مثبّت في النسخة الحيّة. ومتجر البرامج (antar-store) موجود ويثبّت من فهرس الوسائط دون إنترنت أو من مستودعات Alpine الرسمية عبر الإنترنت؛ ومنه تُثبَّت LibreOffice (Writer وCalc وImpress) وGIMP وغيرهما. نسخة Pro تثبّت Firefox وChromium.

## الإصدارات

| الإصدار | المعمارية | الحجم | الحالة |
|---|---|---|---|
| beta 0.0.7 — full | x86 | 1.87 جيجا | أقلعت في آلة افتراضية، والمثبّت مُجرَّب بلا إنترنت |
| beta 0.0.5 — full | x86 | 2.6 جيجا | لم تُجرَّب |
| beta 0.0.6 — full | x86_64 | 2.9 جيجا | لم تُجرَّب |
| Pro beta 0.1.2 | x86_64 | 3.16 جيجا | لم تُجرَّب |

**full** = النظام الأساسي مع سطح المكتب، وعلى القرص مستودع حزم فيه الدرايفرات والبرامج الإضافية.
**Pro** = سطح مكتب KDE Plasma مع تطبيقات جاهزة ومثبّت يمسح القرص كاملاً.

عمود «الحالة»: «لم تُجرَّب» تعني أن الصورة بُنيت بنجاح فقط، ولم تُشغَّل على أي جهاز.

### ما الذي يُثبَّت وما الذي على القرص فقط

هذا ما تقوله قوائم الحزم في الصور، لا ما لُوحظ على جهاز شغّال.

**full (LXQt)**
- النظام الحيّ (قبل التثبيت): الأساس وسطح مكتب LXQt مع فايرفوكس ومشغّل الفيديو والموسيقى وعارض الصور ومحرر النصوص والطرفية وأداة لقطات الشاشة والمتجر والمُثبِّت.
- بعد التثبيت على القرص، يُفترض أن يضيف المُثبِّت قائمة «اليومية»: مدير أقراص GParted، ومراقب النظام qps وhtop، ومحرر gedit، وضغط 7zip وfile-roller، وmpv وffmpeg، وعارض PDF هو evince، وإعدادات الصوت pavucontrol، وqBittorrent، وNetworkManager وBlueman وطباعة HPLIP.
- على قرص full فقط، ولا تُثبَّت تلقائياً: LibreOffice (Writer وCalc وImpress)، وGIMP، وInkscape، وVLC، وTelegram، وAudacity، وOBS، وKdenlive، وFirefox، وWine، وقائمة أخرى، إضافة إلى حزم متصفحات (dillo وnetsurf وbadwolf وluakit وepiphany) والدرايفرات والفيرموير الإضافية. ويمكن تثبيت ما في فهرس الوسائط من متجر البرامج بنقرة واحدة، وما ليس فيه من مستودعات Alpine الرسمية عبر الإنترنت، أو يدوياً بأمر `apk` من محطة طرفية.

إن قال `apk` إنه لا يعرف أي مستودع، فملف `/etc/apk/repositories` ناقص في النظام المُنصَّب: أضف إليه سطري main و community الرسميين (`https://dl-cdn.alpinelinux.org/alpine/v3.25/main` و `https://dl-cdn.alpinelinux.org/alpine/v3.25/community`) ثم `apk update`.

**Pro (KDE Plasma)**
- يُثبَّت منها ما في الصورة الحيّة نفسها: Plasma وFirefox وChromium وLibreOffice (Writer وCalc وImpress) وVLC وGIMP وOkular وKate وArk وevince وغيرها.

كل ما سبق جُرِّب داخل آلة افتراضية فقط: الإقلاع إلى سطح المكتب، والتثبيت على قرص افتراضي بلا إنترنت، وإقلاع النظام المثبَّت. لم يُجرَّب شيء منه على جهاز حقيقي بعد.

## مرشّح DNS العائلي

كل الصور تشغّل `dnsmasq` على `127.0.0.1` كمرشّح عائلي:

- الاستعلامات تُمرَّر إلى خوادم DNS عائلية: Cloudflare for Families (`1.1.1.3` و`1.0.0.3`)، ثم CleanBrowsing Family (`185.228.168.168` و`185.228.169.168`) كبديل.
- قائمة حجب للمواقع الإباحية تُبنى وقت البناء من قائمة StevenBlack (أكثر من 50 ألف نطاق) وتُوضع في `/etc/dnsmasq.d/antar-blocklist.conf`.
- البحث الآمن مفروض على Google وYouTube.
- `resolv.conf` يشير إلى `127.0.0.1` أولاً ثم إلى الخادمين العائليين، و`dhcpcd` وNetworkManager مضبوطان على عدم الكتابة فوقه.

أي أن كل اسم نطاق على الجهاز يمرّ عبر هذا المرشّح، لا المتصفح وحده. لم يُتحقق من عمله على جهاز حقيقي بعد.

لإيقافه:

```sh
doas rc-service dnsmasq stop
doas rc-update del dnsmasq default
doas sh -c 'printf "nameserver 1.1.1.1\nnameserver 1.0.0.1\n" > /etc/resolv.conf'
```

ولإعادته: `doas rc-update add dnsmasq default` ثم `doas rc-service dnsmasq start`.

## التحميل

اذهب إلى صفحة [Releases](../../releases) ونزّل **كل** ملفات `.part-` الخاصة بالإصدار الذي تريده، ومعها ملف `SHA256SUMS.txt`، إلى مجلد واحد.

لا تخلط أجزاء إصدارين في مجلد واحد: أسماء أجزاء النسخة العادية تبدأ بـ `antarlinuxos-3.25-`، وأسماء أجزاء Pro تبدأ بـ `antarlinuxos-pro-`، وخلطهما يعطي صورة تالفة.

الأسماء الحالية (كل جزء جيجابايت واحد، والإصدار الكامل جزآن):

| الإصدار | الأجزاء |
|---|---|
| beta 0.0.7 — full x86 | `antarlinuxos-3.25-x86.iso.part-00` و `antarlinuxos-3.25-x86.iso.part-01` |
| beta 0.0.5 — full x86 | `antarlinuxos-3.25-x86.iso.part-00` و `antarlinuxos-3.25-x86.iso.part-01` |
| beta 0.0.6 — full x86_64 | `antarlinuxos-3.25-x86_64.iso.part-00` و `antarlinuxos-3.25-x86_64.iso.part-01` |
| Pro beta 0.1.2 — x86_64 | `antarlinuxos-pro-3.25-x86_64.iso.part-00` و `antarlinuxos-pro-3.25-x86_64.iso.part-01` |

اجمع الأجزاء بالترتيب، ثم تحقّق من البصمة:

```sh
cat antarlinuxos-3.25-x86.iso.part-00 antarlinuxos-3.25-x86.iso.part-01 > antar.iso
sha256sum -c SHA256SUMS.txt
```

يجب أن يطبع الأمر `OK` أمام كل ملف. على ويندوز: `certutil -hashfile antar.iso SHA256` وقارن الناتج بالسطر الأخير في `SHA256SUMS.txt`.

ثم اكتب الصورة على فلاشة:

```sh
# لينكس / ماك
sudo dd if=antar.iso of=/dev/sdX bs=4M status=progress oflag=sync

# ويندوز: استخدم Rufus في وضع DD
```

## التشغيل

أقلع من الفلاشة. ستجد خيارين في قائمة الإقلاع:

- **normal** — الإقلاع العادي: يترك اختيار درايفر الشاشة للنظام، فيكتشف الكرت تلقائياً.
- **safe graphics (VESA)** — بديل احتياطي بدرايفر VESA العام: يعمل على أي كرت شاشة تقريباً، بدقة أقل وبلا تسريع.
- **كرت SiS:** لو كان الجهاز بكرت SiS، يكتشفه النظام ويحمّل درايفره تلقائياً، فلا حاجة لخيار إقلاع خاص.

إن بقيت الشاشة سوداء مع الإقلاع العادي، فأعد التشغيل واختر **safe graphics (VESA)**.

## جرّبه وأخبرنا

هذا إصدار تجريبي مبكر، ونحتاج من يجربه على أجهزة حقيقية. افتح [Issue](../../issues) واكتب:

1. هل أقلع؟
2. هل ظهرت الشاشة؟
3. هل العربية سليمة أم الحروف مقلوبة أو غير متصلة؟
4. هل عملت الشبكة؟
5. أول شيء توقف.

اذكر نوع الجهاز وحجم الذاكرة.

## البناء

البناء يعمل تلقائياً على GitHub Actions. مجموعة البناء في `antarlinux-kit.txt`، وسير العمل في `.github/workflows/build.yml`.

```sh
sh antarlinux-kit.txt          # فكّ المجموعة
cd antarlinux-kit
python3 make-bundle.py         # إعادة توليد الحزمة بعد أي تعديل
```

## الرخصة

سكربتاتنا وملفات التهيئة: MIT، والنصّ الكامل في ملف [LICENSE](LICENSE).
المكوّنات المضمّنة تحتفظ برخصها الأصلية — معظمها GPL-2.0 وMIT وBSD.
Alpine Linux علامة مسجّلة لمشروع Alpine.

## شكر

- مشروع [Alpine Linux](https://alpinelinux.org) و[aports](https://gitlab.alpinelinux.org/alpine/aports).
- مجتمع [LXQt](https://lxqt-project.org).
- موضوع لوحة LXQt win-eleven-dark للمؤلف Bapt17، وأيقوناته من [Microsoft Fluent UI System Icons](https://github.com/microsoft/fluentui-system-icons)؛ بعض ملفات SVG تحمل إشارة إلى رخصة CC BY-SA 3.0 في بياناتها الوصفية، والملفات منقولة كما هي دون تعديل.
- حزمة أيقونات Faenza (حزمة `faenza-icon-theme` في ألباين).

---

<div align="right">

**AntarLinuxOS** — مشروع مفتوح المصدر

</div>
