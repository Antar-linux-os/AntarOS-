<div align="right">

# AntarLinuxOS

**نظام سطح مكتب عربي خفيف مبني على Alpine Linux، بواجهة LXQt، مصنوع ليعمل على الأجهزة القديمة.**

**A light Arabic desktop system on Alpine Linux with LXQt, built to run on old hardware.**

</div>

<div align="center">

<img src="docs/store-1.0.0-32bit.png" alt="متجر التطبيقات في AntarLinuxOS 1.0.0 نسخة 32 بت: نافذة تقول تم التثبيت وfglet installed and verified، وخلفها فايرفوكس على موقع Alpine، والطرفية مفتوحة بشعار البطريق" width="860">

<sub>نسخة 1.0.0 (32 بت) داخل آلة افتراضية: نافذة المتجر تقول إن الحزمة fglet ثُبِّتت وتحقّق منها، وفايرفوكس خلفها يفتح موقع Alpine. / The 1.0.0 32-bit build inside a virtual machine: the store's window saying the package fglet was installed and verified, with Firefox behind it loading Alpine's site.</sub>

</div>

<div align="center">

<img src="docs/desktop-1.0.0-32bit.png" alt="سطح مكتب AntarLinuxOS 1.0.0 نسخة 32 بت: خلفية خضراء بخط عربي، ونافذة طرفية مفتوحة بشعار البطريق، وقائمة مهام عربية" width="420">
<img src="docs/login-1.0.0-32bit.png" alt="شاشة الدخول العربية في AntarLinuxOS 1.0.0 نسخة 32 بت على الخلفية الخضراء نفسها" width="420">

<sub>النظام المثبَّت في نسخة 1.0.0 (32 بت) داخل آلة افتراضية: نافذة طرفية مفتوحة تكتب 236 ميجابايت مستخدمة من 739، وشاشة الدخول العربية بالخلفية نفسها. / The installed system in the 1.0.0 32-bit build inside a virtual machine: an open terminal reading 236 MiB in use of 739, and the Arabic login screen with the same wallpaper.</sub>

</div>

---

## ما هذه؟ / What is it?

