#!/bin/sh -e
# ============================================================
#  يبني ملف إعدادات النظام الحيّ  (apkovl)
#
#  يُستدعى تلقائياً من mkimage.sh داخل مجلد مؤقت، وينتج ملف
#  antar.apkovl.tar.gz في المجلد الحالي. لا تشغّله يدوياً.
# ============================================================

HOSTNAME=${1:-antar}
KIT=${ANTAR_KIT:?ANTAR_KIT غير مضبوط - شغّل build.sh وليس هذا الملف}

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
out=$(pwd)

# 1) شجرة ملفات الضبط الجاهزة
cp -a "$KIT/overlay/." "$tmp"/
cp -a "$KIT/overlay-home/." "$tmp"/

# كل ملفات النظام تُعاد إلى ملكية الجذر (fakeroot يسجّلها كذلك)،
# إلا مجلد المستخدم فيُعطى للمستخدم الحيّ في الخطوة 6.
chown -R 0:0 "$tmp"
chmod 0755 "$tmp/etc/init.d/antar-setup" "$tmp/usr/local/bin/antar-store" "$tmp/usr/local/bin/antar-installer" "$tmp/usr/local/bin/antar-installer-legacy" "$tmp/usr/local/bin/antar-preflight" "$tmp/usr/local/bin/antar-welcome" "$tmp/usr/local/bin/antar-terminal" "$tmp/usr/local/bin/antar-trust-launchers" "$tmp/usr/local/bin/antar-store-launch"
chmod 0440 "$tmp/etc/sudoers.d/antar" 2>/dev/null || true
chmod 0640 "$tmp/etc/doas.conf" 2>/dev/null || true

# 2) قائمة الحزم التي يثبتها النظام الحيّ عند الإقلاع
mkdir -p "$tmp/etc/apk"
for _l in milestone1 installer; do
	sed -e 's/#.*//' -e '/^[[:space:]]*$/d' "$KIT/packages-home/$_l.list"
done | sort -u > "$tmp/etc/apk/world"
# Firmware and display drivers are kept available in the installation repository,
# but full firmware blobs are installed on disk rather than loaded into the live RAM.


# 2a) المنطقة الزمنية: نسخة حيّة بمنطقة حقيقية بدل UTC.
#     الملف هو ما تقرأه المكتبة القياسية، والرابط هو ما تقرأه بقية الأدوات.
#     تغييرها لاحقاً هو كتابة الملفين نفسيهما، بلا إعادة إقلاع.
mkdir -p "$tmp/etc"
printf '%s\n' 'Africa/Cairo' > "$tmp/etc/timezone"
ln -sf /usr/share/zoneinfo/Africa/Cairo "$tmp/etc/localtime"

# 2b) مفتاح توقيع مستودع القرص: ننسخ المفتاح العام إلى النظام
#     حتى يثق بـ apk في المستودع الموجود على القرص نفسه (بلا إنترنت).
if [ -n "${PACKAGER_PRIVKEY:-}" ] && [ -f "$PACKAGER_PRIVKEY.pub" ]; then
	mkdir -p "$tmp/etc/apk/keys"
	cp "$PACKAGER_PRIVKEY.pub" "$tmp/etc/apk/keys/"
fi

# 2c) نسخة من قوائم الحزم: المُثبِّت يقرأها من النظام الحيّ
mkdir -p "$tmp/usr/share/antarlinux/packages"
cp "$KIT"/packages-home/*.list "$tmp/usr/share/antarlinux/packages/"

# 3) اسم الجهاز + علامة "أضف خدمات الإقلاع الافتراضية"
printf '%s\n' "$HOSTNAME" > "$tmp/etc/hostname"
: > "$tmp/etc/.default_boot_services"

# 4) مستويات التشغيل (الخدمات التي تبدأ تلقائياً)
rc_add() {
	mkdir -p "$tmp/etc/runlevels/$2"
	ln -sf "/etc/init.d/$1" "$tmp/etc/runlevels/$2/$1"
}
rc_add loopback boot
rc_add cgroups boot
rc_add elogind boot
rc_add antar-setup default
rc_add dhcpcd default
rc_add dnsmasq default
rc_add dbus default
rc_add lxdm default

# 5) الخلفية: أول صورة يضعها المستخدم في مجلد الخلفيات، وإلا صورة التدرّج الافتراضية
WALL_DIR=$tmp/usr/share/backgrounds/antar
mkdir -p "$WALL_DIR"
wall=
for f in "$WALL_DIR"/*.png "$WALL_DIR"/*.jpg "$WALL_DIR"/*.jpeg "$WALL_DIR"/*.webp; do
	[ -f "$f" ] || continue
	case "$f" in */default.png) continue ;; esac
	wall=$f
	break
done
[ -n "$wall" ] || wall=$WALL_DIR/default.png
wall=${wall#$tmp}

# خلفية شاشة الدخول نفس الخلفية المختارة
sed -i "s#^bg=.*#bg=$wall#" "$tmp/etc/lxdm/lxdm.conf"

mkdir -p "$tmp/home/antar/.config/pcmanfm-qt/lxqt"
sed -i "s#^Wallpaper=.*#Wallpaper=$wall#" \
	"$tmp/home/antar/.config/pcmanfm-qt/lxqt/settings.conf"

# 6) صلاحيات مجلد المستخدم الحيّ (uid 1000 يأتي من /etc/init.d/antar-setup)
mkdir -p "$tmp/home/antar" "$tmp/root"
chown -R 1000:1000 "$tmp/home/antar"
chmod 700 "$tmp/root"

# 6b) مرشّح DNS العائلي (dnsmasq وقائمة الحجب)
. "$KIT/antar-filter.sh"
antar_install_filter "$tmp" || exit 1

# 7) الحزمة النهائية
( cd "$tmp" && tar --numeric-owner -czf "$out/$HOSTNAME.apkovl.tar.gz" . )
