<div align="right">

# AntarLinuxOS

**نظام سطح مكتب عربي خفيف مبني على Alpine Linux، بواجهة LXQt، مصنوع ليعمل على الأجهزة القديمة.**

**A light Arabic desktop system on Alpine Linux with LXQt, built to run on old hardware.**

</div>

<div align="center">

<img src="docs/store-1.0.0-32bit.png" alt="متجر التطبيقات في AntarLinuxOS 1.0.0 نسخة 32 بت: نافذة حزم Alpine تعرض حزمتي figlet وfiglet-doc بأعمدتها، والطرفية خلفها بشعار البطريق" width="860">

<sub>متجر التطبيقات في نسخة 1.0.0 (32 بت) داخل آلة افتراضية: قائمة حزم من مستودعات Alpine الرسمية، وحزمة figlet اختيرت من القائمة وثُبِّتت من النافذة نفسها. / The application store in the 1.0.0 32-bit build inside a virtual machine: a package list from Alpine's official repositories, with figlet picked from the list and installed from the same window.</sub>

</div>

<div align="center">

<img src="docs/desktop-1.0.0-32bit.png" alt="سطح مكتب AntarLinuxOS 1.0.0 نسخة 32 بت: خلفية خضراء بخط عربي، ونافذة طرفية بشعار البطريق، وقائمة مهام عربية" width="420">
<img src="docs/login-1.0.0-32bit.png" alt="شاشة الدخول العربية في AntarLinuxOS 1.0.0 نسخة 32 بت على الخلفية الخضراء نفسها" width="420">

<sub>نسخة 1.0.0 (32 بت) داخل آلة افتراضية: الطرفية تُظهر __MEM32__ ميجابايت مستخدمة من __RAM32__، وشاشة الدخول العربية بالخلفية نفسها. / The 1.0.0 32-bit build in a virtual machine: the terminal showing __MEM32__ MiB in use of __RAM32__, and the Arabic login screen with the same wallpaper.</sub>

</div>

---

## ما هذه؟ / What is it?

