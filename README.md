<div align="right">

# AntarLinuxOS

**نظام سطح مكتب عربي خفيف مبني على Alpine Linux، بواجهة LXQt، مصنوع ليعمل على الأجهزة القديمة.**

**A light Arabic desktop system on Alpine Linux with LXQt, built to run on old hardware.**

</div>

<div align="center">

<img src="docs/store-1.0.2-32bit.png" alt="متجر التطبيقات في AntarLinuxOS 1.0.2 نسخة 32 بت: نافذة حزم Alpine تعرض حزمتي figlet وfiglet-doc بأعمدتها، والطرفية خلفها بشعار البطريق" width="860">

<sub>متجر التطبيقات في نسخة 1.0.2 (32 بت) داخل آلة افتراضية: قائمة حزم من مستودعات Alpine الرسمية، وحزمة figlet اختيرت من القائمة وثُبِّتت من النافذة نفسها. / The application store in the 1.0.2 32-bit build inside a virtual machine: a package list from Alpine's official repositories, with figlet picked from the list and installed from the same window.</sub>

</div>

<div align="center">

<img src="docs/desktop-1.0.2-32bit.png" alt="سطح مكتب AntarLinuxOS 1.0.2 نسخة 32 بت: خلفية خضراء بخط عربي، ونافذة طرفية بشعار البطريق، وقائمة مهام عربية" width="420">
<img src="docs/login-1.0.2-32bit.png" alt="شاشة الدخول العربية في AntarLinuxOS 1.0.2 نسخة 32 بت على الخلفية الخضراء نفسها" width="420">

<sub>نسخة 1.0.2 (32 بت) داخل آلة افتراضية: الطرفية تُظهر 232 ميجابايت مستخدمة من 739، وشاشة الدخول العربية بالخلفية نفسها. / The 1.0.2 32-bit build in a virtual machine: the terminal showing 232 MiB in use of 739, and the Arabic login screen with the same wallpaper.</sub>

</div>

---

## ما هذه؟ / What is it?

