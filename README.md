<div align="right">

# AntarLinuxOS

**توزيعة لينكس عربية خفيفة — تُقلع من فلاشة، وتشتغل على الأجهزة القديمة.**

مبنية على [Alpine Linux](https://alpinelinux.org) 3.25.

</div>

---

> **Untested pre-release.** None of these images has been booted or tested on real hardware yet. They are experimental builds made to be tried, not a finished system. Expect bugs, and try them in a virtual machine first if you can. Feedback and bug reports are welcome in the [Issues](../../issues) tab.
>
> **تحذير: إصدارات تجريبية لم تُختبر.** لم يُشغَّل أي من هذه الصور على جهاز حقيقي بعد. جرّبها في آلة افتراضية أولاً إن أمكن.

<div align="center">

<img src="docs/preview.jpg" alt="التصميم المتوقع لسطح المكتب" width="820">

<sub>التصميم المتوقع لسطح المكتب. لقطات حقيقية من النظام ستُضاف بعد أول جولة تجريبية.</sub>

</div>

## ما هذه؟

AntarLinuxOS مشروع توزيعة لينكس عربية، هدفه إعادة الحياة إلى الأجهزة التي لم تعد تُحتمل عليها التوزيعات الحديثة.

- **الحد الأدنى:** 512 ميجابايت رام، معالج 32 بت.
- **الهدف:** أقل من جيجابايت رام مع تطبيق مفتوح.
- **سطح المكتب:** LXQt مع Openbox، بتخطيط يشبه ويندوز 10.
- **العربية أولاً:** خطوط Noto Arabic، وتشكيل حروف عبر HarfBuzz وFriBidi، وواجهة عربية.
- **بلا متصفح مدمج:** يُثبَّت من متجر البرامج حسب الحاجة، لتوفير الذاكرة.

## الإصدارات

| الإصدار | المعمارية | الحجم | الحالة |
|---|---|---|---|
| beta 0.0.1 — light | x86 | 571 ميجا | ✅ يعمل |
| beta 0.0.2 — full | x86 | 2.6 جيجا | ✅ يعمل |
| beta 0.0.3 — full | x86_64 | 2.9 جيجا | ✅ يعمل |
| Pro | x86_64 | قيد البناء | 🚧 |

**light** = النظام الأساسي فقط، للتحقق من خط البناء.
**full** = النظام كاملاً مع سطح المكتب والدرايفرات والتطبيقات.

## التحميل

اذهب إلى صفحة [Releases](../../releases) ونزّل **كل** ملفات `.part-` الخاصة بالإصدار الذي تريده إلى مجلد واحد، ثم:

```sh
cat antarlinuxos-*.part-* > antar.iso
```

ثم اكتبها على فلاشة:

```sh
# لينكس / ماك
sudo dd if=antar.iso of=/dev/sdX bs=4M status=progress oflag=sync

# ويندوز: استخدم Rufus في وضع DD
```

## التشغيل

أقلع من الفلاشة. ستجد خيارين في قائمة الإقلاع:

- **normal** — الإقلاع العادي.
- **safe graphics (VESA)** — للشاشات القديمة التي لا تعمل معها الدرايفرات الافتراضية، مثل شرائح SiS.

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

سكربتاتنا وملفات التهيئة: MIT.
المكوّنات المضمّنة تحتفظ برخصها الأصلية — معظمها GPL-2.0 وMIT وBSD.
Alpine Linux علامة مسجّلة لمشروع Alpine.

## شكر

- مشروع [Alpine Linux](https://alpinelinux.org) و[aports](https://gitlab.alpinelinux.org/alpine/aports).
- مجتمع [LXQt](https://lxqt-project.org).

---

<div align="right">

**AntarLinuxOS** — مشروع مفتوح المصدر

</div>
