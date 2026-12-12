============================================================
  أين تُغيَّر كل الأشياء
  كل شكل أو لون أو سلوك في مكان واحد واضح. عدّل الملف،
  ثم أعد البناء (doas sh build.sh)، ولا تحتاج أن تلمس غيره.
============================================================

1) لون شريط النوافذ وشكلها (الثيم المسطّح)
   overlay/usr/share/themes/Antar10/openbox-3/themerc
   الألوان الحالية: أسود #1f1f1f، برونزي #b08d57، أبيض #ffffff.
   لتغيير لون الشريط: السطر window.active.title.bg.color

2) شكل النوافذ: الأزرار والاختصارات وأسماء أسطح المكتب
   overlay/home/antar/.config/openbox/rc.xml
   titleLayout=NLIMC تعني: أيقونة، تصغير، تكبير، إغلاق، قائمة.

3) شريط المهام: مكانه، ارتفاعه، ما عليه من أزرار
   overlay/home/antar/.config/lxqt/panel.conf
   position=Bottom (أسفل) أو Top (أعلى).
   لإضافة برنامج إلى الشريط: أضف اسم ملف .desktop في apps=
   لإضافة زر جديد: أضف اسمه في plugins= وأضف قسماً له بالأسفل.

4) شكل سطح المكتب: الأيقونات والنمط والخط
   overlay/home/antar/.config/lxqt/lxqt.conf
   أيقونات: Numix. النمط: Fusion (مسطّح).

5) سطح المكتب والخلفية والأيقونات عليه
   overlay/home/antar/.config/pcmanfm-qt/lxqt/settings.conf
   سطر Wallpaper يكتبه سكربت البناء تلقائياً بأول صورة في مجلد
   الخلفيات، فلا تعدّله يدوياً.

6) الخلفيات
   overlay/usr/share/backgrounds/antar/
   01-win10-pharaoh.jpg  (الافتراضية)
   02-winxp-pharaoh.jpg
   04-glyphs.jpg  05-desert-camels.jpg  06-desert-stars.jpg
   07-calligraphy-teal.jpg  08-calligraphy-gold.jpg
   default.png           (بديل بسيط: تدرّج أسود إلى برونزي)
   أضف صورة جديدة باسم يبدأ بـ 00 لتتقدّم، أو احذف الأولى.

7) مدير النوافذ
   overlay/home/antar/.config/lxqt/session.conf
   window_manager=openbox (الافتراضي في LXQt).

8) شاشة الدخول: كلمة سر أو دخول تلقائي
   overlay/etc/lxdm/lxdm.conf
   autologin=antar و skip_password=1 = دخول تلقائي (الوضع الحالي).
   لتشغيل كلمة السر: ضع # أمام السطرين.

9) الشعار
   overlay/usr/share/antarlinux/branding/logo.svg
   الشعار الحالي مؤقت (درع بسيط بثلاثة ألوان).
   نص التوضيح في نفس المجلد: README.txt

10) اللغة
   overlay/etc/profile.d/00-antar-lang.sh   (الواجهة)
   overlay/etc/xprofile                     (البرامج الرسومية)
   LANGUAGE=ar هي التي تجعل الواجهة عربية.

11) البرامج الظاهرة والمثبّتة
   packages/milestone1.list   الأساس (سطر لكل حزمة)
   packages/installer.list    أدوات المُثبِّت
   packages/drivers.list      كل الدرايفرات والفيرموير (القرص فقط)
   packages/browser-options.list  خيارات المتصفح (القرص فقط)
   packages/heavy.list        واين والبرامج الثقيلة (القرص فقط)

12) الشاشة والدرايفر
   overlay/etc/X11/xorg.conf.d/20-sis.conf   (الافتراضي: SiS 330)
   overlay/etc/X11/xorg.conf.d/20-vesa.conf  (الاحتياطي: VESA)
   overlay/etc/init.d/antar-setup            (يختار بينهما عند الإقلاع)

ملاحظة: لو غيّرت شيئاً من داخل النظام نفسه (بعد التثبيت) وارتحت
للنتيجة، انسخ الملف من  ~/.config/  إلى  overlay/home/antar/.config/
في المجموعة ليصبح هو الافتراضي في البناء القادم.