AntarLinuxOS نظام سطح مكتب عربي على [Alpine Linux](https://alpinelinux.org) 3.25 بسطح مكتب LXQt، مبني ليعمل على الأجهزة القديمة. جذر النظام يُقرأ من ملف الصورة نفسه (squashfs) للقراءة فقط، وكل كتابة تذهب إلى طبقة صغيرة في الذاكرة، فلا تُنسخ الحزم إلى الرام عند الإقلاع. مع نافذة مفتوحة يستخدم 232 ميجابايت من 739 في نسخة 32 بت، والملف كله ISO واحد نحو 1.94 جيجابايت. العربية من أول إقلاع: الجلسة وشاشة الدخول بالعربية وخلفية عربية. وداخل الصورة متجر تطبيقات يثبّت الحزم من مستودعات Alpine الرسمية، والصورة نفسها تُقلع على BIOS القديم وعلى UEFI ومن فلاشة Ventoy.

AntarLinuxOS is an Arabic desktop system on [Alpine Linux](https://alpinelinux.org) 3.25 with the LXQt desktop, built to run on old machines. The root filesystem is read from the image itself (squashfs) read-only and every write goes to a small layer in memory, so nothing is copied into RAM at boot. With a window open it uses 232 MiB of 739 on the 32-bit edition, and the whole thing is one ISO of about 1.94 GB. Arabic works from the first boot: the session, the login screen and the wallpaper are Arabic. The image carries an application store that installs from Alpine's official repositories, and the same image boots on legacy BIOS, on UEFI and from a Ventoy stick.

- **اللغة:** الجلسة وشاشة الدخول بالعربية، بخطوط Noto Arabic وتشكيل حروف عبر HarfBuzz وFriBidi. / **Language:** the session and the login screen are in Arabic, with Noto Arabic fonts and letter shaping through HarfBuzz and FriBidi.
- **الإقلاع:** صورة واحدة تُقلع على BIOS القديم وعلى UEFI، ومن فلاشة Ventoy. / **Boot:** one image boots on legacy BIOS, on UEFI, and from a Ventoy stick.
- **القرص:** 8 جيجابايت على الأقل، والمثبّت يرفض أي قرص أصغر قبل أن يمسحه. / **Disk:** 8 GB minimum; the installer refuses a smaller disk before erasing it.
- **الذاكرة:** مع نافذة مفتوحة، 232 ميجابايت من 739 في نسخة 32 بت، و268 ميجابايت من 714 في نسخة 64 بت. / **Memory:** with a window open, 232 MiB of 739 on the 32-bit edition and 268 MiB of 714 on the 64-bit edition.

## النسخ / The editions

| النسخة / Edition | الأجهزة / Machines | الملف / File | الإصدار / Release |
|---|---|---|---|
| **1.0.2** — 32 بت | أجهزة 32 بت، وتشمل أجهزة الجيل القديم مثل Pentium 4 / 32-bit machines, including older hardware such as Pentium 4 | `antarlinuxos-3.25-x86.iso` — 1.94 جيجا / GB | [build-27](../../releases/tag/build-27) |
| **1.0.0** — 32 بت | النسخة 32 بت السابقة / the previous 32-bit edition | `antarlinuxos-3.25-x86.iso` — 1.94 جيجا / GB | [build-25](../../releases/tag/build-25) |
| **1.0.0** — 64 بت | أجهزة 64 بت / 64-bit machines | `antarlinuxos-3.25-x86_64.iso` — 2.13 جيجا / GB | [build-26](../../releases/tag/build-26) |

كل نسخة ملف ISO واحد بلا أجزاء، ومعه `SHA256SUMS.txt`. / Each edition is a single ISO file, with `SHA256SUMS.txt` beside it.

### نسخة 32 بت / The 32-bit edition

هذه هي النسخة التي تُناسب الأجهزة القديمة، ومنها أجهزة Pentium 4 وما شابهها، لأن معالجها 32 بت. / This is the edition for old machines, including Pentium 4-era hardware, because its processor is 32-bit.

### نسخة 64 بت / The 64-bit edition

للأجهزة الحديثة بمعالج 64 بت. نفس سطح المكتب ونفس التطبيقات، بملف أكبر قليلاً. / For modern 64-bit machines. Same desktop and same applications, in a slightly larger file.

## ما تم التحقق منه / What was verified

كل ما في هذه القائمة مُتحقَّق منه داخل آلات افتراضية (QEMU)، في اختبار كل نسخة على حِدة. / Everything in this list was verified inside virtual machines (QEMU), in each edition's own test run.

- الإقلاع من الصورة إلى سطح مكتب عربي كامل، والجلسة وشاشة الدخول بالعربية. / Booting from the image to a full Arabic desktop, with the session and the login screen in Arabic.
- الإقلاع من الصورة نفسها على BIOS القديم، وعلى UEFI، ومن فلاشة Ventoy. / The same image booting on legacy BIOS, on UEFI, and from a Ventoy stick.
- المثبّت شُغّل حتى النهاية بلا إنترنت، ونظام مثبَّت على قرص افتراضي أقلع بعد التثبيت ووصل إلى سطح مكتبه. / The installer ran to the end with no network, and an installed system on a virtual disk booted afterwards and reached its desktop.
- الشبكة تعمل في النظام المثبَّت. / The network works on the installed system.
- الذاكرة مع نافذة مفتوحة: 232 ميجابايت من 739 في نسخة 32 بت، و268 ميجابايت من 714 في نسخة 64 بت. / Memory with a window open: 232 MiB of 739 on the 32-bit edition, 268 MiB of 714 on the 64-bit edition.
- زر Print Screen يلتقط صورة فعلاً ويحفظها في مجلد الصور. / The Print Screen key really captures a picture and saves it in the Pictures folder.
- تثبيت البرامج من المتجر يعمل، من نافذته الرسومية ومن سطر الأوامر. / Installing applications from the store works, from its own window and from the command line.
- كل نسخة ملف واحد: 1,940,455,424 بايت لنسخة 32 بت 1.0.2، و2,128,625,664 بايت لنسخة 64 بت. / Each edition is one file: 1,940,455,424 bytes for the 1.0.2 32-bit edition and 2,128,625,664 bytes for the 64-bit edition.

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


## كيف تكتبها على فلاشة وتقلع / Writing it to a USB stick and booting

1. نزّل ملف الصورة و`SHA256SUMS.txt` من صفحة الإصدار في مجلد واحد، ثم تحقّق: / Download the ISO and `SHA256SUMS.txt` from the release page into one folder, then check:

```sh
sha256sum -c SHA256SUMS.txt
```

يجب أن يطبع `OK` أمام الملف. على ويندوز: / It must print `OK` for the file. On Windows:

```bat
certutil -hashfile antarlinuxos-3.25-x86.iso SHA256
```

وقارن الناتج بسطر الملف. / and compare the result with the line in the file.

2. اكتب الصورة على الفلاشة. / Write the image to the stick.

```sh
# لينكس / ماك
sudo dd if=antarlinuxos-3.25-x86.iso of=/dev/sdX bs=4M status=progress oflag=sync

# ويندوز / Windows: استخدم Rufus في وضع DD / use Rufus in DD mode
```

3. أقلع من الفلاشة، وستجد في قائمة الإقلاع: / Boot from the stick; the boot menu offers:

- **normal** — يترك اختيار درايفر الشاشة للنظام، فيكتشف الكرت تلقائياً. / leaves the display driver to the system, which detects the card.
- **safe graphics (VESA)** — بديل احتياطي بدرايفر VESA العام: يعمل على أي كرت شاشة تقريباً، بدقة أقل وبلا تسريع. / a fallback with the generic VESA driver: works on almost any graphics card, at lower resolution and without acceleration.

إن بقيت الشاشة سوداء مع الإقلاع العادي، فأعد التشغيل واختر **safe graphics (VESA)**. / If the screen stays black with normal boot, restart and choose **safe graphics (VESA)**.

## ملاحظات التثبيت / Install notes

- التثبيت يمسح القرص كاملاً ولا يسمح بالتثبيت بجانب نظام آخر. خذ نسخة احتياطية من أي قرص فيه بيانات تحتاجها قبل تشغيل المثبّت. / Installing erases the whole disk and does not allow installing beside another system. Back up any disk that holds data you need before running the installer.
- القرص 8 جيجابايت على الأقل. / The disk must be at least 8 GB.
- الدخول على النظام الحيّ تلقائي بلا كلمة سر. / The live session logs in automatically with no password.

## مشاكل معروفة / Known issues

- التثبيت من نافذة المتجر لا يكتمل: يظهر `Install failed`. التثبيت من سطر الأوامر لنفس البرنامج يعمل. / Installing from the store's window does not complete: it shows `Install failed`. Installing the same application from the command line works.
- شعار البطريق في الطرفية يختلف بين النسختين: في نسخة 64 بت مرسوم بمربعات حروف، فيبدو خشناً، وأعلى الدائرة مقطوع، والنص بجانبه غير مستوٍ قليلاً، ويظهر `^[` في آخر سطر؛ وفي نسخة 32 بت المنشورة (1.0.0) يظهر الشعار بحروف عادية بدل صورة البطريق، وإصلاحه في النسخة التالية. / The terminal logo differs between the two editions: on the 64-bit edition the penguin is drawn in character blocks, so it looks chunky, the top row of the circle is clipped, the text beside it is slightly staggered, and a stray `^[` appears on the last line; on the published 32-bit edition (1.0.0) the logo appears as ordinary letters instead of the penguin, and the fix comes in the next build.
- الصوت، وبعض التطبيقات، وسلوك الأجهزة الحقيقية (خصوصاً كروت الشاشة القديمة) لم تُجرَّب. / Sound, some applications, and the behaviour of real hardware (especially old graphics cards) have not been tested.

## جرّبه وأخبرنا / Try it and tell us

جرّبه على جهازك وأخبرنا بما تراه. افتح [Issue](../../issues) واكتب: / Try it on your machine and tell us what you see. Open an [Issue](../../issues) and write:

1. هل أقلع؟ / Did it boot?
2. هل ظهرت الشاشة؟ / Did the screen come up?
3. هل العربية سليمة أم الحروف مقلوبة أو غير متصلة؟ / Is the Arabic correct, or are the letters reversed or unjoined?
4. هل عملت الشبكة؟ / Did the network work?
5. أول شيء توقف. / The first thing that stopped.

اذكر نوع الجهاز وحجم الذاكرة. / Mention the machine model and the amount of memory.
