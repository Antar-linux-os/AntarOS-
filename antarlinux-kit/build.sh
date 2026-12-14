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
# The interface, built from its own repository at a recorded commit. The
# image carries the commit it was built from in /etc/antar-sakhr-commit.
SAKHR_REPO=${SAKHR_REPO:-https://github.com/Antar-linux-os/Sakhr.git}
# Pinned to a commit whose own CI is green, not to the branch: the shell is
# being written while the image is built, so an image has to name the shell it
# holds. Override with SAKHR_REF=<commit> for a build of another one.
# There is deliberately no default that predates today. A default is a commit
# nobody chose, and on 12 December one quietly built an image from a tree that
# predated the store: the build passed, the image shipped, and the only sign was a
# walk that reported a window which never opened. The pin below is the merge of
# main (d4b3eb7) into the session branch, so it holds the session work and the
# applications together, and the guards further down refuse a tree that lost them.
SAKHR_REF=${SAKHR_REF:-afd18a42970ecebac402ef325df02e3247ad5378}
OUT=$KIT/out
WORK=$KIT/work

say() { printf '\n\033[1;33m>>> %s\033[0m\n' "$*"; }
die() { printf '\n\033[1;31m!!! %s\033[0m\n' "$*" >&2; exit 1; }

[ "$(id -u)" = 0 ] || die "شغّل السكربت بصلاحية الجذر:  doas sh build.sh"

# المعمارية: تُقرأ من الجهاز، ويمكن تحديدها صراحةً (بناء 32 بت على جهاز 64 بت)
ARCH=${ANTAR_ARCH:-$(apk --print-arch)}
MODE=${ANTAR_MODE:-antar}
case "$MODE" in antar|antarhome|antarpro) ;; *) die "Unknown build mode: $MODE" ;; esac
# كل نسخة تبني من قائمة حزمها: home لا يجب أن يرى حزماً من packages/ إطلاقاً.
PKGDIR="$KIT/packages"
[ "$MODE" = antarhome ] && PKGDIR="$KIT/packages-home"
if [ "$MODE" = antarpro ] && [ -d "$KIT/packages-pro" ]; then PKGDIR="$KIT/packages-pro"; fi
export PKGDIR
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
	e2fsprogs \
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
if [ "$MODE" = antarhome ]; then
    chmod +x "$KIT/genapkovl-antarhome.sh" "$KIT/mkimg.antarhome.sh"
    cp "$KIT/mkimg.antarhome.sh" "$KIT/genapkovl-antarhome.sh" "$HOME/.mkimage/"
    chmod +x "$HOME/.mkimage/genapkovl-antarhome.sh" "$HOME/.mkimage/mkimg.antarhome.sh"
elif [ "$MODE" = antarpro ]; then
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
# The disc repository follows the install path: a package install needs the
# whole closure, a copy install needs only what the store adds to the live root.
if [ "${ANTAR_CI_INSTALL_MODE:-setup-disk}" = copy ]; then
	export ANTAR_DISC_REPO=store-only
else
	export ANTAR_DISC_REPO=full
fi
say "disc repository: $ANTAR_DISC_REPO"

mkdir -p "$OUT" "$WORK"