AntarLinuxOS نظام سطح مكتب عربي على [Alpine Linux](https://alpinelinux.org) 3.25 بسطح مكتب LXQt، مبني ليعمل على الأجهزة القديمة. جذر النظام يُقرأ من ملف الصورة نفسه (squashfs) للقراءة فقط، وكل كتابة تذهب إلى طبقة صغيرة في الذاكرة، فلا تُنسخ الحزم إلى الرام عند الإقلاع. مع نافذة مفتوحة يستخدم __MEM32__ ميجابايت من __RAM32__ في نسخة 32 بت، والملف كله ISO واحد نحو __SIZE32_GB__ جيجابايت. العربية من أول إقلاع: الجلسة وشاشة الدخول بالعربية وخلفية عربية. وداخل الصورة متجر تطبيقات يثبّت الحزم من مستودعات Alpine الرسمية، والصورة نفسها تُقلع على BIOS القديم وعلى UEFI ومن فلاشة Ventoy.

AntarLinuxOS is an Arabic desktop system on [Alpine Linux](https://alpinelinux.org) 3.25 with the LXQt desktop, built to run on old machines. The root filesystem is read from the image itself (squashfs) read-only and every write goes to a small layer in memory, so nothing is copied into RAM at boot. With a window open it uses __MEM32__ MiB of __RAM32__ on the 32-bit edition, and the whole thing is one ISO of about __SIZE32_GB__ GB. Arabic works from the first boot: the session, the login screen and the wallpaper are Arabic. The image carries an application store that installs from Alpine's official repositories, and the same image boots on legacy BIOS, on UEFI and from a Ventoy stick.

## لمن هذه النسخة / Who it is for

لجهاز قديم فيه معالج 32 بت أو 64 بت، تريده أن يعمل من جديد بواجهة عربية كاملة. / For an old machine, 32-bit or 64-bit, that you want working again with a full Arabic interface.

- **اللغة:** الجلسة وشاشة الدخول بالعربية، بخطوط Noto Arabic وتشكيل حروف عبر HarfBuzz وFriBidi. / **Language:** the session and the login screen are in Arabic, with Noto Arabic fonts and letter shaping through HarfBuzz and FriBidi.
- **الإقلاع:** صورة واحدة تُقلع على BIOS القديم وعلى UEFI، ومن فلاشة Ventoy. / **Boot:** one image boots on legacy BIOS, on UEFI, and from a Ventoy stick.
- **القرص:** 8 جيجابايت على الأقل، والمثبّت يرفض أي قرص أصغر قبل أن يمسحه. / **Disk:** 8 GB minimum; the installer refuses a smaller disk before erasing it.
- **الذاكرة:** مع نافذة مفتوحة، __MEM32__ ميجابايت من __RAM32__ في نسخة 32 بت، و__MEM64__ ميجابايت من __RAM64__ في نسخة 64 بت. / **Memory:** with a window open, __MEM32__ MiB of __RAM32__ on the 32-bit edition and __MEM64__ MiB of __RAM64__ on the 64-bit edition.

## المتطلبات / Requirements

هذا ما شُغِّل عليه فعلاً، لا حدًّا أدنى نظريًا. / This is what it has actually run on, not a theoretical minimum.

| | الحد الذي جُرِّب / What was tested |
|---|---|
| المعالج / CPU | 32 بت (i686) و64 بت (x86_64)، داخل آلة افتراضية / 32-bit (i686) and 64-bit (x86_64), in a virtual machine |
| الذاكرة / RAM | __RAM32__ ميجابايت لنسخة 32 بت و__RAM64__ لنسخة 64 بت، والمستخدم منها مع نافذة مفتوحة __MEM32__ و__MEM64__ على الترتيب / __RAM32__ MiB on the 32-bit edition and __RAM64__ on the 64-bit, with __MEM32__ and __MEM64__ MiB in use with a window open |
| القرص / Disk | 8 جيجابايت أو أكثر / 8 GB or more |
| الشاشة / Display | شاشة VESA أو UEFI عادية؛ مع كرت قديم جداً اختر **safe graphics (VESA)** / a plain VESA or UEFI display; with a very old card choose **safe graphics (VESA)** |
| الإقلاع / Boot | BIOS القديم، أو UEFI، أو فلاشة Ventoy / legacy BIOS, UEFI, or a Ventoy stick |

الصوت وكروت الشاشة الحقيقية لم تُجرَّب بعد، فاعتبر ما فوق حدًّا مُختبَرًا في آلة افتراضية لا أكثر. / Sound and real graphics cards have not been tested yet, so read the table as what was tested in a virtual machine, nothing more.

## النسخ / The editions

| النسخة / Edition | الأجهزة / Machines | الملف / File | الإصدار / Release |
|---|---|---|---|
| **1.0.0** — 32 بت | أجهزة 32 بت، وتشمل أجهزة الجيل القديم مثل Pentium 4 / 32-bit machines, including older hardware such as Pentium 4 | `antarlinuxos-3.25-x86.iso` — __SIZE32_GB__ جيجا / GB | [build-29](../../releases/tag/build-29) |
| **1.0.0** — 64 بت | أجهزة 64 بت / 64-bit machines | `antarlinuxos-3.25-x86_64.iso` — __SIZE64_GB__ جيجا / GB | [build-30](../../releases/tag/build-30) |
| **beta 0.1.7** — 32 بت | النسخة السابقة / the previous 32-bit edition | `antarlinuxos-3.25-x86.iso` — 1.94 جيجا / GB | [build-27](../../releases/tag/build-27) |
| **beta 0.1.8** — 64 بت | النسخة السابقة / the previous 64-bit edition | `antarlinuxos-3.25-x86_64.iso` — 2.13 جيجا / GB | [build-28](../../releases/tag/build-28) |
| **beta 0.1.5** — 32 بت | الأقدم / older | `antarlinuxos-3.25-x86.iso` — 1.94 جيجا / GB | [build-25](../../releases/tag/build-25) |
| **beta 0.1.6** — 64 بت | الأقدم / older | `antarlinuxos-3.25-x86_64.iso` — 2.13 جيجا / GB | [build-26](../../releases/tag/build-26) |

كل نسخة ملف ISO واحد بلا أجزاء، ومعه `SHA256SUMS.txt`. / Each edition is a single ISO file, with `SHA256SUMS.txt` beside it.

ما تغيّر في كل إصدار: [CHANGELOG.md](CHANGELOG.md). / What changed in each release: [CHANGELOG.md](CHANGELOG.md).

## ما تم التحقق منه / What was verified

كل ما في هذه القائمة مُتحقَّق منه داخل آلات افتراضية (QEMU)، في اختبار كل نسخة على حِدة، في البناء الذي نشرها. / Everything in this list was verified inside virtual machines (QEMU), in each edition's own test run, in the build that published it.

- الإقلاع من الصورة إلى سطح مكتب عربي كامل، والجلسة وشاشة الدخول بالعربية. / Booting from the image to a full Arabic desktop, with the session and the login screen in Arabic.
- الإقلاع من الصورة نفسها على BIOS القديم، وعلى UEFI، ومن فلاشة Ventoy. / The same image booting on legacy BIOS, on UEFI, and from a Ventoy stick.
- المثبّت شُغّل حتى النهاية بلا إنترنت، ونظام مثبَّت على قرص افتراضي أقلع بعد التثبيت ووصل إلى سطح مكتبه. / The installer ran to the end with no network, and an installed system on a virtual disk booted afterwards and reached its desktop.
- الشبكة تعمل في النظام المثبَّت. / The network works on the installed system.
- الذاكرة مع نافذة مفتوحة: __MEM32__ ميجابايت من __RAM32__ في نسخة 32 بت، و__MEM64__ ميجابايت من __RAM64__ في نسخة 64 بت. / Memory with a window open: __MEM32__ MiB of __RAM32__ on the 32-bit edition, __MEM64__ MiB of __RAM64__ on the 64-bit edition.
- زر Print Screen يلتقط صورة فعلاً ويحفظها في مجلد الصور. / The Print Screen key really captures a picture and saves it in the Pictures folder.
- تثبيت البرامج من المتجر يعمل، من نافذته الرسومية ومن سطر الأوامر: يبحث، ويعرض القائمة، ويطلب كلمة السر، ويثبّت، ويظهر نافذة نتيجة. / Installing applications from the store works, from its own window and from the command line: it searches, shows the list, asks for the password, installs, and shows a result window.
- كل نسخة ملف واحد: __SIZE32__ بايت لنسخة 32 بت، و__SIZE64__ بايت لنسخة 64 بت. / Each edition is one file: __SIZE32__ bytes for the 32-bit edition and __SIZE64__ bytes for the 64-bit edition.

## ما الموجود فيه / What is inside

سطح مكتب LXQt مع مدير النوافذ Openbox: قائمة ابدأ، وشريط مهام، وساعة، وأيقونات على سطح المكتب. / LXQt desktop with the Openbox window manager: start menu, taskbar, clock, and desktop icons.

- **الإنترنت:** Firefox.
- **الملفات:** مدير الملفّات PCManFM-Qt، ومؤرشف LXQt للملفات. / Files: the PCManFM-Qt file manager and the LXQt File Archiver.
- **الوسائط:** مشغّل الوسائط mpv، ومشغّل الموسيقى Audacious. / Media: mpv and Audacious.
- **الصور:** عارض الصور LXImage-Qt. / Images: the LXImage-Qt viewer.
- **المكتب:** محرر النصوص Mousepad. / Text: the Mousepad editor.
- **النظام:** طرفية Qt وطرفية منسدلة، ومتجر التطبيقات، وأداة لقطة الشاشة على زر Print Screen، ومثبّت النظام، وإعدادات LXQt كاملة. / System: qterminal and a drop-down terminal, the application store, the Print Screen tool, the installer, and the full LXQt settings.
- **من الطرفية:** fastfetch، وscrot، وalsamixer، وvi، وless، وtop، وwget، وunzip، وpython3. / On the command line: fastfetch, scrot, alsamixer, vi, less, top, wget, unzip, python3.
- **الدرايفرات:** sis وvesa وfbdev، مع اختيار تلقائي وتبديل إلى vesa إذا فشل الفحص. / **Drivers:** sis, vesa and fbdev, with automatic selection and a switch to vesa if the check fails.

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
- القرص 8 جيجابايت على الأقل. / The disk must be at least 8 GB.
- الدخول على النظام الحيّ تلقائي بلا كلمة سر. / The live session logs in automatically with no password.

## مشاكل معروفة / Known issues

- نافذة التثبيت في المتجر قد تظهر فارغة بضع ثوانٍ على جهاز بلا تسريع رسومي، لأن التثبيت يشغل المعالج. التثبيت نفسه يكتمل. / The store's installing window can appear blank for a few seconds on a machine without graphics acceleration, because the install keeps the processor busy. The install itself completes.
- لا يوجد مرشّح DNS عائلي في هذه النسخة: الاستعلامات تذهب إلى خادم الشبكة كما هو. / There is no family DNS filter in this build: queries go to the network's own resolver.
- الصوت، وبعض التطبيقات، وسلوك الأجهزة الحقيقية (خصوصاً كروت الشاشة القديمة) لم تُجرَّب. / Sound, some applications, and the behaviour of real hardware (especially old graphics cards) have not been tested.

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
- [LICENSE](LICENSE) — MIT.

## من أين يأتي كل إصدار / Where each release comes from

كل إصدار يُبنى من مصدره: سير عمل `build.yml` في هذا المستودع، على الوسم المذكور في صفحة الإصدار، داخل Alpine Linux 3.25، ثم يُختبر ويُنشر بالملفات المرفقة. وسم كل إصدار مذكور في [CHANGELOG.md](CHANGELOG.md). / Every release is built from its source: the `build.yml` workflow in this repository, at the tag named on the release page, inside Alpine Linux 3.25, then tested and published with its files attached. Each release's tag is in [CHANGELOG.md](CHANGELOG.md).

ملفات البناء نفسها على فرع `work/live-x86`، وهذا المستودع يحمل الوثائق والصورة المجمّعة التي تعيد بناءها. / The build files themselves live on the `work/live-x86` branch; this repository carries the documentation and the single-file bundle that rebuilds them.
