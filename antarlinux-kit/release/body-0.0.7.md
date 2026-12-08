## تحذير أمان مهم / Important safety warning

- هذه صورة تجريبية لم تُقلع بعد على جهاز حقيقي. / This is a test image that has not been booted on real hardware yet.
- جرّبها أولاً في VirtualBox أو أي آلة افتراضية. / Try it first in VirtualBox or any virtual machine.
- التثبيت على القرص غير مجرَّب إطلاقاً في هذا الإصدار. لا تشغّل المثبّت على قرص فيه بيانات تحتاجها، وخذ نسخة احتياطية أولاً. / Installing to disk has never been exercised in this build. Do not run the installer on a disk that holds data you need, and back it up first.
- هذه الصورة للاطلاع والتجربة، وليست للإنتاج. / This image is for testing and review, not for production.

---

## AntarLinuxOS beta 0.0.7 (full x86)

نسخة سطح مكتب كاملة مبنية على Alpine Linux 3.25 بمعمارية x86 (32 بت)، مع سطح مكتب LXQt بالعربية ومظهر قريب من Windows 10.

### ما الموجود فيه
- سطح مكتب LXQt مع مدير النوافذ Openbox: قائمة ابدأ، وشريط مهام، وساعة، وأيقونات على سطح المكتب.
- العربية في الجلسة وشاشة الدخول، مع خطوط Noto العربية ودعم تشكيل الحروف.
- Firefox، ومشغّل فيديو، وعارض صور، ومحرر نصوص، ومدير ملفات، وطرفية.
- أداة لقطة شاشة تعمل من زر Print Screen.
- صلاحية sudo، ومتجر تطبيقات يثبّت من مستودعات Alpine الرسمية.
- مشغّلات العرض sis وvesa وfbdev مع اختيار تلقائي، وتبديل تلقائي إلى vesa إذا فشل الفحص.
- إقلاع مزدوج BIOS وUEFI من صورة واحدة.
- مرشّح DNS عائلي.

### الحدود التي يجب معرفتها
- لم تُقلع هذه الصورة على جهاز حقيقي بعد؛ كل الاختبار داخل آلة افتراضية.
- التثبيت على القرص غير مجرَّب: لم يُشغَّل المثبّت ولا نظام مثبَّت في أي اختبار.
- إقلاع Ventoy وإقلاع UEFI لم يُثبتا بعد في هذا الإصدار.
- الصوت وبعض التطبيقات غير مجرَّبة.

### طريقة التجربة
1. نزّل الجزأين و`SHA256SUMS.txt` في مجلد فارغ.
2. اجمعهما في ملف واحد: `cat antarlinuxos-3.25-x86.iso.part-* > antar.iso`
3. تحقّق من الناتج: الحجم يجب أن يكون **@ISO_BYTES@** بايت، والبصمة `@ISO_SHA256@`.
4. VirtualBox، وهو الأسهل: آلة جديدة، نوع Linux، ذاكرة 1024 ميجابايت، واختَر **Do Not Add a Virtual Hard Disk**، ثم ضع ملف الـISO في محرك الأقراص وابدأ.

### English summary
A full LXQt desktop image on Alpine Linux 3.25 for 32-bit x86, with Arabic as the session and login language, a Windows 10-like panel and menu, Firefox, a video player, an image viewer, a text editor, a file manager, a terminal, a Print Screen screenshot tool, sudo, an application store, sis/vesa/fbdev display drivers with automatic fallback, hybrid BIOS+UEFI boot from one image, and a family DNS filter. It has not been booted on real hardware yet, and installing to disk has never been exercised: try it in VirtualBox first, with no virtual hard disk attached.
