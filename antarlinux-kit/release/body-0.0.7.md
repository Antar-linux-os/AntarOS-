## تحذير أمان مهم / Important safety warning

- جرّبها أولاً في VirtualBox أو أي آلة افتراضية. / Try it first in VirtualBox or any virtual machine.
- خذ نسخة احتياطية من أي قرص فيه بيانات تحتاجها قبل تشغيل المثبّت، فالتثبيت يمسح القرص كاملاً. / Back up any disk that holds data you need before running the installer: installing erases the whole disk.

---

## AntarLinuxOS 1.0.0 (full x86)

نسخة سطح مكتب كاملة مبنية على Alpine Linux 3.25 بمعمارية x86 (32 بت)، مع سطح مكتب LXQt بالعربية ومظهر قريب من Windows 10.

### ما تم إثباته في هذا الإصدار
- الإقلاع من الصورة إلى سطح مكتب عربي كامل: الجلسة وشاشة الدخول بالعربية.
- الطرفية تعرض مخرجاتها، وأيقونات سطح المكتب الأربع تظهر بصورها.
- شريط المهام مع زر البدء والساعة، وخلفية سطح المكتب، وقائمة النوافذ.
- المثبّت شُغّل حتى النهاية بلا إنترنت، ونظام مثبَّت على قرص افتراضي أقلع بعد التثبيت، في آلة افتراضية.
- النظام المثبَّت يصل إلى سطح مكتبه: المظهر والأيقونات العربية والساعة، مع نافذة طرفية مفتوحة (الصورة في هذا الإصدار).
- زر Print Screen يلتقط صورة فعلاً داخل النظام ويحفظها في مجلد الصور.
- تسجيل الدخول من شاشة الدخول على النظام المثبَّت: اضغط على اسم المستخدم، فتظهر شاشة كلمة المرور، ثم اضغط على خانة كلمة المرور، واكتب كلمة السر، واضغط Return. تبدأ جلسة LXQt.
- @UEFI_AR@
- الذاكرة المستخدمة مع سطح المكتب ونافذة مفتوحة أقل من ثلث الرام، والرقم المقيس في هذا الإصدار مطبوع في الطرفية داخل الصورة نفسها.

### ما الموجود فيه
- سطح مكتب LXQt مع مدير النوافذ Openbox: قائمة ابدأ، وشريط مهام، وساعة، وأيقونات على سطح المكتب.
- العربية في الجلسة وشاشة الدخول، مع خطوط Noto العربية ودعم تشكيل الحروف.
- التطبيقات المثبَّتة في الصورة، بأسمائها كما تظهر في القائمة:
  - الإنترنت: Firefox.
  - الملفات: مدير الملفّات PCManFM-Qt، ومؤرشف LXQt للملفات.
  - الوسائط: مشغّل وسائط mpv، ومشغّل الموسيقى Audacious.
  - الصور: عارض الصور LXImage-Qt.
  - المكتب والنصوص: محرر النصوص ماوس باد.
  - النظام: طرفية Qt وطرفية منسدلة، ومتجر التطبيقات، وأداة لقطة الشاشة على زر Print Screen، ومثبّت النظام، وإعدادات LXQt كاملة.
  - من الطرفية: fastfetch، وscrot، وalsamixer، وvi، وless، وtop، وwget، وunzip، وpython3.
- صلاحية sudo، ومتجر تطبيقات يثبّت من مستودعات Alpine الرسمية.
- مشغّلات العرض sis وvesa وfbdev مع اختيار تلقائي، وتبديل تلقائي إلى vesa إذا فشل الفحص.

### ما ليس فيه، ويُثبَّت من المتجر
هذه نسخة خفيفة عن قصد: المتصفح والطرفية ومدير الملفات وبقية ما فوق هو ما يأتي في الصورة، ومن أراد أكثر ثبّته بنفسه من متجر التطبيقات من مستودعات Alpine الرسمية، ويحتاج المتجر إلى اتصال بالشبكة.

غير مثبَّت فيها: LibreOffice، وGIMP، وInkscape، وVLC، وAudacity، وOBS، وKdenlive، وOkular، وKate، وTelegram، وWine، وqBittorrent، وhtop، وgparted، وgedit، وevince، وfile-roller، وقارئات PDF، وأدوات الطابعات، ومدير الشبكة NetworkManager، والمتصفحات الخفيفة (dillo وnetsurf وbadwolf وluakit وepiphany). كلها متاحة في مستودعات Alpine الرسمية وتُثبَّت من المتجر.

### الحدود التي يجب معرفتها
- التثبيت والإقلاع وسطح المكتب والشبكة مُتحقَّق منها على آلات افتراضية. / The install, the boot, the desktop and the network were verified on virtual machines.
- الصوت، وبعض التطبيقات، وسلوك الأجهزة الحقيقية (خصوصاً كروت الشاشة القديمة) لم تُجرَّب.
- التثبيت يمسح القرص كاملاً ولا يسمح بالتثبيت بجانب نظام آخر.
- مرشّح DNS عائلي يعمل داخل الجهاز نفسه: dnsmasq على 127.0.0.1 مع قائمة حجب مدمجة تزيد على خمسين ألف نطاق، وخوادم DNS عائلية كطبقة ثانية (Cloudflare for Families وCleanBrowsing Family)، وبحث آمن مفروض على Google وYouTube، وملف resolv.conf محمي من الاستبدال عبر الشبكة.

### طريقة التجربة
1. نزّل ملف الصورة `antarlinuxos-3.25-x86.iso` و`SHA256SUMS.txt` في مجلد فارغ. ملف واحد، بلا أجزاء تُجمع.
2. تحقّق منه: الحجم يجب أن يكون **@ISO_BYTES@** بايت، والبصمة `@ISO_SHA256@`.
3. VirtualBox، وهو الأسهل: آلة جديدة، نوع Linux، ذاكرة 1024 ميجابايت، واختَر **Do Not Add a Virtual Hard Disk**، ثم ضع ملف الـISO في محرك الأقراص وابدأ.

### English summary
A full LXQt desktop image on Alpine Linux 3.25 for 32-bit x86, with Arabic as the session and login language and a Windows 10-like panel and menu. Installed: Firefox; the PCManFM-Qt file manager and the LXQt File Archiver; mpv and Audacious; the LXImage-Qt image viewer; the Mousepad text editor; qterminal with a drop-down terminal, the application store, a Print Screen screenshot tool, the installer and the full LXQt settings; and fastfetch, scrot, alsamixer, vi, less, top, wget, unzip and python3 on the command line. It is deliberately light: LibreOffice, GIMP, VLC, qBittorrent, htop, gparted, gedit, evince and the rest are not installed, and install from the store, offline from the image's own disc repository or online from Alpine's official repositories. sudo, sis/vesa/fbdev display drivers with automatic fallback. A family DNS filter runs on the machine: dnsmasq on 127.0.0.1 with a built-in blocklist of more than fifty thousand domains, family-filtered upstream resolvers as a second layer, forced safe search on Google and YouTube, and a resolv.conf the network cannot replace. @UEFI_EN@ This release has been booted to the Arabic desktop in a virtual machine, the installer has been run to the end with no network, the installed system has been booted and has come up to its desktop with a window open, and logging in at its Arabic login screen starts the LXQt session. Back up any disk before running the installer because installing erases the whole disk.