# Build the ordinary live system once into an installed root, then squash it.
# At boot mkinitfs mounts this read-only root from the ISO; it does not install
# packages into RAM. Runtime writes use a tmpfs overlay only.
if [ "$MODE" = antar ] || [ "$MODE" = antarhome ]; then
	ROOTFS="$WORK/antar-rootfs.squashfs"
	ROOTDIR="$WORK/antar-rootfs"
	LIVE_OVL="$WORK/live-overlay"
	rm -rf "$ROOTDIR" "$LIVE_OVL"
	mkdir -p "$ROOTDIR" "$ROOTDIR/usr/share/antarlinux/packages" "$LIVE_OVL"
	case "$ARCH" in
		x86|x86_64) ;;
		*) die "المعمارية $ARCH لا تتوفر لها إعدادات minirootfs في هذه المجموعة" ;;
	esac
	MINIROOTFS_URL="$REPO/releases/$ARCH/alpine-minirootfs-${TAG}.0-$ARCH.tar.gz"
	MINIROOTFS_SHA="$MINIROOTFS_URL.sha256"
	curl -fsSL "$MINIROOTFS_URL" -o "$WORK/alpine-minirootfs-${TAG}.0-${ARCH}.tar.gz" || die "فشل تنزيل Alpine $ARCH minirootfs"
	curl -fsSL "$MINIROOTFS_SHA" -o "$WORK/alpine-minirootfs-${TAG}.0-${ARCH}.tar.gz.sha256" || die "فشل تنزيل بصمة minirootfs"
	(cd "$WORK" && sha256sum -c "alpine-minirootfs-${TAG}.0-${ARCH}.tar.gz.sha256") || die "فشلت مطابقة بصمة minirootfs"
	tar -xzf "$WORK/alpine-minirootfs-${TAG}.0-${ARCH}.tar.gz" -C "$ROOTDIR"
	# The live session and the system installed from it both take their name from
	# here. Without this file the kernel keeps its default and every title and
	# prompt shows (none).
	printf 'antar\n' > "$ROOTDIR/etc/hostname"
	cp /etc/resolv.conf "$ROOTDIR/etc/resolv.conf"
	printf '%s\n' "$REPO/main" "$REPO/community" > "$ROOTDIR/etc/apk/repositories"
	cleanup_root_mounts() { umount "$ROOTDIR/sys" 2>/dev/null || true; umount "$ROOTDIR/proc" 2>/dev/null || true; umount "$ROOTDIR/dev" 2>/dev/null || true; }
	trap cleanup_root_mounts EXIT HUP INT TERM
	mount --bind /dev "$ROOTDIR/dev"
	mount -t proc proc "$ROOTDIR/proc"
	mount -t sysfs sysfs "$ROOTDIR/sys"
	chroot "$ROOTDIR" /sbin/apk update
	chroot "$ROOTDIR" /sbin/apk add --no-progress alpine-base
	LIVE_PKGS=$(for f in milestone1 installer drivers target; do sed -e 's/#.*//' -e '/^[[:space:]]*$/d' "$PKGDIR/$f.list"; done | sort -u | tr '\n' ' ')
	chroot "$ROOTDIR" /sbin/apk add --no-progress $LIVE_PKGS

	# --- صخر: واجهة نسخة home ---
	# The shell is compiled here, inside the same Alpine 3.25 the image is made
	# of, because a binary built against glibc does not run on musl. Its source is
	# the Sakhr repository at a recorded commit, and the commit is written into the
	# image, so the ISO says which shell it carries.
	if [ "$MODE" = antarhome ]; then
		[ -n "$SAKHR_REF" ] || die "sakhr_ref فارغ: مرّر input sakhr_ref=<commit> في التشغيل، فالصورة لا تختار التزام صخر عنك"
		say "بناء واجهة صخر من $SAKHR_REPO ($SAKHR_REF)"
		# libx11-dev is what turns on the shell's own Super-key grab on X11, the
		# same optional dependency its own CI build has on Ubuntu.
		# libfm-qt-dev is the file manager's engine. Without it the target is
		# silently skipped and the image ships a Files tile that opens nothing,
		# which is what happened until 13 December.
		apk add --no-progress cmake make g++ qt6-qtbase-dev qt6-qtbase-x11 qt6-qtwayland \
			libx11-dev git libfm-qt-dev \
			|| die "فشل تثبيت أدوات بناء صخر"
		rm -rf "$WORK/sakhr-src" "$WORK/sakhr-build"
		git clone --quiet "$SAKHR_REPO" "$WORK/sakhr-src" || die "فشل تنزيل مصدر صخر"
		git -C "$WORK/sakhr-src" checkout --quiet "$SAKHR_REF" || die "فشل اختيار $SAKHR_REF من صخر"
		SAKHR_COMMIT=$(git -C "$WORK/sakhr-src" rev-parse HEAD)
		say "صخر: $SAKHR_REF عند $SAKHR_COMMIT"
		# SAKHR_FILEMANAGER=ON, not AUTO: with the engine on the build machine the
		# file manager must be built, and cmake fails loudly if it is not there
		# instead of quietly shipping an edition whose Files tile opens nothing.
		cmake -S "$WORK/sakhr-src" -B "$WORK/sakhr-build" \
			-DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr \
			-DSAKHR_FILEMANAGER=ON \
			|| die "فشل إعداد بناء صخر"
		cmake --build "$WORK/sakhr-build" --parallel "$(nproc)" || die "فشل بناء صخر"
		DESTDIR="$ROOTDIR" cmake --install "$WORK/sakhr-build" || die "فشل تثبيت صخر في الجذر"
		printf '%s\n' "$SAKHR_COMMIT" > "$ROOTDIR/etc/antar-sakhr-commit"
		[ -x "$ROOTDIR/usr/bin/sakhr-shell" ] || die "sakhr-shell لم يُثبَّت"
		[ -x "$ROOTDIR/usr/bin/sakhr-session" ] || die "sakhr-session لم يُثبَّت"
		# The launcher in the image execs sakhr-store and fails loudly when it is
		# missing. That is a walk that reports a window which did not open; this is a
		# build that says the tree has no store at all. The second is the one we want.
		[ -x "$ROOTDIR/usr/bin/sakhr-store" ] || die "sakhr-store لم يُثبَّت: الصورة ستفتح متجرًا لا وجود له"
		[ -x "$ROOTDIR/usr/bin/sakhr-settings" ] || die "sakhr-settings لم يُثبَّت"
		# Every tile on the desktop opens a program, and a tile that highlights and
		# opens nothing is the defect this edition spent a day killing. The list is
		# read from the tile table itself rather than kept here, so a tile added to
		# the desktop cannot ship without its program and nothing has to be remembered
		# in two places. One grep lists them: sed -n 's/.*Glyph::[A-Za-z]*, "\([a-z0-9-]*\)"},/\1/p'
		# src/desktop/iconcolumn.cpp
		TILES=$(sed -n 's/.*Glyph::[A-Za-z]*, "\([a-z0-9-]*\)"},/\1/p' \
			"$WORK/sakhr-src/src/desktop/iconcolumn.cpp")
		[ -n "$TILES" ] || die "لم أقرأ جدول أيقونات سطح المكتب: الحارس لا يقيس شيئًا"
		for tile in $TILES; do
			if [ "$tile" = sakhr-terminal ]; then
				# The shell resolves this one to whatever terminal the session ships.
				if [ ! -x "$ROOTDIR/usr/bin/qterminal" ] && [ ! -x "$ROOTDIR/usr/bin/konsole" ] \
					&& [ ! -x "$ROOTDIR/usr/bin/foot" ] && [ ! -x "$ROOTDIR/usr/bin/xterm" ]; then
					die "أيقونة الطرفية على سطح المكتب ولا طرفية في الصورة"
				fi
				continue
			fi
			if [ ! -x "$ROOTDIR/usr/bin/$tile" ] && [ ! -x "$ROOTDIR/usr/local/bin/$tile" ]; then
				die "أيقونة $tile على سطح المكتب والبرنامج غير مثبّت في الصورة"
			fi
		done
		say "أيقونات سطح المكتب: لكل واحدة برنامج في الصورة ($TILES)"
		[ -s "$ROOTDIR/usr/share/wayland-sessions/sakhr.desktop" ] || die "مدخل جلسة صخر على Wayland غير موجود"
		[ -s "$ROOTDIR/usr/share/themes/Sakhr/openbox-3/themerc" ] || die "ثيم صخر غير مثبّت"
	fi
	# fastfetch draws image logos by dlopening libchafa.so, while Alpine's
	# chafa-libs package installs only the versioned SONAME. Without this link
	# the logo silently falls back to ASCII art.
	if [ -e "$ROOTDIR/usr/lib/libchafa.so.0" ] && [ ! -e "$ROOTDIR/usr/lib/libchafa.so" ]; then
		ln -s libchafa.so.0 "$ROOTDIR/usr/lib/libchafa.so"
	fi
	# fastfetch also opens ImageMagick by its unversioned name to decode the logo
	# PNG, and the package ships only the versioned library.
	for lib in MagickCore MagickWand; do
		v=$(ls "$ROOTDIR"/usr/lib/lib${lib}-7.Q16HDRI.so.* 2>/dev/null | head -n 1)
		[ -n "$v" ] && [ ! -e "$ROOTDIR/usr/lib/lib${lib}-7.Q16HDRI.so" ] && ln -s "$(basename "$v")" "$ROOTDIR/usr/lib/lib${lib}-7.Q16HDRI.so"
	done
	# Yaru ships nothing for the screenshot entry, so it inherits Tango for the
	# names it lacks instead of falling back to a generic sheet.
	if [ -f "$ROOTDIR/usr/share/icons/Yaru/index.theme" ]; then
		sed -i 's/^Inherits=hicolor$/Inherits=Tango,hicolor/' "$ROOTDIR/usr/share/icons/Yaru/index.theme"
	fi
	# mkimage uses the host apk client for target-release repositories. Trust
	# those signatures on the host by adding the matching official keyring.
	mkdir -p /etc/apk/keys
	cp -a "$ROOTDIR/etc/apk/keys/." /etc/apk/keys/
	# Unmount virtual filesystems before the image is squashed.
	cleanup_root_mounts
	trap - EXIT HUP INT TERM
	cp "$PKGDIR"/*.list "$ROOTDIR/usr/share/antarlinux/packages/"
	# Apply the live config as an overlay on the installed root, without producing an apkovl.
	cp -a "$KIT/overlay/." "$LIVE_OVL/"
	# The live root is what the guest actually runs: the apkovl is not consulted on
	# this image, so an edition's own overlay has to be in the SquashFS. The first
	# home build proved that by booting with the light lxdm.conf and no session
	# wrapper, while its apkovl held both.
	# The directories are named after the edition, not after the mkimage profile:
	# the profile for home is called antarhome and its overlay is overlay-home.
	# The first version of this check looked for overlay-antarhome, found nothing,
	# said nothing, and shipped a home image whose panel, session wrapper and
	# emblem were all missing while the frame looked like a desktop. A missing
	# edition overlay is now a failed build.
	case "$MODE" in
	antarhome) EDITION_OVL="$KIT/overlay-home" ;;
	antarpro) EDITION_OVL="$KIT/overlay-pro" ;;
	*) EDITION_OVL="" ;;
	esac
	if [ -n "$EDITION_OVL" ]; then
		[ -d "$EDITION_OVL" ] || die "طبقة الإصدار غير موجودة: $EDITION_OVL"
		cp -a "$EDITION_OVL/." "$LIVE_OVL/"
		say "طبقة $MODE طُبّقت على الجذر الحيّ من $EDITION_OVL"
		# What makes a home image a home image: the display service, the
		# script that shapes the shell into the Windows 11 layout, the wallpaper he
		# chose, and SDDM selecting the native Wayland session. Any of them missing and the
		# edition boots into a desktop that is not the one he approved.
		[ -x "$LIVE_OVL/etc/init.d/antar-home-display" ] || die "home display service missing"
		# A build that has to explain a session that ends can point the autologin at
		# the traced copy of the same wrapper. The entry exists in every image; only
		# this switch chooses it.
		if [ "${ANTAR_CI_SESSION_TRACE:-0}" = "1" ]; then
			sed -i 's/^Session=.*/Session=sakhr-debug.desktop/' \
				"$LIVE_OVL/etc/sddm.conf.d/10-antarhome-live.conf"
			say "الجلسة المقلَّدة: sakhr-debug.desktop"
		fi
		[ -s "$LIVE_OVL/usr/share/plasma/look-and-feel/org.antarlinux.home/contents/layouts/org.kde.plasma.desktop-layout.js" ] || die "وصف شريط home لم يصل إلى الجذر الحيّ"
		[ -s "$LIVE_OVL/usr/share/backgrounds/antar/00-arabic-green.jpg" ] || die "خلفية home المختارة غير موجودة في الجذر الحيّ"
		# الثلاث طرق إلى الجلسة يجب أن تنتهي إلى الملف نفسه: الصورة الحيّة عبر sddm، وصورة CI عبر
		# antar-session، والنظام المثبَّت عبر lxdm. كان lxdm.conf في home يشير إلى
		# openbox-session، أي مدير نوافذ بلا واجهة: نظام مثبَّت يقلع إلى سطح مكتب فارغ، وكل قراءة
		# أخذناها الليلة من صورة حيّة تصف سطحاً لا يثبّته أحد. البناء يفشل قبل أن يشحن ذلك.
		grep -q '^session=/usr/local/bin/antar-sakhr-x11' "$EDITION_OVL/etc/lxdm/lxdm.conf" \
			|| die "lxdm.conf في home لا يشير إلى جلسة صخر: النظام المثبَّت لن يبدأ الواجهة"
		[ -s "$ROOTDIR/usr/share/wayland-sessions/plasma.desktop" ] || die "Plasma Wayland session missing"
		# بلازما ألباين بلا جلسة X11: الحزمة تحمل startplasma-wayland فقط، فالجلسة
		# Wayland وتحتاج جهاز KMS. الاثنان يُفحصان هنا، لأن غيابهما لا يظهر إلا
		# بعد إقلاع كامل في الضيف.
		# Packages land in ROOTDIR; LIVE_OVL holds only the overlays. Looking in
		# the wrong tree is how the first version of this check failed a good build.
		[ -x "$ROOTDIR/usr/bin/startplasma-wayland" ] || die "startplasma-wayland غير موجود في الجذر (حزمة plasma-workspace)"
		# الشاشة تُطفأ بعد الدخول على شاشة الجهاز الافتراضي: المساعد الذي يطلب
		# من KWin إعادتها ومدخله في التشغيل التلقائي لا بد أن يصلا التنفيذيّين.
		[ -x "$LIVE_OVL/usr/local/bin/antar-display-wake" ] || die "display wake helper missing or not executable"
		[ -s "$LIVE_OVL/etc/xdg/autostart/antar-display-wake.desktop" ] || die "display wake autostart entry missing"
		# The file is virtio-gpu.ko.gz; the module name is virtio_gpu. Both spellings
		# are accepted here so a rename upstream does not fail a good image.
		ls "$ROOTDIR"/lib/modules/*/kernel/drivers/gpu/drm/virtio/virtio[-_]gpu.ko* >/dev/null 2>&1 || die "وحدة virtio-gpu غير موجودة في الجذر"
		# سجل التراخيص: يُولَّد من assets/BACKGROUNDS.manifest ويوضع داخل الصورة،
		# حتى تكون التراخيص مرئية للمستخدم لا في المستودع فقط. نفس الملف يفحصه
		# ci/check-backgrounds.sh، فالصفحة لا يمكن أن تذكر صورة لا تُشحن ولا أن
		# تُسقط صورة تُشحن.
		"$KIT/ci/gen-credits.sh" "$WORK/credits.html" >/dev/null
		install -Dm644 "$WORK/credits.html" "$LIVE_OVL/usr/share/doc/antarlinux/credits.html"
	fi
	# The wallpaper chooser and the pictures it offers. A menu entry that opens a
	# chooser with an empty list is worse than no entry, so both are checked.
	if [ "$MODE" = antar ]; then
		[ -x "$LIVE_OVL/usr/local/bin/antar-choose-wallpaper" ] || die "wallpaper chooser missing or not executable"
		_walls=0
		for _w in "$LIVE_OVL"/usr/share/backgrounds/antar/choices/*.jpg; do
			[ -s "$_w" ] && _walls=$((_walls + 1))
		done
		[ "$_walls" -ge 1 ] || die "no optional wallpapers reached the root"
		say "optional wallpapers in the image: $_walls"
		# The picture the terminal shows. A missing or truncated file would put
		# the penguin fallback in front of a person without saying so.
		for _art in logo-ascii-wide.txt:25 logo-ascii-mid.txt:21; do
			_f=${_art%%:*}; _want=${_art##*:}
			[ -s "$LIVE_OVL/usr/share/antarlinux/$_f" ] || die "terminal logo art $_f missing"
			_got=$(wc -l <"$LIVE_OVL/usr/share/antarlinux/$_f")
			[ "$_got" = "$_want" ] || die "terminal logo art $_f has $_got lines, expected $_want"
		done
		[ -x "$LIVE_OVL/usr/local/bin/antar-set-wallpaper" ] || die "wallpaper helper missing or not executable"
	fi
	# The picture the terminal shows is the same in both editions, so the check is
	# outside the light edition's block: a home image that lost the picture would
	# otherwise build green and show the fallback drawing to a person.
	[ -s "$LIVE_OVL/usr/share/antarlinux/palm-emblem.png" ] || die "palm emblem picture missing"
	[ -s "$LIVE_OVL/usr/share/antarlinux/palm-emblem-plain.png" ] || die "plain palm emblem picture missing"
	[ -s "$LIVE_OVL/usr/share/antarlinux/palm-emblem-filled.png" ] || die "filled palm emblem picture missing"
	[ -s "$LIVE_OVL/usr/share/antarlinux/palm-emblem-plain-short.png" ] || die "home palm picture missing"
	# The shell reads this file for the background it shows when nobody has chosen
	# one. Without it Home falls back to the emblem on black, which is the state
	# this was added to end, so the build stops rather than ship that again.
	[ -s "$LIVE_OVL/usr/share/backgrounds/antar/default-background" ] || die "default-background pointer missing"
	[ -s "$LIVE_OVL/usr/local/bin/antar-welcome" ] || die "welcome missing"
	[ -s "$LIVE_OVL/etc/profile.d/antar-welcome.sh" ] || die "welcome hook missing"
		# Yaru-dark is a second complete icon theme inside the Yaru package, 3 MB,
		# and the desktop is set to Yaru. It is not a separate package, so it is
		# removed here rather than from a list.
		rm -rf "$ROOTDIR/usr/share/icons/Yaru-dark"
	# The OpenCL stack. mesa-rusticl, clang23-libs and libclc are 165 MB of a
	# compiler kept only so Mesa can build OpenCL kernels at run time. Nothing on
	# this image asks for OpenCL, and llvm itself stays because Mesa's drivers
	# link against it. The removal is simulated first: if apk would take anything
	# else with it, the three stay and the build prints why, rather than a trim
	# that quietly breaks a program nobody looked at.
	if [ -x "$ROOTDIR/sbin/apk" ]; then
		# The three arrived as dependencies of a -dev package, so dropping the
		# headers already took them out once; the check starts from whether any
		# of them is installed at all instead of assuming it.
		_ocl_have=$(chroot "$ROOTDIR" /sbin/apk info -e mesa-rusticl clang23-libs libclc 2>/dev/null | wc -l)
		# Both commands report a non-zero status for an answer that is not an
		# error (a package that is absent, a count of zero), and this script runs
		# under set -e, so each one is told that its answer is acceptable.
		_ocl_sim=$(chroot "$ROOTDIR" /sbin/apk del --simulate mesa-rusticl clang23-libs libclc 2>&1 || true)
		_ocl_plan=$(printf '%s\n' "$_ocl_sim" | grep -cE '^\([0-9]+/[0-9]+\)' || true)
		if [ "$_ocl_have" = 0 ]; then
			say "OpenCL stack: none of mesa-rusticl, clang23-libs and libclc is installed"
		elif [ "$_ocl_plan" = 3 ]; then
			chroot "$ROOTDIR" /sbin/apk del mesa-rusticl clang23-libs libclc >/tmp/antar-ocl-del.log 2>&1 || die "OpenCL removal failed: $(tail -n 2 /tmp/antar-ocl-del.log | tr '\n' ' ')"
			chroot "$ROOTDIR" /sbin/apk info -e mesa-rusticl >/dev/null 2>&1 && die "mesa-rusticl still installed after removal"
			say "OpenCL stack removed: $(printf '%s\n' "$_ocl_sim" | grep -oE 'Purging [^ ]+' | awk '{print $2}' | tr '\n' ' ')"
		else
			say "OpenCL stack kept: the plan removes $_ocl_plan packages, not 3: $(printf '%s\n' "$_ocl_sim" | tr '\n' ' ' | cut -c1-300)"
		fi
	fi
	chown -R 0:0 "$LIVE_OVL"
	# No chmod list here on purpose. The overlay is copied with cp -a, so the mode
	# git records is the mode the image gets, and a file that must be executable is
	# marked executable in the tree instead of being named again in this script.
	# The old list here named seven files and silently missed /etc/init.d/lxdm, so
	# the display manager was never executable and the live image never started a
	# session at all.
	# sudo refuses a file that is not 0440, and sudoers.d/antar is a file this
	# project creates rather than one a package installed, so there is no recorded
	# mode to take it from. It is the one entry that has to be named.
	chmod 0440 "$LIVE_OVL/etc/sudoers.d/antar" 2>/dev/null || true	# tty1 is where the recovery message goes when the display never starts, so its
	# login prompt is removed from the live image: a getty respawning over the
	# message would replace the one thing on screen with a prompt nobody can log in
	# to. The other consoles stay as the package left them, and the installed system
	# keeps its own inittab because the installer does not copy this one.
	if [ -f "$ROOTDIR/etc/inittab" ] && grep -q '^tty1::' "$ROOTDIR/etc/inittab"; then
		sed -i 's|^\(tty1::.*\)$|# \1|' "$ROOTDIR/etc/inittab"
		echo "inittab: tty1 login prompt removed, the recovery message owns that console"
	else
		echo 'inittab: no tty1 getty line found to remove; the recovery message may be overwritten' >&2
	fi

	# Everything else that shadows a packaged file takes the mode, owner and group
	# the package database records, derived rather than listed. git knows 644 and
	# 755 only, so 0640 and 0440 cannot be expressed in the tree at all: doas.conf
	# and lxdm.conf were both shipping one bit wider than their packages intend, and
	# the list of files that do this would have grown by one per discovery, which is
	# how the 644 lxdm init script happened in the first place.
	_ovl_acl=$(mktemp)
	awk -F: '
		/^F:/ { dir = substr($0, 3); pending = 0; next }
		/^M:/ { next }
		/^R:/ { file = substr($0, 3); pending = 1; next }
		/^a:/ && pending { print dir "/" file "\t" $2 ":" $3 ":" $4; pending = 0; next }
		/^Z:/ { pending = 0; next }
	' "$ROOTDIR/lib/apk/db/installed" > "$_ovl_acl" 2>/dev/null || true
	_ovl_fixed=0
	while IFS="$(printf '\t')" read -r _rel _want; do
		[ -n "$_rel" ] || continue
		[ -e "$LIVE_OVL/$_rel" ] || continue
		# A symlink has no mode of its own, and chmod would follow it and change
		# whatever it points at. The database records 777 for those, so skipping them
		# is also the only answer that does not touch a file outside this step.
		[ -L "$LIVE_OVL/$_rel" ] && continue
		_wu=${_want%%:*}; _rest=${_want#*:}; _wg=${_rest%%:*}; _wm=${_rest##*:}
		_hu=$(stat -c '%u' "$LIVE_OVL/$_rel" 2>/dev/null || echo '?')
		_hg=$(stat -c '%g' "$LIVE_OVL/$_rel" 2>/dev/null || echo '?')
		_hm=$(stat -c '%a' "$LIVE_OVL/$_rel" 2>/dev/null || echo '?')
		if [ "$_wu:$_wg:$((0$_wm))" = "$_hu:$_hg:$((0$_hm))" ]; then
			continue
		fi
		chown "$_wu:$_wg" "$LIVE_OVL/$_rel"
		chmod "$_wm" "$LIVE_OVL/$_rel"
		_ovl_fixed=$((_ovl_fixed + 1))
		echo "overlay: $_rel takes the package's $_want, not $_hu:$_hg:$_hm"
	done < "$_ovl_acl"
	echo "overlay: $_ovl_fixed of the $(wc -l < "$_ovl_acl" | tr -d ' ') files the package database records were shadowed by the overlay and corrected"
	rm -f "$_ovl_acl"
	# doas is what the desktop's installer entry runs, and it only works setuid
	# root. When it is not, the entry does nothing at all and the only evidence is
	# one line in the application's own log: "doas: not installed setuid". Measured
	# on the image built from this tree, which means the graphical installer has
	# never started from the desktop on any image this repository has produced.
	if [ -f "$ROOTDIR/usr/bin/doas" ]; then
		chmod 4755 "$ROOTDIR/usr/bin/doas"
		case "$(ls -l "$ROOTDIR/usr/bin/doas")" in
		-rws*) echo 'doas: setuid root' ;;
		*) echo 'refusing to build: doas is in the image and not setuid root, so the installer entry cannot run' >&2
		   exit 1 ;;
		esac
	fi
	mkdir -p "$LIVE_OVL/etc/runlevels/boot" "$LIVE_OVL/etc/runlevels/default"
	# mdev is what walks the devices at boot and loads the driver for each one.
	# Without it the guest came up with no network card at all: no interface, no
	# link, and a browser whose first page is "problem loading page". It is in
	# Alpine's default boot runlevel and this list had left it out.
	# A service can come from an installed package (the root) or from the overlay
	# (antar-setup and the fallback monitor), so both trees are consulted.
	svc_exists() { [ -e "$ROOTDIR/etc/init.d/$1" ] || [ -e "$LIVE_OVL/etc/init.d/$1" ]; }
	if [ "$MODE" = antarhome ]; then
		BOOT_SVCS="hostname loopback devfs cgroups udev udev-trigger udev-settle modules"
		# A build that runs the Sakhr session starts it from a service of its own
		# instead of from the display manager: sddm on this image cannot hand a
		# session over (its helper exits before running the session command), and the
		# shape that works is X started by root and the session started as the user.
		# The shipping image keeps the display manager.
		# Which program starts X on the LIVE image. This is a product decision, not a
		# CI switch: the live medium boots straight into the desktop, because a person
		# with a USB stick plugs it in and expects to see the desktop, and the live
		# account has no password to type at a greeter. sddm's autologin is configured
		# and does not work on this image - its helper takes the session and exits, so
		# elogind logs a session for antar, removes it fourteen seconds later, and the
		# greeter appears in its place - so the session service is what starts X.
		# The INSTALLED system is different on purpose: it shows a display manager's
		# greeter, and which one is the installer's business, not this build's - the
		# installer drops this service from the target. One path per image: this one is
		# the live medium's, and it has no greeter at all.
		# ANTAR_CI_DISPLAY_MANAGER=1 builds the display-manager path instead, for the
		# day someone wants to test that road without installing.
		DISPLAY_PATH=session
		[ "${ANTAR_CI_DISPLAY_MANAGER:-0}" = "1" ] && DISPLAY_PATH=manager
		if [ "$DISPLAY_PATH" = "session" ]; then
			DISPLAY_SVCS=antar-session
			# The path the image takes is answered here, in minutes, before anything is
			# published: a wrong flag once produced an image that looked plausible and had
			# no session at all, and the walk spent forty minutes finding out which path
			# had been built.
			[ -x "$LIVE_OVL/etc/init.d/antar-session" ] || die "مسار الجلسة: خدمة antar-session غير موجودة في الطبقة"
			[ -x "$LIVE_OVL/usr/local/bin/antar-sakhr-x11" ] || die "مسار الجلسة: antar-sakhr-x11 غير موجود في الطبقة"
			[ -s "$LIVE_OVL/usr/share/xsessions/sakhr-x11.desktop" ] || die "مسار الجلسة: مدخل جلسة sakhr-x11 غير موجود"
		else
			DISPLAY_SVCS=antar-home-display
			[ -x "$LIVE_OVL/etc/init.d/antar-home-display" ] || die "مسار مدير العرض: خدمة antar-home-display غير موجودة"
			[ -s "$LIVE_OVL/etc/sddm.conf.d/10-antarhome-live.conf" ] || die "مسار مدير العرض: إعداد sddm غير موجود"
		fi
	else
		BOOT_SVCS="hostname loopback devfs cgroups elogind mdev hwdrivers"
		DISPLAY_SVCS="lxdm antar-x-fallback"
	fi
	for svc in $BOOT_SVCS; do
		if ! svc_exists "$svc"; then
			say "خدمة الإقلاع $svc غير موجودة في هذه الشجرة، تُتخطّى"
			continue
		fi
		ln -sf "/etc/init.d/$svc" "$LIVE_OVL/etc/runlevels/boot/$svc"
	done
	# NetworkManager where the edition carries it, dhcpcd otherwise: home needs to
	# join a wireless network from the tray, which dhcpcd cannot do.
	NETSVC=dhcpcd
	svc_exists networkmanager && NETSVC=networkmanager
	say "خدمة الشبكة في هذه النسخة: $NETSVC"
	# polkit is what answers whether the session may reboot or shut down, and the home
	# edition carries it. The light edition does not, and nothing in its set asks it for
	# anything: the store installs through the narrowed sudo rule, power goes through
	# elogind, and no udisks daemon is installed to mount through. Requiring it there
	# stopped every light build on 12 December - a rule about one edition enforced on all
	# of them, and the light edition is the one built for a single-core machine where a
	# daemon added to satisfy a check is a cost paid at every boot.
	REQ_SVCS="antar-setup dnsmasq dbus $NETSVC $DISPLAY_SVCS"
	if [ "$MODE" = antarhome ]; then
		REQ_SVCS="$REQ_SVCS polkit"
	fi
	for svc in $REQ_SVCS; do
		if ! svc_exists "$svc"; then
			die "خدمة التشغيل $svc غير موجودة في الجذر ولا في الطبقة"
		fi
		ln -sf "/etc/init.d/$svc" "$LIVE_OVL/etc/runlevels/default/$svc"
	done
	# CI-only Xorg fallback monitor retries vesa, then fbdev when X is unhealthy.
	# CI-only serial getty is injected into ROOTDIR below before SquashFS; it
	# must not be appended after the root image has already been packed.
	cp -a "$LIVE_OVL/." "$ROOTDIR/"
	if [ "$DISPLAY_PATH" = "session" ]; then
		# sddm carries its own runlevel link from the package; the session service
		# replaces it, so the link has to go or both would start an X server. The
		# live image showed exactly that failure on 13 December: sddm held vt7, the
		# session's own X could not open it, and the machine came up to a black screen.
		rm -f "$ROOTDIR/etc/runlevels/default/sddm"
		say "جلسة صخر: خدمة antar-session بدل مدير العرض (الصورة الحيّة)"
	fi
	# GTK reads an icon theme's cache file when one exists and does not rescan the
	# directories, so an icon this edition adds after the cache was built stays
	# invisible: the start button came up as the generic missing-image sheet while
	# the emblem was sitting in hicolor. Dropping the stale caches makes GTK walk
	# the directories again.
	for theme in hicolor Papirus Papirus-Dark Adwaita; do
		rm -f "$ROOTDIR/usr/share/icons/$theme/icon-theme.cache"
	done
	# One version string for the whole image: the boot menus, the login motd and
	# the terminal banner all read it instead of each carrying its own number.
	ANTAR_VERSION=$(cat "$KIT/VERSION" 2>/dev/null || echo 1.0.2)
	if [ "$MODE" = antarhome ] && [ -n "${ANTAR_IMAGE_VERSION:-}" ]; then
		printf '%s\n' "$ANTAR_IMAGE_VERSION" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+$' || die "invalid Home image version"
		ANTAR_VERSION=$ANTAR_IMAGE_VERSION
	fi
	printf '%s\n' "$ANTAR_VERSION" > "$ROOTDIR/etc/antar-version"
	# Which edition this is, for the few places that draw differently by edition.
	# The terminal's mark is one of them: Home shows the palm without the ring, the
	# light edition shows it ringed, and the welcome reads this file to know which.
	printf '%s\n' "$MODE" > "$ROOTDIR/etc/antar-edition"
	# The system's own name. fastfetch reads this file for the OS line, so without
	# it the one place a person looks first called the system Alpine. ID_LIKE stays
	# alpine because that is true and because a program that asks what family this
	# is should get the family, while NAME and PRETTY_NAME are what a person reads.
	mkdir -p "$ROOTDIR/usr/lib"
	cat > "$ROOTDIR/usr/lib/os-release" <<EOF_OSREL
NAME="AntarLinuxOS"
PRETTY_NAME="AntarLinuxOS $ANTAR_VERSION"
ID=antar
ID_LIKE=alpine
VERSION="$ANTAR_VERSION"
VERSION_ID="$ANTAR_VERSION"
HOME_URL="https://antar-linux-os.github.io/"
DOCUMENTATION_URL="https://antar-linux-os.github.io/"
SUPPORT_URL="https://antar-linux-os.github.io/"
BUG_REPORT_URL="https://github.com/Antar-linux-os/AntarOS-/issues"
PRIVACY_POLICY_URL="https://antar-linux-os.github.io/"
ANSI_COLOR="1;36"
EOF_OSREL
	# The file lives in /usr/lib and /etc carries a link to it, which is the
	# layout os-release(5) asks for: one file, two names, no second copy to drift.
	rm -f "$ROOTDIR/etc/os-release"
	ln -s ../usr/lib/os-release "$ROOTDIR/etc/os-release"
	sed -i "s/^   AntarLinuxOS [0-9][0-9.]* (safe graphics - VESA)/   AntarLinuxOS $ANTAR_VERSION (safe graphics - VESA)/" "$ROOTDIR/etc/motd" 2>/dev/null || true
	# One list of the live customisation set, written from the overlay itself.
	# The installer reads it out of the image, so the installed system gets the
	# same files the live session runs with instead of a hand-written list that
	# silently falls behind whenever something is added to the overlay.
	mkdir -p "$ROOTDIR/usr/share/antarlinux"
	(
		cd "$LIVE_OVL" &&
		find . -mindepth 1 \( -type f -o -type l -o -type d \) -print |
		sed 's|^\./||' | grep -v '^home/' | sort
	) > "$ROOTDIR/usr/share/antarlinux/live-manifest.txt"
	# No battery on the desktop this image targets: the power manager would only
	# pop up a "no battery found" notice at every login. The package stays
	# installed, its autostart entry is disabled.
	# A stub with Hidden=true survives a package reinstall, which a deleted file
	# does not: the notification then reappears at every login.
	printf '%s\n' '[Desktop Entry]' 'Type=Application' 'Name=LXQt Power Management' 'Hidden=true' \
		> "$ROOTDIR/etc/xdg/autostart/lxqt-powermanagement.desktop"
	mkdir -p "$ROOTDIR/home/antar" "$ROOTDIR/root"
	chown -R 1000:1000 "$ROOTDIR/home/antar"
	chmod 700 "$ROOTDIR/root"
	if [ "$MODE" = antarhome ]; then
		# Desktop entries need the actual executable permission. Git
		# stores the executable bit; preserve it through overlay and SquashFS.
		for name in files terminal store firefox; do
			[ -x "$ROOTDIR/home/antar/Desktop/$name.desktop" ] || die "Home shortcut is not executable: $name"
		done
	fi
	# chown clears the setuid and setgid bits on every regular file it touches, on
	# Linux, whether or not the owner actually changes. The blanket chown here
	# included /usr, /bin and /sbin, so it took the s off every program that
	# escalates: doas, passwd, su, mount, ping. That is why the desktop installer
	# entry did nothing at all, with one line in a private log and "no window" in
	# every layer above it. Nothing under those trees is ever owned by anyone but
	# root in this build, so they are not chowned at all.
	chown -R 0:0 "$ROOTDIR/etc" "$ROOTDIR/var" 2>/dev/null || true
	_suid_list=$(find "$ROOTDIR/bin" "$ROOTDIR/sbin" "$ROOTDIR/usr/bin" "$ROOTDIR/usr/sbin" -type f -perm -4000 2>/dev/null | sed "s|^$ROOTDIR||" | sort | tr '\n' ' ')
	echo "setuid check: $(printf '%s\n' $_suid_list | wc -w | tr -d ' ') setuid files in the image:$_suid_list"
	case " $_suid_list " in
	*" /usr/bin/doas "*) : ;;
	*) echo 'refusing to build: /usr/bin/doas is not setuid root, so the desktop installer entry cannot run' >&2
	   exit 1 ;;
	esac
	# The on-disc repository index is signed with the build key. The live system
	# has to trust that key: apk drops an index it cannot verify, and then the
	# installer finds no packages at all on a perfectly good disc. The target
	# inherits this keyring through the overlay setup-disk restores.
	if [ -n "${KEY:-}" ] && [ -f "$KEY.pub" ]; then
		mkdir -p "$ROOTDIR/etc/apk/keys"
		install -m 0644 "$KEY.pub" "$ROOTDIR/etc/apk/keys/"
	fi
	# Install CI-only diagnostics before making SquashFS. They do not enter
	# normal builds because ANTAR_CI_PROBE is only set by the validation workflow.
	if [ "${ANTAR_CI_PROBE:-0}" = "1" ]; then
		install -D -m 0755 "$KIT/ci/antar-ci-guest-probe" "$ROOTDIR/usr/local/bin/antar-ci-guest-probe"
		install -D -m 0755 "$KIT/ci/antar-ci-open-app" "$ROOTDIR/usr/local/bin/antar-ci-open-app"
		install -D -m 0755 "$KIT/ci/antar-ci-terminal" "$ROOTDIR/usr/local/bin/antar-ci-terminal"
		install -D -m 0755 "$KIT/ci/antar-ci-getty" "$ROOTDIR/usr/local/bin/antar-ci-getty"
		install -D -m 0755 "$KIT/ci/antar-ci-sakhr" "$ROOTDIR/usr/local/bin/antar-ci-sakhr"
		install -D -m 0755 "$KIT/ci/antar-ci-session" "$ROOTDIR/usr/local/bin/antar-ci-session"
		install -D -m 0755 "$KIT/ci/antar-ci-install-walk" "$ROOTDIR/usr/local/bin/antar-ci-install-walk"
		install -D -m 0755 "$KIT/ci/antar-ci-wayland-shell" "$ROOTDIR/usr/local/bin/antar-ci-wayland-shell"
		# Which install path the guest should exercise. The probe reads this from
		# the image, because the guest cannot see the runner's environment.
		printf '%s\n' "${ANTAR_CI_INSTALL_MODE:-setup-disk}" > "$ROOTDIR/etc/antar-ci-install-mode"
		# A local copy of our own site, so the CI frame can show our Arabic page
		# in the browser with no network in the guest. CI-only: it never enters a
		# normal build.
		mkdir -p "$ROOTDIR/usr/share/antar-ci-site"
		cp -a "$KIT/ci/site/." "$ROOTDIR/usr/share/antar-ci-site/"
		install -D -m 0644 "$KIT/ci/antar-ci-open-app.desktop" "$ROOTDIR/etc/xdg/autostart/antar-ci-open-app.desktop"
		printf '%s\n' 'ttyS0::respawn:/usr/local/bin/antar-ci-getty' >> "$ROOTDIR/etc/inittab"
		# These are written into the live root by this script, not by the
		# overlay, so the manifest the installer reads has to name them too.
		for p in usr/local/bin/antar-ci-guest-probe usr/local/bin/antar-ci-open-app \
			usr/local/bin/antar-ci-terminal usr/local/bin/antar-ci-getty \
			usr/local/bin/antar-ci-sakhr usr/local/bin/antar-ci-session \
			usr/local/bin/antar-ci-install-walk \
			usr/local/bin/antar-ci-wayland-shell \
			etc/xdg/autostart/antar-ci-open-app.desktop; do
			printf '%s\n' "$p" >> "$ROOTDIR/usr/share/antarlinux/live-manifest.txt"
		done
	fi
	# qtermwidget resolves a colour scheme name against its own compiled-in
	# directory first, so the shipped scheme must live there as well as in the
	# user directory, otherwise every colour falls back to black.
	for scheme_dir in "$ROOTDIR"/usr/share/qtermwidget*/color-schemes; do
		[ -d "$scheme_dir" ] || continue
		install -m 0644 "$ROOTDIR/home/antar/.local/share/qterminal/color-schemes/Antar.colorscheme" \
			"$scheme_dir/Antar.colorscheme"
		case "$scheme_dir" in
		"$ROOTDIR"/*)
			printf '%s\n' "${scheme_dir#"$ROOTDIR"/}/Antar.colorscheme" \
				>> "$ROOTDIR/usr/share/antarlinux/live-manifest.txt"
			;;
		esac
	done
	# Remove package/index caches from the live root; the installed package
	# database and trusted keys remain available for normal online updates.
	rm -rf "$ROOTDIR/var/cache/apk"/* "$ROOTDIR/etc/apk/cache"/* 2>/dev/null || true
	# Keep installed system able to access official repositories after boot.
	printf '%s\n' "$REPO/main" "$REPO/community" > "$ROOTDIR/etc/apk/repositories"
	# The owner asked for the languages nobody here would use to be dropped
	# (2026-12-11). The agreed set is Arabic first, then English, French and
	# German; every Plasma component and most applications ship all of them, so
	# the rest is text nobody reads. The C locale and the keyboard data are not
	# touched: xkeyboard-config-lang carries layouts, not translations.
	_loc_kept=0
	_loc_dropped=0
	for _l in "$ROOTDIR"/usr/share/locale/*; do
		[ -d "$_l" ] || continue
		case "${_l##*/}" in
		ar|ar_*|en|en_*|fr|fr_*|de|de_*|C|C.*|POSIX) _loc_kept=$((_loc_kept + 1)) ;;
		*)
			rm -rf "$_l"
			_loc_dropped=$((_loc_dropped + 1))
			;;
		esac
	done
	# Qt keeps its translations outside the locale tree, one file per module and
	# language, named like qtbase_ar.qm: the language is the last field after the
	# underscore, so it is read from there rather than from the start of the name.
	# Reading it from the start would delete every Qt translation, Arabic included.
	for _q in "$ROOTDIR"/usr/share/qt6/translations/*.qm "$ROOTDIR"/usr/share/qt5/translations/*.qm; do
		[ -e "$_q" ] || continue
		_q_lang=${_q%.qm}
		_q_lang=${_q_lang##*_}
		case "$_q_lang" in
		ar|en|fr|de) ;;
		*) rm -f "$_q" ;;
		esac
	done
	# konsole's Arabic catalogue is machine-translated where a person looks first:
	# its toolbar calls a tab «لسان» (a tongue), and every menu item is an
	# imperative - «حرر» for Edit, «اعرض» for View, «احفظ» for Save - so the menus
	# read as commands rather than as names. A terminal is the first application a
	# person opens, and an Arabic distribution that shows that is not promising
	# Arabic quality.
	#
	# konsole is a KDE application: its strings come from KI18n, which reads a
	# gettext catalogue, so the file that has to change is
	# /usr/share/locale/ar/LC_MESSAGES/konsole.mo and not a Qt .qm. Which of the two
	# this image actually carries is read here rather than assumed - the first
	# attempt looked only for konsole_ar.qm, found nothing, and failed the build.
	# Either way there is exactly one catalogue per domain and language, so a second
	# file laid beside it is never read: the entries are merged into konsole's own
	# catalogue and it is compiled back over the original.
	#
	# The tools that read and write those formats are not in the image, so they are
	# installed into the build chroot under a virtual package name and removed with
	# it. Every step that can fail quietly - a merge that matched nothing, a
	# compile that wrote nothing - is checked against the compiled file afterwards,
	# because an unmerged catalogue looks exactly like a merged one.
	_ko_po=$KIT/konsole-ar-overrides.po
	# The light edition has no konsole at all: it ships qterminal, whose own Arabic
	# comes from qterminal-lang. Requiring a konsole catalogue there stopped every
	# light build at this step, which is a check failing on a program the image does
	# not contain rather than on anything being wrong with it.
	if [ -f "$_ko_po" ] && [ ! -x "$ROOTDIR/usr/bin/konsole" ]; then
		say "konsole not in this edition: no Arabic catalogue to merge"
		_ko_po=
	fi
	if [ -f "$_ko_po" ]; then
		_ko_mo=$ROOTDIR/usr/share/locale/ar/LC_MESSAGES/konsole.mo
		_ko_qm=
		for _q in "$ROOTDIR"/usr/share/qt6/translations/konsole_ar.qm \
			"$ROOTDIR"/usr/share/qt5/translations/konsole_ar.qm; do
			if [ -e "$_q" ]; then _ko_qm=$_q; break; fi
		done
		if [ -e "$_ko_mo" ]; then
			_ko_kind=mo
			_ko_file=$_ko_mo
		elif [ -n "$_ko_qm" ]; then
			_ko_kind=qm
			_ko_file=$_ko_qm
		else
			# Neither of the two places guessed above had it, so the tree is asked
			# where the catalogue is rather than the build assuming a layout: this
			# step failed twice on a path that was assumed and never read.
			_ko_file=$(find "$ROOTDIR/usr/share" -maxdepth 6 \
				\( -name 'konsole_ar.mo' -o -name 'konsole.mo' -o -name 'konsole_ar.qm' \) \
				2>/dev/null | head -n 1)
			if [ -n "$_ko_file" ]; then
				case "$_ko_file" in
				*.mo) _ko_kind=mo ;;
				*) _ko_kind=qm ;;
				esac
			else
				say "konsole catalogues found: $(find "$ROOTDIR/usr/share" -maxdepth 6 -name 'konsole*' 2>/dev/null | head -n 10 | tr '\n' ' ')"
				die "لا كتالوج عربي لـ konsole في الصورة: بحث في usr/share عن konsole.mo وkonsole_ar.qm بلا نتيجة"
			fi
		fi
		_ko_tools=no
		if [ "$_ko_kind" = mo ]; then
			_ko_pkgs="gettext"
		else
			_ko_pkgs="qt6-linguist qt6-l10n-tools"
		fi
		for _p in $_ko_pkgs; do
			if chroot "$ROOTDIR" apk add --no-cache --virtual .antar-linguist "$_p" >/dev/null 2>&1; then
				_ko_tools=$_p
				break
			fi
		done
		if [ "$_ko_tools" = no ]; then
			die "أدوات الترجمة غير متوفرة: المطلوب لدمج عربية konsole ($_ko_kind): $_ko_pkgs"
		fi
		cp "$_ko_po" "$ROOTDIR/tmp/antar-ko-overrides.po"
		if [ "$_ko_kind" = mo ]; then
			chroot "$ROOTDIR" msgunfmt "${_ko_file#$ROOTDIR}" -o /tmp/antar-ko-base.po \
				|| die "msgunfmt فشل في قراءة ${_ko_file#$ROOTDIR}"
		else
			chroot "$ROOTDIR" lconvert -i "${_ko_file#$ROOTDIR}" -o /tmp/antar-ko-base.po \
				|| die "lconvert فشل في قراءة ${_ko_file#$ROOTDIR}"
		fi
		python3 - "$ROOTDIR/tmp/antar-ko-base.po" "$ROOTDIR/tmp/antar-ko-overrides.po" \
			"$ROOTDIR/tmp/antar-ko-merged.po" <<'PYMERGE' || die "دمج عربية konsole فشل"
import sys

def read(path):
    entries, cur = [], None
    for raw in open(path, encoding='utf-8'):
        line = raw.rstrip('\n')
        if not line.strip():
            if cur is not None:
                entries.append(cur)
                cur = None
            continue
        if cur is None:
            cur = {'head': [], 'fields': []}
        if line.startswith('#'):
            cur['head'].append(line)
            continue
        if line.startswith('"'):
            cur['fields'][-1][1].append(line)
            continue
        key, _, val = line.partition(' ')
        cur['fields'].append([key, [val] if val else []])
    if cur is not None:
        entries.append(cur)
    return entries

def text(segs):
    out = ''
    for seg in segs:
        seg = seg.strip()
        if seg.startswith('"') and seg.endswith('"'):
            seg = seg[1:-1]
        out += seg.replace('\\"', '"').replace('\\n', '\n').replace('\\\\', '\\')
    return out

def key(entry):
    ctx = mid = None
    for k, v in entry['fields']:
        if k == 'msgctxt':
            ctx = text(v)
        elif k == 'msgid':
            mid = text(v)
    return (ctx, mid)

base = read(sys.argv[1])
over = read(sys.argv[2])
index = {}
for i, e in enumerate(base):
    k = key(e)
    if k[1] is not None:
        index[k] = i
replaced = added = 0
for e in over:
    k = key(e)
    # The header carries the catalogue's own metadata, which lconvert wrote from
    # the compiled file: leave it alone and only replace real strings.
    if not k[1]:
        continue
    src = None
    for kk, vv in e['fields']:
        if kk == 'msgstr':
            src = vv
    if not src:
        continue
    if k in index:
        tgt = base[index[k]]
        for f in tgt['fields']:
            if f[0] == 'msgstr':
                f[1] = src
        replaced += 1
    else:
        base.append(e)
        added += 1
with open(sys.argv[3], 'w', encoding='utf-8') as out:
    for e in base:
        if e['head']:
            out.write('\n'.join(e['head']) + '\n')
        for k, v in e['fields']:
            out.write(k + (' ' + '\n'.join(v) if v else '') + '\n')
        out.write('\n')
print('replaced=%d added=%d' % (replaced, added))
PYMERGE
		if [ "$_ko_kind" = mo ]; then
			chroot "$ROOTDIR" msgfmt /tmp/antar-ko-merged.po -o "${_ko_file#$ROOTDIR}" \
				|| die "msgfmt فشل في كتابة ${_ko_file#$ROOTDIR}"
			chroot "$ROOTDIR" msgunfmt "${_ko_file#$ROOTDIR}" -o /tmp/antar-ko-check.po \
				|| die "msgunfmt فشل في قراءة ${_ko_file#$ROOTDIR} بعد الدمج"
		else
			_ko_counts=$(chroot "$ROOTDIR" lrelease /tmp/antar-ko-merged.po -qm "${_ko_file#$ROOTDIR}" 2>&1 | tr '\n' ' ')
			case "$_ko_counts" in
			*"Generated"*) ;;
			*) die "lrelease لم يكتب ${_ko_file#$ROOTDIR}: $_ko_counts" ;;
			esac
			chroot "$ROOTDIR" lconvert -i "${_ko_file#$ROOTDIR}" -o /tmp/antar-ko-check.po \
				|| die "lconvert فشل في قراءة ${_ko_file#$ROOTDIR} بعد الدمج"
		fi
		# The compiled file, read back. A merge that matched nothing writes a valid
		# catalogue and the compile prints its usual summary, so every string of ours
		# is looked for in the file konsole will actually load.
		python3 - "$ROOTDIR/tmp/antar-ko-check.po" "$_ko_po" <<'PYVERIFY' || die "عربية konsole: الإدخالات لم تصل إلى الملف المُصرَّف"
import sys

def read(path):
    entries, cur = [], None
    for raw in open(path, encoding='utf-8'):
        line = raw.rstrip('\n')
        if not line.strip():
            if cur is not None:
                entries.append(cur)
                cur = None
            continue
        if cur is None:
            cur = {'head': [], 'fields': []}
        if line.startswith('#'):
            cur['head'].append(line)
            continue
        if line.startswith('"'):
            cur['fields'][-1][1].append(line)
            continue
        key, _, val = line.partition(' ')
        cur['fields'].append([key, [val] if val else []])
    if cur is not None:
        entries.append(cur)
    return entries

def text(segs):
    out = ''
    for seg in segs:
        seg = seg.strip()
        if seg.startswith('"') and seg.endswith('"'):
            seg = seg[1:-1]
        out += seg.replace('\\"', '"').replace('\\n', '\n').replace('\\\\', '\\')
    return out

def table(path):
    out = {}
    for e in read(path):
        ctx = mid = msgstr = None
        for k, v in e['fields']:
            if k == 'msgctxt':
                ctx = text(v)
            elif k == 'msgid':
                mid = text(v)
            elif k == 'msgstr':
                msgstr = text(v)
        if mid:
            out[(ctx, mid)] = msgstr
    return out

compiled = table(sys.argv[1])
wanted = table(sys.argv[2])
bad = []
for key, val in wanted.items():
    if not key[1]:
        continue
    if compiled.get(key) != val:
        bad.append((key[1], val, compiled.get(key)))
for mid, want, got in bad:
    print('NOT IN THE COMPILED FILE: %r wanted %r got %r' % (mid, want, got))
print('checked=%d wrong=%d' % (len(wanted) - 1, len(bad)))
sys.exit(1 if bad else 0)
PYVERIFY
		chroot "$ROOTDIR" apk del .antar-linguist >/dev/null 2>&1 || true
		rm -f "$ROOTDIR/tmp/antar-ko-base.po" "$ROOTDIR/tmp/antar-ko-overrides.po" \
			"$ROOTDIR/tmp/antar-ko-merged.po" "$ROOTDIR/tmp/antar-ko-check.po"
		say "konsole Arabic merged into ${_ko_file#$ROOTDIR} (${_ko_kind}, ${_ko_tools})"
	fi
	say "locales kept: $_loc_kept, removed: $_loc_dropped"
	say "Live root source tree size: $(du -sh "$ROOTDIR" | awk '{print $1}')"
	mksquashfs "$ROOTDIR" "$ROOTFS" -noappend -comp xz -b 1M
	say "Live root SquashFS size: $(stat -c %s "$ROOTFS") bytes"
	# The install entry in the desktop runs doas, and doas refuses to run unless
	# its setuid bit is set. That bit is easy to lose to a later chown, which is
	# exactly what happened once: the image shipped with an install entry that
	# did nothing when clicked. Check the produced image, not the intent, and
	# fail the build instead of shipping it.
	# sudo lost its bit to the same chown, and the live session's sudo and the
	# store's install path both need it, so both are checked in the image.
	for su in doas sudo; do
		if ! unsquashfs -ll "$ROOTFS" 2>/dev/null | grep -q "^-rws.*usr/bin/$su\$"; then
			say "FAIL: usr/bin/$su is not setuid inside $ROOTFS"
			unsquashfs -ll "$ROOTFS" 2>/dev/null | grep "usr/bin/$su" || true
			die "الصورة تحمل $su بلا بت setuid: رفع الصلاحية في الجلسة الحية لن يعمل"
		fi
		say "تحقق: $su داخل الصورة يحمل بت setuid"
	done
	export ANTAR_ROOTFS="$ROOTFS"
	# Intercept the mkinitfs invocation used by update-kernel. It always passes
	# -b ROOTFS, so install the custom init at mkinitfs's compiled datadir path
	# inside that exact temporary root before its initfs_base copies /init.
	REAL_MKINITFS=$(command -v mkinitfs)
	[ -n "$REAL_MKINITFS" ] || { echo "mkinitfs missing" >&2; exit 1; }
	mkdir -p "$KIT/bin"
	cat > "$KIT/bin/mkinitfs" <<'SHIM'
#!/bin/sh
set -e
REAL_MKINITFS="__REAL_MKINITFS__"
BASEDIR=
PREV=
for arg do
  if [ "$PREV" = basedir ]; then BASEDIR=$arg; PREV=; continue; fi
  case "$arg" in -b) PREV=basedir;; esac
done
if [ -n "$BASEDIR" ] && [ -n "$ANTAR_INIT" ]; then
  mkdir -p "$BASEDIR/usr/share/mkinitfs"
  sed "s/@VERSION@/3.15.0-r0/g" "$ANTAR_INIT" > "$BASEDIR/usr/share/mkinitfs/initramfs-init"
  grep -q 'ANTAR_LIVE_SQUASHFS_INIT_V1' "$BASEDIR/usr/share/mkinitfs/initramfs-init"
  exec "$REAL_MKINITFS" -i "$BASEDIR/usr/share/mkinitfs/initramfs-init" -P "$ANTAR_KIT/config/mkinitfs/features.d" "$@"
fi
exec "$REAL_MKINITFS" "$@"
SHIM
	sed -i "s|__REAL_MKINITFS__|$REAL_MKINITFS|" "$KIT/bin/mkinitfs"
	chmod +x "$KIT/bin/mkinitfs"
	export ANTAR_INIT="$KIT/initramfs-init-antar.in"
	export ANTAR_KIT="$KIT"
	export PATH="$KIT/bin:$PATH"
	# The initramfs is built against update-kernel's temporary ROOTFS, not ROOTDIR.
	# The wrapper adds our feature directory explicitly with mkinitfs -P.
	grep -q 'ANTAR_LIVE_SQUASHFS_INIT_V1' "$ANTAR_INIT" || die "custom init marker missing from source"
	# The committed workflow verifies the finished ISO by mounting it, extracting
	# its initramfs, and checking the marker plus root image before QEMU.
	# dhcpcd is enabled on purpose: it takes the lease and writes resolv.conf, so the
	# installed system comes up with an address and working name resolution. The
	# store and the browser both need that, and neither works without it.
	rm -f "$ROOTDIR/etc/runlevels/default/networking"
	cp -a "$LIVE_OVL/etc/runlevels/." "$ROOTDIR/etc/runlevels/"
	# No serial shell is added after SquashFS creation. CI-only instrumentation
	# has already been injected above, before mksquashfs.

fi

say "بدء بناء الصورة. على بنتيوم 4 قد يأخذ هذا ساعات. اتركه يعمل ولا تقطعه."
"$KIT/scripts/mkimage.sh" \
	--tag "$TAG" \
	--arch "$ARCH" \
	--profile "$MODE" \
	--outdir "$OUT" \
	--workdir "$WORK" \
	--repository "$REPO/main" \
	--repository "$REPO/community"

# The GitHub workflow verifies the completed ISO from the host runner. Mounting
# loopback ISO files from inside the Docker build container is not supported by
# the hosted runner, so keep this container step limited to producing the ISO.
ISO=$(find "$OUT" -maxdepth 1 -name '*.iso' -print -quit)
[ -n "$ISO" ] || die "لم يتم إنشاء ملف ISO"
IMAGE=$(find "$WORK" -maxdepth 1 -type d -name 'image-*' -print -quit)
if [ -n "$IMAGE" ]; then
	# The packages the installer reads off the disc are the other half of the ISO.
	# They are not always under the image directory, and measuring the wrong path
	# printed 117 KB for a repository of a gigabyte.
	_apks=$(find "$WORK" -maxdepth 3 -type d -name apks -print 2>/dev/null | head -n 1)
	say "ISO components: apk repository=$(du -sb "${_apks:-$IMAGE/apks}" | awk '{print $1}') bytes at ${_apks:-none}, boot=$(du -sb "$IMAGE/boot" | awk '{print $1}') bytes"
	# Where the ISO's bytes actually go. An ISO close to the 2 GiB ceiling has to
	# be explainable from the log, not guessed at.
	say "largest ISO entries:"
	du -sbL "$IMAGE"/* 2>/dev/null | sort -n | tail -6 | while read -r _b _p; do
		say "  $_b $_p"
	done
	# What the finished ISO actually holds, dereferenced, so a size that cannot be
	# explained by the tree above shows up as a duplicate instead of a mystery.
	say "boot tree:"
	du -sbL "$IMAGE"/boot/* 2>/dev/null | sort -n | while read -r _b _p; do
		say "  $_b $_p"
	done
	# The composition above is the evidence for the size. An earlier attempt to
	# list the largest files inside the ISO parsed xorriso's own listing wrongly
	# and printed ones, so it is gone rather than kept as a number that cannot
	# be trusted.
	# syslinux draws the BIOS boot menu only with menu.c32 present, and without a
	# menu the safe-graphics entry cannot be chosen on a BIOS machine. mkimage
	# does not copy that module, so the profile adds it; this checks that the
	# addition survived into the tree the ISO is made from.
	if [ ! -s "$IMAGE/boot/syslinux/menu.c32" ]; then
		die "menu.c32 غير موجود في شجرة الإقلاع: قائمة BIOS لن تُرسم"
	fi
	if ! grep -q '^UI menu.c32' "$IMAGE/boot/syslinux/syslinux.cfg" 2>/dev/null; then
		die "syslinux.cfg بلا سطر UI: قائمة BIOS لن تُرسم"
	fi
	say "تحقق: menu.c32 موجود وقائمة BIOS مطلوبة في syslinux.cfg"
fi

# A measured breakdown of where the image's bytes go, written next to the
# build so the numbers come from this image and not from memory. Every line
# in it carries the command that produced it.
# Only antarlinux-kit is mounted into the build container, so the report lands in
# out/ and the workflow copies it into evidence/ on the host.
EVIDENCE_DIR="$KIT/out"
mkdir -p "$EVIDENCE_DIR" 2>/dev/null || true
sh "$KIT/ci/size-breakdown.sh" "$ROOTDIR" "$ISO" "$ROOTFS" > "$EVIDENCE_DIR/size-breakdown.txt" 2>&1 ||
	say "تعذّر كتابة تفصيل الأحجام"
say "تفصيل الأحجام: $EVIDENCE_DIR/size-breakdown.txt"

say "انتهى البناء. الملف الناتج:"
ls -l "$OUT"/*.iso

# GitHub refuses a release asset of 2 GiB or more. Home may now be larger than
# that, so the image is published as parts under the limit, with a checksum for
# each and one line that puts them back together. The whole ISO stays on disk:
# it is what the boot test runs.
if [ "$MODE" = antarhome ]; then
	ISO_BYTES=$(stat -c %s "$ISO")
	if [ "$ISO_BYTES" -ge 2147483648 ]; then
		rm -f "$OUT"/*.part-* "$OUT"/SHA256SUMS-parts.txt "$OUT"/REJOIN.txt
		# 1900 MiB per part keeps every asset clear of the 2 GiB limit. BusyBox
		# split has no -d, so the parts are cut with dd: the build container is
		# Alpine, and a GNU-only option here failed the whole run after the ISO
		# was already finished.
		PART_MB=1900
		PART_BYTES=$((PART_MB * 1048576))
		PARTS=$(( (ISO_BYTES + PART_BYTES - 1) / PART_BYTES ))
		PART_INDEX=0
		while [ "$PART_INDEX" -lt "$PARTS" ]; do
			OUTPART=$(printf '%s.part-%02d' "$ISO" "$PART_INDEX")
			dd if="$ISO" of="$OUTPART" bs=1048576 skip=$((PART_INDEX * PART_MB)) count=$PART_MB 2>/dev/null ||
				die "فشل تقسيم الصورة إلى أجزاء"
			PART_INDEX=$((PART_INDEX + 1))
		done
		# The split is only useful if it is correct: every part under the limit
		# GitHub enforces, and the parts adding up to the image they came from.
		for part in "$ISO".part-*; do
			[ "$(stat -c %s "$part")" -lt 2147483648 ] || die "جزء أكبر من حد GitHub: $part"
		done
		[ "$(cat "$ISO".part-* | wc -c)" -eq "$ISO_BYTES" ] || die "مجموع الأجزاء لا يساوي حجم الصورة"
		say "قُسّمت الصورة إلى $PARTS أجزاء، كل جزء تحت 2 GiB، ومجموعها حجم الصورة نفسه"
		( cd "$OUT" && sha256sum *.part-* > SHA256SUMS-parts.txt )
		{
			echo "AntarLinuxOS home is published as parts because GitHub refuses a single file of 2 GiB or more."
			echo "Rejoin them into one ISO and check it:"
			echo "  cat $(basename "$ISO").part-* > $(basename "$ISO")"
			echo "  sha256sum -c SHA256SUMS-parts.txt"
			echo "Whole image: $ISO_BYTES bytes, sha256 $(sha256sum "$ISO" | cut -d' ' -f1)"
		} > "$OUT/REJOIN.txt"
		say "الصورة أكبر من 2 GiB: قُسّمت إلى أجزاء"
		ls -l "$OUT"/*.part-* "$OUT"/SHA256SUMS-parts.txt "$OUT"/REJOIN.txt
	fi
fi
