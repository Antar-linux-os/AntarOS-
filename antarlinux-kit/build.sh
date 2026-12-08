#!/bin/sh
# ============================================================
#  AntarLinuxOS - بناء صورة ISO (المرحلة الأولى)
#
#  الاستعمال (بصلاحية الجذر، من داخل مجلد المجموعة):
#      doas sh build.sh
#
#  يحتاج: ألباين مثبّتة على الجهاز + إنترنت أول مرة + مساحة فاضية
#  حوالي 5 جيجا في هذا المجلد.
# ============================================================
set -e

KIT=$(cd "$(dirname "$0")" && pwd)
BRANCH=3.25-stable
TAG=3.25
# ملاحظة مهمة: فرع git اسمه 3.25-stable، لكن مسار المستودع على خادم
# ألباين اسمه v3.25. لو استعملنا اسم الفرع في المسار يرجّع 404.
REPO="https://dl-cdn.alpinelinux.org/alpine/v${TAG}"
OUT=$KIT/out
WORK=$KIT/work

say() { printf '\n\033[1;33m>>> %s\033[0m\n' "$*"; }
die() { printf '\n\033[1;31m!!! %s\033[0m\n' "$*" >&2; exit 1; }

[ "$(id -u)" = 0 ] || die "شغّل السكربت بصلاحية الجذر:  doas sh build.sh"

# المعمارية: تُقرأ من الجهاز، ويمكن تحديدها صراحةً (بناء 32 بت على جهاز 64 بت)
ARCH=${ANTAR_ARCH:-$(apk --print-arch)}
MODE=${ANTAR_MODE:-antar}
case "$MODE" in antar|antarpro) ;; *) die "Unknown build mode: $MODE" ;; esac
[ "$MODE" != antarpro ] || [ "$ARCH" = x86_64 ] || die "AntarLinuxOS Pro is x86_64 only"
REL=$(cat /etc/alpine-release 2>/dev/null || echo "?")
say "جهاز البناء: ألباين $REL، المعمارية $ARCH"
case $ARCH in
	x86|x86_64) ;;
	*) die "المعمارية $ARCH غير مدعومة في هذه المجموعة (x86 أو x86_64 فقط)" ;;
esac

say "تثبيت أدوات البناء (يحتاج إنترنت أول مرة فقط)"
apk add --no-progress abuild apk-tools alpine-conf busybox fakeroot mkinitfs \
	openssl syslinux grub grub-efi xorriso squashfs-tools mtools ca-certificates curl dnsmasq \
	|| die "فشل تثبيت أدوات البناء"

# مفتاح توقيع: النظام الحيّ يثبت حزمه من مستودع موجود على القرص نفسه،
# وبدون مفتاح لن يقبل apk ذلك المستودع.
# ننشئه بأنفسنا وننسخ المفتاح العام إلى /etc/apk/keys لأننا نعمل كالجذر
# بالفعل، فلا داعي لأدوات رفع الصلاحيات.
# مسار مفتاح abuild اختلف بين إصدارات ألباين: القديم $HOME/.abuild
# والجديد $HOME/.config/abuild. نبحث في الاثنين.
find_key() {
	for _d in "$HOME/.abuild" "$HOME/.config/abuild"; do
		_k=$(ls "$_d"/*.rsa 2>/dev/null | head -n1)
		if [ -n "$_k" ]; then
			printf '%s\n' "$_k"
			return 0
		fi
	done
	return 0
}

KEY=$(find_key)
if [ -z "$KEY" ]; then
	say "إنشاء مفتاح توقيع (مرة واحدة)"
	abuild-keygen -a -n >/dev/null || die "فشل إنشاء مفتاح abuild"
	KEY=$(find_key)
fi
[ -n "$KEY" ] || die "لم أجد مفتاح التوقيع في $HOME/.abuild ولا في $HOME/.config/abuild"
mkdir -p /etc/apk/keys
cp -n "$KEY.pub" /etc/apk/keys/ 2>/dev/null || true
export PACKAGER_PRIVKEY=$KEY
say "مفتاح التوقيع: $KEY"

say "تنزيل سكربتات mkimage الرسمية من ألباين $BRANCH"
mkdir -p "$KIT/scripts" "$HOME/.mkimage"
for f in mkimage.sh mkimg.base.sh; do
	ok=0
	for b in "$BRANCH" master; do
		if curl -fsSL -o "$KIT/scripts/$f" \
			"https://raw.githubusercontent.com/alpinelinux/aports/$b/scripts/$f"; then
			ok=1; break
		fi
	done
	[ "$ok" = 1 ] || die "فشل تنزيل $f من GitHub. تأكد من الاتصال بالإنترنت."
done
grep -q 'build_profile' "$KIT/scripts/mkimage.sh" || die "الملف المنزّل mkimage.sh غير سليم"
grep -q 'profile_base' "$KIT/scripts/mkimg.base.sh" || die "الملف المنزّل mkimg.base.sh غير سليم"
chmod +x "$KIT/scripts/mkimage.sh"

# apk-tools 3.x: صار --no-chown يعني --usermode، وapk يرفضه عند العمل
# كالجذر. سكربت mkimage الرسمي ما زال يستعمله، فنحذفه بعد التنزيل.
sed -i 's/ --no-chown//g' "$KIT/scripts/mkimage.sh"

# ملف التعريف وسكربت الإعدادات يُقرآن من  ~/.mkimage  (يُحمّل بعد mkimg.base.sh
# فيتغلب على دواله الافتراضية، مثل قائمة الإقلاع)
# mkimage يشغّل genapkovl بـ fakeroot، فلازم يكون قابل للتنفيذ.
# التشفير في الحزمة قد يفقد صلاحية التنفيذ، فنضبطها هنا صراحةً.
if [ "$MODE" = antarpro ]; then
    apk add --no-progress alpine-conf e2fsprogs dosfstools sfdisk util-linux zenity grub grub-efi
    chmod +x "$KIT/genapkovl-antarpro.sh" "$KIT/mkimg.antarpro.sh" "$KIT/overlay-pro/usr/local/bin/antarpro-installer" "$KIT/overlay-pro/etc/init.d/antarpro-setup"
    cp "$KIT/mkimg.antarpro.sh" "$KIT/genapkovl-antarpro.sh" "$HOME/.mkimage/"
    chmod +x "$HOME/.mkimage/genapkovl-antarpro.sh" "$HOME/.mkimage/mkimg.antarpro.sh"
else
    chmod +x "$KIT/genapkovl-antar.sh" "$KIT/mkimg.antar.sh"
    cp "$KIT/mkimg.antar.sh" "$KIT/genapkovl-antar.sh" "$HOME/.mkimage/"
    chmod +x "$HOME/.mkimage/genapkovl-antar.sh" "$HOME/.mkimage/mkimg.antar.sh"
fi
export ANTAR_KIT=$KIT

mkdir -p "$OUT" "$WORK"

say "بدء بناء الصورة. على بنتيوم 4 قد يأخذ هذا ساعات. اتركه يعمل ولا تقطعه."
"$KIT/scripts/mkimage.sh" \
	--tag "$TAG" \
	--arch "$ARCH" \
	--profile "$MODE" \
	--outdir "$OUT" \
	--workdir "$WORK" \
	--repository "$REPO/main" \
	--repository "$REPO/community"

say "انتهى البناء. الملف الناتج:"
ls -l "$OUT"/*.iso
