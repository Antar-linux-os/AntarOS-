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
- الذاكرة المستخدمة مع سطح المكتب ونافذة مفتوحة: 260 من 739 ميجابايت (35%)، أي أقل من ثلث الرام.

### ما الموجود فيه
- سطح مكتب LXQt مع مدير النوافذ Openbox: قائمة ابدأ، وشريط مهام، وساعة، وأيقونات على سطح المكتب.
- العربية في الجلسة وشاشة الدخول، مع خطوط Noto العربية ودعم تشكيل الحروف.
- Firefox، ومشغّل فيديو، ومشغّل موسيقى، وعارض صور، ومحرر نصوص، ومدير ملفات، وطرفية.
- أداة لقطة شاشة تعمل من زر Print Screen.
- صلاحية sudo، ومتجر تطبيقات يثبّت من مستودعات Alpine الرسمية.
- مشغّلات العرض sis وvesa وfbdev مع اختيار تلقائي، وتبديل تلقائي إلى vesa إذا فشل الفحص.
- مرشّح DNS عائلي.

### الحدود التي يجب معرفتها
- لم تُجرَّب على جهاز حقيقي بعد؛ كل الاختبار داخل آلة افتراضية.
- الصوت، وبعض التطبيقات، وسلوك الأجهزة الحقيقية (خصوصاً كروت الشاشة القديمة) لم تُجرَّب.
- التثبيت يمسح القرص كاملاً ولا يسمح بالتثبيت بجانب نظام آخر.

### طريقة التجربة
1. نزّل ملف الصورة `antarlinuxos-3.25-x86.iso` و`SHA256SUMS.txt` في مجلد فارغ. ملف واحد، بلا أجزاء تُجمع.
2. تحقّق منه: الحجم يجب أن يكون **@ISO_BYTES@** بايت، والبصمة `@ISO_SHA256@`.
3. VirtualBox، وهو الأسهل: آلة جديدة، نوع Linux، ذاكرة 1024 ميجابايت، واختَر **Do Not Add a Virtual Hard Disk**، ثم ضع ملف الـISO في محرك الأقراص وابدأ.

### English summary
A full LXQt desktop image on Alpine Linux 3.25 for 32-bit x86, with Arabic as the session and login language, a Windows 10-like panel and menu, Firefox, a video player, a music player, an image viewer, a text editor, a file manager, a terminal, a Print Screen screenshot tool, sudo, an application store, sis/vesa/fbdev display drivers with automatic fallback, and a family DNS filter. @UEFI_EN@ This beta has been booted to the Arabic desktop in a virtual machine, the installer has been run to the end with no network, the installed system has been booted and has come up to its desktop with a window open, and logging in at its Arabic login screen starts the LXQt session. It has not been tried on real hardware yet, so try it in VirtualBox first, and back up any disk before running the installer because installing erases the whole disk.