نظام سطح مكتب عربي على [Alpine Linux](https://alpinelinux.org) 3.25 بسطح مكتب LXQt. جذر النظام يُقرأ من ملف الصورة نفسه (squashfs) للقراءة فقط، وكل كتابة تذهب إلى طبقة صغيرة في الذاكرة. العربية من أول إقلاع: الجلسة وشاشة الدخول والخلفية. وداخل الصورة متجر تطبيقات يثبّت من مستودعات Alpine الرسمية.

A desktop system on [Alpine Linux](https://alpinelinux.org) 3.25 with the LXQt desktop, with Arabic from the first boot: the session, the login screen and the wallpaper. The root filesystem is read from the image itself (squashfs) read-only, and every write goes to a small layer in memory. The image carries an application store that installs from Alpine's official repositories.

## ما تم التحقق منه / What was verified

كل بند هنا مأخوذ من تشغيل الاختبار الخاص بالنسخة التي نشرها، لا من نيّة ولا من تصميم. كل الاختبارات داخل آلات افتراضية (QEMU). / Every item here comes from the test run of the edition that published it, not from an intention. All tests are inside virtual machines (QEMU).

- الإقلاع من الصورة إلى سطح مكتب عربي كامل، والجلسة وشاشة الدخول بالعربية. / Booting the image to a full Arabic desktop, with the session and the login screen in Arabic.
- الإقلاع من الصورة نفسها على BIOS القديم، وعلى UEFI (ببرنامج OVMF داخل QEMU)، ومن صورة Ventoy داخل QEMU. / The same image booting on legacy BIOS, on UEFI (with OVMF inside QEMU), and from a Ventoy image inside QEMU.
- المثبّت شُغّل حتى النهاية بلا إنترنت على قرص افتراضي 10 جيجابايت، ثم أقلع النظام المثبَّت ووصل إلى سطح مكتبه. / The installer ran to the end with no network onto a 10 GiB virtual disk, and the installed system then booted and reached its desktop.
- الشبكة تعمل في النظام المثبَّت. / The network works on the installed system.
- شاشة الدخول العربية تظهر على النظام المثبَّت، والنظام يصل إلى سطح مكتبه بنافذة مفتوحة. الصورة المأخوذة بعد كتابة كلمة السر سوداء، فالتسلسل موثَّق بالصور حتى خانة كلمة السر، والوصول إلى سطح المكتب موثَّق بصورة مستقلة. / The Arabic login screen appears on the installed system, and the system reaches its desktop with a window open. The frame taken after the password was typed is black, so the sequence is photographed up to the password field, and reaching the desktop is shown in a separate frame.
- الذاكرة مع سطح المكتب ونافذة مفتوحة: 236 ميجابايت من 739 في نسخة 32 بت، و279 من 715 في نسخة 64 بت، والرقم مطبوع في الطرفية داخل الصورة نفسها. / Memory with the desktop and a window open: 236 MiB of 739 on the 32-bit edition and 279 of 715 on the 64-bit, with the number printed in the terminal inside the image itself.
- قائمة ابدأ تفتح. / The start menu opens.
- التثبيت من المتجر يعمل من نافذته: يطلب كلمة السر، ويثبّت، ويظهر نافذة تقول إن الحزمة ثُبِّتت وتحقّق منها. / Installing from the store works from its own window: it asks for the password, installs, and shows a window saying the package was installed and verified.
- sudo وdoas يعملان داخل الصورة. / sudo and doas both work inside the image.
- كل نسخة ملف واحد: 1,940,455,424 بايت لنسخة 32 بت، و2,128,625,664 بايت لنسخة 64 بت. / Each edition is one file: 1,940,455,424 bytes for the 32-bit edition and 2,128,625,664 for the 64-bit.

## ما لم يُجرَّب / What was not verified

هذه ليست قائمة أعطال، بل قائمة أشياء لا يوجد عليها اختبار بعد. لا تقرأ أي شيء فيها كوعد. / This is not a list of defects; it is a list of things with no test behind them yet. Read nothing here as a promise.

- جهاز حقيقي: كل تشغيل حتى الآن داخل آلة افتراضية. / Real hardware: every run so far is inside a virtual machine.
- الصوت. / Sound.
- الشبكة اللاسلكية. / Wireless.
- كروت الشاشة القديمة مثل SiS 330: داخل الآلة الوهمية أقلع النظام على درايفر vesa. / Old graphics cards such as the SiS 330: inside the virtual machine the system came up on the vesa driver.
- UEFI على لوحة حقيقية، وVentoy على فلاشة حقيقية. / UEFI on a real board, and Ventoy on a real stick.
- قرص أصغر من 10 جيجابايت، أو التثبيت بجانب نظام آخر. / A disk smaller than 10 GiB, or installing beside another system.
- زر Print Screen: لم يُعَد التحقق منه في تشغيل 1.0.0. / The Print Screen key: not re-checked in the 1.0.0 run.
- نسخة Pro، ونسخة armv7: غير مبنيتين على هذا المثبّت. / The Pro and armv7 editions: not built on this installer.

## ما شُغِّل عليه فعلاً / What it has actually run on

| | ما جُرِّب / What was tested |
|---|---|
| المعالج / CPU | 32 بت (i686) و64 بت (x86_64) داخل آلة افتراضية / 32-bit (i686) and 64-bit (x86_64), in a virtual machine |
| الذاكرة / RAM | 768 ميجابايت مُخصَّصة للآلة الوهمية (739 ظاهرة للنظام في 32 بت، و715 في 64 بت) / 768 MiB given to the virtual machine (739 visible on 32-bit, 715 on 64-bit) |
| القرص / Disk | قرص افتراضي 10 جيجابايت / a 10 GiB virtual disk |
| الشاشة / Display | شاشة VESA داخل آلة وهمية؛ ومع كرت قديم جداً اختر **safe graphics (VESA)** / a VESA display inside a virtual machine; with a very old card choose **safe graphics (VESA)** |
| الإقلاع / Boot | BIOS القديم، وUEFI عبر OVMF، وصورة Ventoy، كلها داخل QEMU / legacy BIOS, UEFI through OVMF, and a Ventoy image, all inside QEMU |

## النسخ / The editions

| النسخة / Edition | الأجهزة / Machines | الملف / File | الإصدار / Release |
|---|---|---|---|
| **1.0.0** — 32 بت | أجهزة 32 بت، وتشمل أجهزة الجيل القديم مثل Pentium 4 / 32-bit machines, including older hardware such as Pentium 4 | `antarlinuxos-3.25-x86.iso` — 1.9 جيجا / GB | [build-29](../../releases/tag/build-29) |
| **1.0.0** — 64 بت | أجهزة 64 بت / 64-bit machines | `antarlinuxos-3.25-x86_64.iso` — 2.1 جيجا / GB | [build-30](../../releases/tag/build-30) |

النسخة الخفيفة هي هذه النسخة، وهي للأجهزة القديمة: بنتيوم 4 وأمثاله، نحو 768 ميجابايت رام. وهناك نسخة **home** قادمة لمن يستخدم ويندوز ويحتاج كل شيء واضحاً من أول مرة، على جهاز حديث بذاكرة **4 جيجابايت أو أكثر** مع تسريع رسومي؛ لم تُبنَ بعد ولا تُنزَّل من هنا. / The light edition is this one, for old machines: Pentium 4-class, about 768 MB of RAM. A **home** edition is coming for someone arriving from Windows, on a modern 64-bit machine with **4 GB of RAM or more** and GPU compositing; it is not built yet and is not downloadable here.

1.0.0 أول نسخة مستقرة، وهي تحل مكان كل ما نُشر قبلها. النسخ التجريبية من beta 0.1.1 إلى beta 0.1.8 باقية في صفحة الإصدارات للسجل فقط. / 1.0.0 is the first stable release and supersedes everything published before it. The betas, 0.1.1 through 0.1.8, stay on the releases page for the record only.

كل نسخة ملف ISO واحد بلا أجزاء، ومعه `SHA256SUMS.txt`. / Each edition is a single ISO file with `SHA256SUMS.txt` beside it.

ما تغيّر في كل إصدار: [CHANGELOG.md](CHANGELOG.md). / What changed in each release: [CHANGELOG.md](CHANGELOG.md).

## ما الموجود فيه / What is inside

سطح مكتب LXQt مع مدير النوافذ Openbox: قائمة ابدأ، وشريط مهام، وساعة، وأيقونات على سطح المكتب. / LXQt with the Openbox window manager: start menu, taskbar, clock, and desktop icons.

- **الإنترنت:** Firefox. / Internet: Firefox.
- **الملفات:** مدير الملفّات PCManFM-Qt، ومؤرشف LXQt للملفات. / Files: the PCManFM-Qt file manager and the LXQt File Archiver.
- **الوسائط:** مشغّل الوسائط mpv، ومشغّل الموسيقى Audacious. / Media: mpv and Audacious.
- **الصور:** عارض الصور LXImage-Qt. / Images: the LXImage-Qt viewer.
- **المكتب:** محرر النصوص Mousepad. / Text: the Mousepad editor.
- **النظام:** طرفية Qt وطرفية منسدلة، ومتجر التطبيقات، وأداة لقطة الشاشة على زر Print Screen، ومثبّت النظام، وإعدادات LXQt كاملة. / System: qterminal and a drop-down terminal, the application store, the Print Screen tool, the installer, and the full LXQt settings.
- **من الطرفية:** fastfetch، وscrot، وalsamixer، وvi، وless، وtop، وwget، وunzip، وpython3. / On the command line: fastfetch, scrot, alsamixer, vi, less, top, wget, unzip, python3.
- **الدرايفرات:** sis وvesa وfbdev، مع اختيار تلقائي وتبديل إلى vesa إذا فشل الفحص؛ الذي ظهر في الاختبار هو vesa. / **Drivers:** sis, vesa and fbdev, with automatic selection and a switch to vesa if the check fails; the one that came up in the test is vesa.

**ما ليس فيها، ويُثبَّت من المتجر:** LibreOffice، وGIMP، وInkscape، وVLC، وAudacity، وOBS، وKdenlive، وOkular، وKate، وTelegram، وWine، وqBittorrent، وhtop، وgparted، وgedit، وevince. / **Not included, install from the store:** LibreOffice, GIMP, Inkscape, VLC, Audacity, OBS, Kdenlive, Okular, Kate, Telegram, Wine, qBittorrent, htop, gparted, gedit, evince.

## كيف تنزّلها وتتحقق منها / Download and check it

1. نزّل ملف الصورة و`SHA256SUMS.txt` من صفحة الإصدار في مجلد واحد. / Download the ISO and `SHA256SUMS.txt` from the release page into one folder.

2. تحقّق من البصمة قبل أي شيء آخر. / Check the checksum before anything else.

```sh
sha256sum -c SHA256SUMS.txt
```

يجب أن يطبع `OK` أمام الملف. على ويندوز: / It must print `OK` for the file. On Windows:

```bat
certutil -hashfile antarlinuxos-3.25-x86.iso SHA256
```

وقارن الناتج بسطر الملف. إن اختلفا فالنزيل تالف: أعد تنزيله. / Compare the result with the line in the file. If they differ the download is damaged: download it again.

## كيف تكتبها على فلاشة وتقلع / Writing it to a USB stick and booting

1. اكتب الصورة على الفلاشة، وكل ما على الفلاشة سيُمحى. / Write the image to the stick; everything on the stick is erased.

```sh
# لينكس / ماك
sudo dd if=antarlinuxos-3.25-x86.iso of=/dev/sdX bs=4M status=progress oflag=sync

# ويندوز / Windows: استخدم Rufus في وضع DD / use Rufus in DD mode
```

2. أقلع من الفلاشة، وستجد في قائمة الإقلاع: / Boot from the stick; the boot menu offers:

- **normal** — يترك اختيار درايفر الشاشة للنظام، فيكتشف الكرت تلقائياً. / leaves the display driver to the system, which detects the card.
- **safe graphics (VESA)** — بديل احتياطي بدرايفر VESA العام: يعمل على أي كرت شاشة تقريباً، بدقة أقل وبلا تسريع. / a fallback with the generic VESA driver: works on almost any graphics card, at lower resolution and without acceleration.

إن بقيت الشاشة سوداء مع الإقلاع العادي، فأعد التشغيل واختر **safe graphics (VESA)**. / If the screen stays black with normal boot, restart and choose **safe graphics (VESA)**.

## ملاحظات التثبيت / Install notes

- التثبيت يمسح القرص كاملاً ولا يسمح بالتثبيت بجانب نظام آخر. خذ نسخة احتياطية من أي قرص فيه بيانات تحتاجها قبل تشغيل المثبّت. / Installing erases the whole disk and does not allow installing beside another system. Back up any disk that holds data you need before running the installer.
- المثبّت لا يحتاج إنترنت: يثبّت سطح المكتب كاملاً من قرص الصورة نفسه. / The installer needs no network: it installs the whole desktop from the image's own disc.
- الدخول على النظام الحيّ تلقائي بلا كلمة سر. / The live session logs in automatically with no password.
- الحجم الذي جُرِّب عليه التثبيت 10 جيجابايت. أي قرص أصغر لم يُجرَّب. / The size the install was tested on is 10 GiB. A smaller disk has not been tested.

## مشاكل معروفة / Known issues

- لا يوجد مرشّح DNS عائلي في هذه النسخة: الاستعلامات تذهب إلى خادم الشبكة كما هو. / There is no family DNS filter in this build: queries go to the network's own resolver.
- نافذة التثبيت في المتجر قد تظهر فارغة بضع ثوانٍ على جهاز بلا تسريع رسومي، لأن التثبيت يشغل المعالج. التثبيت نفسه يكتمل. / The store's installing window can appear blank for a few seconds on a machine without graphics acceleration, because the install keeps the processor busy. The install itself completes.
- الصوت، والشبكة اللاسلكية، والأجهزة الحقيقية (خصوصاً كروت الشاشة القديمة) لم تُجرَّب. / Sound, wireless, and real hardware (especially old graphics cards) have not been tested.

كل عيب معروف مسجَّل كـ [Issue](../../issues) مع الأدلة والنسخ المتأثرة. / Every known defect is tracked as an [Issue](../../issues) with its evidence and the affected versions.

## جرّبه وأخبرنا / Try it and tell us

جرّبه على جهازك وأخبرنا بما تراه. افتح [Issue](../../issues) واكتب: / Try it on your machine and tell us what you see. Open an [Issue](../../issues) and write:

1. هل أقلع؟ / Did it boot?
2. هل ظهرت الشاشة؟ / Did the screen come up?
3. هل العربية سليمة أم الحروف مقلوبة أو غير متصلة؟ / Is the Arabic correct, or are the letters reversed or unjoined?
4. هل عملت الشبكة؟ / Did the network work?
5. أول شيء توقف. / The first thing that stopped.

اذكر نوع الجهاز وحجم الذاكرة. / Mention the machine model and the amount of memory.

## وثائق المشروع / Project documents

- [CHANGELOG.md](CHANGELOG.md) — ما تغيّر في كل إصدار / what changed in every release.
- [ROADMAP.md](ROADMAP.md) — ما هو قادم، وما هو مفتوح الآن / what is next, and what is open now.
- [QA-CHECKLIST.md](QA-CHECKLIST.md) — ما يجب أن ينجح قبل نشر أي إصدار / what a release must pass before it is published.
- [VERSIONING.md](VERSIONING.md) — الأرقام والوسوم والفروع / versions, tags, branches.
- [RELEASE-NOTES-TEMPLATE.md](RELEASE-NOTES-TEMPLATE.md) — شكل ملاحظات الإصدار / the shape of every release body.
- [docs/EDITIONS.md](docs/EDITIONS.md) — ما تحتويه كل نسخة / what each edition contains.
- [docs/DESKTOP-LOOK.md](docs/DESKTOP-LOOK.md) — قرار لكل عنصر مظهر مقترح، وتكلفته / a decision and a cost for every proposed look item.
- [docs/HOME-DESKTOP.md](docs/HOME-DESKTOP.md) — أي سطح مكتب للنسخة القادمة، والأدلة / which desktop the home edition runs, and the evidence.
- [docs/BOOT-ADVICE.md](docs/BOOT-ADVICE.md) — نصائح إقلاع وصلت من خارج المشروع، مُجابة بنداً بنداً / boot advice from outside, answered item by item.
- [LICENSE](LICENSE) — MIT.

## من أين يأتي كل إصدار / Where each release comes from

كل إصدار يُبنى من سير عمل `build.yml` في هذا المستودع، على الالتزام المذكور في صفحة الإصدار، داخل Alpine Linux 3.25، ثم يُختبر ويُنشر بالملفات المرفقة. / Every release is built by the `build.yml` workflow in this repository at the commit named on its release page, inside Alpine Linux 3.25, then tested and published with its files attached.

ملفات البناء نفسها على فرع `work/live-x86`، وهذا المستودع يحمل الوثائق والصورة المجمّعة التي تعيد بناءها. / The build files themselves live on the `work/live-x86` branch; this repository carries the documentation and the bundle that rebuilds them.
