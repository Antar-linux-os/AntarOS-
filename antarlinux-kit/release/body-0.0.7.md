## تحذير أمان مهم / Important safety warning

- هذه صورة تجريبية (بيتا) ولم تُجرَّب بعد على جهاز حقيقي. جرّبها أولاً في VirtualBox أو أي آلة افتراضية. / This is a beta test image and has not been tried on real hardware yet. Try it first in VirtualBox or any virtual machine.
- خذ نسخة احتياطية من أي قرص فيه بيانات تحتاجها قبل تشغيل المثبّت، فالتثبيت يمسح القرص كاملاً. / Back up any disk that holds data you need before running the installer: installing erases the whole disk.
- هذه الصورة للاطلاع والتجربة، وليست للإنتاج. / This image is for testing and review, not for production.

---

## AntarLinuxOS beta 0.0.7 (full x86)

نسخة سطح مكتب كاملة مبنية على Alpine Linux 3.25 بمعمارية x86 (32 بت)، مع سطح مكتب LXQt بالعربية ومظهر قريب من Windows 10.

### ما تم إثباته في هذا الإصدار
- الإقلاع من الصورة إلى سطح مكتب عربي كامل: الجلسة وشاشة الدخول بالعربية.
- الطرفية تعرض مخرجاتها، وأيقونات سطح المكتب الأربع تظهر بصورها.
- شريط المهام مع زر البدء والساعة، وخلفية سطح المكتب، وقائمة النوافذ.
- المثبّت شُغّل حتى النهاية بلا إنترنت، ونظام مثبَّت على قرص افتراضي أقلع بعد التثبيت، في آلة افتراضية.
- النظام المثبَّت يصل إلى سطح مكتبه: المظهر والأيقونات العربية والساعة، مع نافذة طرفية مفتوحة (الصورة في هذا الإصدار).
- زر Print Screen يلتقط صورة فعلاً داخل النظام ويحفظها في مجلد الصور.
- تسجيل الدخول من شاشة الدخول على النظام المثبَّت: الشاشة عربية، وبعد إدخال كلمة السر تبدأ جلسة LXQt.
- @UEFI_AR@
- الذاكرة المستخدمة مع سطح المكتب ونافذة مفتوحة تبقى أقل من ثلث الرام، والقيمة المقيسة داخل النظام المثبَّت مذكورة في لقطة هذا الإصدار.
- الشبكة تعمل وحدها في النظام المثبَّت: NetworkManager يرفع الواجهة ويأخذ عنواناً ويحلّ اسم نطاق، والفحص يجري داخل النظام المثبَّت لا في النظام الحيّ.

### ما الموجود فيه
- سطح مكتب LXQt مع مدير النوافذ Openbox: قائمة ابدأ، وشريط مهام، وساعة، وأيقونات على سطح المكتب.
- العربية في الجلسة وشاشة الدخول، مع خطوط Noto العربية ودعم تشكيل الحروف.
- التطبيقات المثبَّتة، بأسمائها كما تظهر في القائمة:
  - الإنترنت: Firefox.
  - الملفات: مدير الملفّات PCManFM-Qt، مؤرشف LXQt للملفات، و7zip.
  - الوسائط: مشغّل وسائط mpv، ومشغّل الموسيقى Audacious، وffmpeg من الطرفية.
  - الصور: عارض الصور LXImage-Qt.
  - المكتب والنصوص: محرر النصوص ماوس باد، ومحرر gedit، وعارض المستندات evince لملفات PDF.
  - النظام: طرفية Qt وطرفية منسدلة، وqps وhtop لمراقبة النظام، وgparted للأقراص، وqBittorrent للتنزيل، وBlueman للبلوتوث، وNetworkManager للشبكة، وsystem-config-printer مع HPLIP للطابعات.
  - الأدوات: متجر التطبيقات، وأداة لقطة الشاشة على زر Print Screen، ومثبّت النظام.
  - من الطرفية: fastfetch، وscrot، وalsamixer، وvi، وless، وtop، وwget، وunzip، وpython3.
- أداة لقطة شاشة تعمل من زر Print Screen.
- صلاحية sudo، ومتجر تطبيقات يثبّت من مستودعات Alpine الرسمية.
- مشغّلات العرض sis وvesa وfbdev مع اختيار تلقائي، وتبديل تلقائي إلى vesa إذا فشل الفحص.

### الحدود التي يجب معرفتها
- لم تُجرَّب على جهاز حقيقي بعد؛ كل الاختبار داخل آلة افتراضية.
- الصوت، وبعض التطبيقات، وسلوك الأجهزة الحقيقية (خصوصاً كروت الشاشة القديمة) لم تُجرَّب.
- التثبيت يمسح القرص كاملاً ولا يسمح بالتثبيت بجانب نظام آخر.
- لا يوجد مرشّح DNS عائلي في هذه النسخة: dnsmasq مثبّت ويعمل، لكن قائمة الحجب لم تُبنَ بعد، والاستعلامات تذهب إلى خادم الشبكة كما هو.

### طريقة التجربة
1. نزّل ملف الصورة `antarlinuxos-3.25-x86.iso` و`SHA256SUMS.txt` في مجلد فارغ. ملف واحد، بلا أجزاء تُجمع.
2. تحقّق منه: الحجم يجب أن يكون **@ISO_BYTES@** بايت، والبصمة `@ISO_SHA256@`.
3. VirtualBox، وهو الأسهل: آلة جديدة، نوع Linux، ذاكرة 1024 ميجابايت، واختَر **Do Not Add a Virtual Hard Disk**، ثم ضع ملف الـISO في محرك الأقراص وابدأ.

### English summary
A full LXQt desktop image on Alpine Linux 3.25 for 32-bit x86, with Arabic as the session and login language and a Windows 10-like panel and menu. Installed applications: Firefox; PCManFM-Qt file manager, LXQt File Archiver and 7zip; mpv video player and Audacious music player; LXImage-Qt image viewer; Mousepad and gedit text editors and evince for PDFs; qterminal with a drop-down terminal, qps and htop, gparted, qBittorrent, Blueman, NetworkManager and system-config-printer with HPLIP; an application store, a Print Screen screenshot tool and the installer; and fastfetch, scrot, alsamixer, vi, less, top, wget, unzip and python3 on the command line. NetworkManager brings the network up by itself on the installed system, taking an address and resolving names, checked inside the installed system rather than the live one. sudo, sis/vesa/fbdev display drivers with automatic fallback. There is no family DNS filter in this build yet. @UEFI_EN@ This beta has been booted to the Arabic desktop in a virtual machine, the installer has been run to the end with no network, the installed system has been booted and has come up to its desktop with a window open, and logging in at its Arabic login screen starts the LXQt session. It has not been tried on real hardware yet, so try it in VirtualBox first, and back up any disk before running the installer because installing erases the whole disk.
