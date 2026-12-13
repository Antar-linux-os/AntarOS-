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
SAKHR_REF=${SAKHR_REF:-6d8b490944857487b8c696167e50d39e027b997b}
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
		apk add --no-progress cmake make g++ qt6-qtbase-dev qt6-qtbase-x11 qt6-qtwayland \
			libx11-dev git \
			|| die "فشل تثبيت أدوات بناء صخر"
		rm -rf "$WORK/sakhr-src" "$WORK/sakhr-build"
		git clone --quiet "$SAKHR_REPO" "$WORK/sakhr-src" || die "فشل تنزيل مصدر صخر"
		git -C "$WORK/sakhr-src" checkout --quiet "$SAKHR_REF" || die "فشل اختيار $SAKHR_REF من صخر"
		SAKHR_COMMIT=$(git -C "$WORK/sakhr-src" rev-parse HEAD)
		say "صخر: $SAKHR_REF عند $SAKHR_COMMIT"
		cmake -S "$WORK/sakhr-src" -B "$WORK/sakhr-build" \
			-DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr \
			|| die "فشل إعداد بناء صخر"
		cmake --build "$WORK/sakhr-build" --parallel "$(nproc)" || die "فشل بناء صخر"
		DESTDIR="$ROOTDIR" cmake --install "$WORK/sakhr-build" || die "فشل تثبيت صخر في الجذر"
		# setup-disk rebuilds from APKs. Retain exactly the paths CMake installed
		# so the Home installer can carry them into its offline target.
		cmake_manifest="$WORK/sakhr-build/install_manifest.txt"
		[ -s "$cmake_manifest" ] || die "CMake did not produce a Sakhr install manifest"
		: > "$WORK/sakhr-installed-files"
		while IFS= read -r path || [ -n "$path" ]; do
			case "$path" in
				"$ROOTDIR"/usr/*) path=${path#"$ROOTDIR"/} ;;
				/usr/*) path=${path#/} ;;
				*) die "Unexpected CMake Sakhr install path: $path" ;;
			esac
			case "/$path/" in */../*|*/./*|*//*) die "Invalid CMake Sakhr install path: $path" ;; esac
			[ -f "$ROOTDIR/$path" ] || die "CMake Sakhr payload missing from live root: $path"
			printf '%s\n' "$path" >> "$WORK/sakhr-installed-files"
		done < "$cmake_manifest"
		[ -s "$WORK/sakhr-installed-files" ] || die "CMake Sakhr install manifest yielded no files"
		[ -x "$ROOTDIR/usr/bin/sakhr-shell" ] || die "sakhr-shell لم يُثبَّت"
		[ -x "$ROOTDIR/usr/bin/sakhr-session" ] || die "sakhr-session لم يُثبَّت"
		# The launcher in the image execs sakhr-store and fails loudly when it is
		# missing. That is a walk that reports a window which did not open; this is a
		# build that says the tree has no store at all. The second is the one we want.
		[ -x "$ROOTDIR/usr/bin/sakhr-store" ] || die "sakhr-store لم يُثبَّت: الصورة ستفتح متجرًا لا وجود له"
		[ -x "$ROOTDIR/usr/bin/sakhr-settings" ] || die "sakhr-settings لم يُثبَّت"
		printf '%s\n' "$SAKHR_COMMIT" > "$ROOTDIR/etc/antar-sakhr-commit"
		# The file manager is built only when libfm-qt6 is on the build machine, and
		# this image does not carry it yet (SAKHR_FILEMANAGER=AUTO, OFF without it).
		# A guard here would fail every build for a component Home does not ship, so
		# it says which of the two happened instead of choosing for the walker.
		# The file manager is not optional in the end: it is what makes this a desktop
		# rather than a menu. The day it is meant to ship, this becomes two changes,
		# in this order: libfm-qt6 in the image's package list, then this guard a die.
		# Until then the soft line below is the honest state, and it is not the fix.
		if [ -x "$ROOTDIR/usr/bin/sakhr-filemanager" ]; then
			say "مدير الملفات: sakhr-filemanager مثبّت"
		else
			say "مدير الملفات: غير مبني (libfm-qt6 غير موجود، و SAKHR_FILEMANAGER=AUTO)"
		fi
		[ -s "$ROOTDIR/usr/share/wayland-sessions/sakhr.desktop" ] || die "مدخل جلسة صخر على Wayland غير موجود"
		[ -s "$ROOTDIR/usr/share/themes/Sakhr/openbox-3/themerc" ] || die "ثيم صخر غير مثبّت"
		# The Breeze SDDM theme asks for its words through KDE's i18nd in the
		# plasma-desktop-sddm-theme domain, and Alpine's Arabic for that domain
		# uses words a Windows user does not know ("أسبِت" for Hibernate,
		# "علِّق" for Sleep, "كلمة السرّ" for Password). Merge our wording into the
		# packaged catalogue, prove the words are in the compiled result, and list
		# the file as a live override so the installer copies it over the copy the
		# packages put on the target: setup-disk installs from the disc's APKs, so
		# a change made only in the live root never reaches the installed system.
		: > "$WORK/live-overrides"
		_lf_mo="$ROOTDIR/usr/share/locale/ar/LC_MESSAGES/plasma-desktop-sddm-theme.mo"
		[ -s "$_lf_mo" ] || die "كتالوج ترجمة واجهة SDDM غير موجود: plasma-desktop-lang"
		apk add --no-progress gettext python3 >>"$WORK/theme-lang.log" 2>&1 || die "فشل تثبيت أدوات الترجمة"
		msgunfmt "$_lf_mo" -o "$WORK/sddm-packaged.po" || die "فشل قراءة كتالوج ترجمة SDDM"
		# msgcat, not cat: the packaged catalogue already defines every one of these
		# msgids, so appending would be a duplicate definition. Ours comes first, so
		# our wording wins and anything we do not mention keeps its packaged Arabic.
		msgcat --use-first "$KIT/data/sddm-theme-ar.po" "$WORK/sddm-packaged.po" -o "$WORK/sddm-theme-ar.po" || die "فشل دمج ترجمة واجهة SDDM"
		msgfmt -o "$WORK/sddm-theme-ar.mo" "$WORK/sddm-theme-ar.po" || die "فشل تجميع ترجمة واجهة SDDM"
		python3 - "$WORK/sddm-theme-ar.mo" <<'PYEOF' || die "ترجمة واجهة SDDM العربية ناقصة"
import gettext, sys
cat = gettext.GNUTranslations(open(sys.argv[1], 'rb'))._catalog
wanted = [("@info:placeholder in textfield", "Password"),
          ("@info:placeholder in textfield", "Username"),
          ("@action:button", "Log In"),
          ("@action:button Accessible name", "Log in"),
          ("@action:button", "Restart"),
          ("@action:button", "Shut Down"),
          ("@action:button Suspend to RAM", "Sleep"),
          ("Suspend to disk", "Hibernate"),
          ("@action:button For switching to a username and password prompt", "Other…"),
          ("@action:button", "List Users"),
          ("@action:button opens sessions menu %1 is current", "Desktop Session: %1"),
          ("@action:button opens layout chooser %1 is current", "Keyboard Layout: %1"),
          ("@info:status", "Caps Lock is on"),
          ("@info:status", "Login Failed"),
          ("@info:usagetip", "Type in Username and Password"),
          ("Button to show/hide virtual keyboard", "Virtual Keyboard")]
missing = []
for ctx, msgid in wanted:
    value = cat.get(ctx + "\x04" + msgid, "")
    if not any('\u0600' <= ch <= '\u06ff' for ch in value):
        missing.append(ctx + ": " + msgid)
print("sddm greeter arabic:", len(wanted) - len(missing), "of", len(wanted), "strings")
for item in missing:
    print("still English:", item)
sys.exit(1 if missing else 0)
PYEOF
		install -m 0644 "$WORK/sddm-theme-ar.mo" "$_lf_mo"
		printf '%s\n' "${_lf_mo#"$ROOTDIR"/}" >> "$WORK/live-overrides"
		say "ترجمة واجهة SDDM العربية مدمجة: $_lf_mo"
		say "ترجمة واجهة SDDM العربية مدمجة: $_lf_mo"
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
	fi
	# سجل التراخيص: يُولَّد من assets/BACKGROUNDS.manifest ويوضع داخل الصورة،
	# حتى تكون التراخيص مرئية للمستخدم لا في المستودع فقط.
	"$KIT/ci/gen-credits.sh" "$WORK/credits.html" >/dev/null
	install -Dm644 "$WORK/credits.html" "$LIVE_OVL/usr/share/doc/antarlinux/credits.html"

	chown -R 0:0 "$LIVE_OVL"
	chmod 0755 "$LIVE_OVL/etc/init.d/antar-setup" "$LIVE_OVL/etc/init.d/antar-x-fallback" "$LIVE_OVL/usr/local/bin/antar-x-fallback-monitor" "$LIVE_OVL/usr/local/bin/antar-store" "$LIVE_OVL/usr/local/bin/antar-installer" "$LIVE_OVL/usr/local/bin/antar-installer-legacy" "$LIVE_OVL/usr/local/bin/antar-preflight" "$LIVE_OVL/usr/local/bin/antar-sound"
	chmod 0755 "$KIT/overlay/etc/init.d/antar-x-fallback" "$KIT/overlay/usr/local/bin/antar-x-fallback-monitor"
	chmod 0440 "$LIVE_OVL/etc/sudoers.d/antar" 2>/dev/null || true
	chmod 0640 "$LIVE_OVL/etc/doas.conf" 2>/dev/null || true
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
		if [ "${ANTAR_CI_SAKHR_SESSION:-0}" = "1" ]; then
			DISPLAY_SVCS=antar-session
			# The flag picks the path the image takes, and a wrong flag produced an
			# image that looked plausible and had no session at all: the walk spent
			# forty minutes to find out which path had been built. The build answers
			# that here instead, in ten minutes, before anything is published.
			[ -x "$LIVE_OVL/etc/init.d/antar-session" ] || die "sakhr_session=1 لكن خدمة antar-session غير موجودة في الطبقة"
			[ -x "$LIVE_OVL/usr/local/bin/antar-sakhr-x11" ] || die "sakhr_session=1 لكن antar-sakhr-x11 غير موجود في الطبقة"
			[ -s "$LIVE_OVL/usr/share/xsessions/sakhr-x11.desktop" ] || die "sakhr_session=1 لكن مدخل جلسة sakhr-x11 غير موجود"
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
	for svc in antar-setup dnsmasq dbus polkit "$NETSVC" $DISPLAY_SVCS; do
		if ! svc_exists "$svc"; then
			die "خدمة التشغيل $svc غير موجودة في الجذر ولا في الطبقة"
		fi
		ln -sf "/etc/init.d/$svc" "$LIVE_OVL/etc/runlevels/default/$svc"
	done
	# CI-only Xorg fallback monitor retries vesa, then fbdev when X is unhealthy.
	# CI-only serial getty is injected into ROOTDIR below before SquashFS; it
	# must not be appended after the root image has already been packed.
	cp -a "$LIVE_OVL/." "$ROOTDIR/"
	if [ "${ANTAR_CI_SAKHR_SESSION:-0}" = "1" ]; then
		# sddm carries its own runlevel link from the package; the session service
		# replaces it, so the link has to go or both would start an X server.
		rm -f "$ROOTDIR/etc/runlevels/default/sddm"
		say "جلسة صخر: خدمة antar-session بدل مدير العرض"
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
	if [ "$MODE" = antarhome ]; then
		install -m 0644 "$WORK/sakhr-installed-files" "$ROOTDIR/usr/share/antarlinux/sakhr-install-manifest.txt"
		# Files this build changed after their packages were made. setup-disk
		# installs from the disc's APKs, so these have to be copied over the
		# packaged copies on the target; the installer reads this list.
		[ -s "$WORK/live-overrides" ] || die "قائمة تجاوزات الصورة فارغة: لا شيء سيصل إلى النظام المثبَّت"
		install -m 0644 "$WORK/live-overrides" "$ROOTDIR/usr/share/antarlinux/live-overrides.txt"
		cat "$WORK/sakhr-installed-files" >> "$ROOTDIR/usr/share/antarlinux/live-manifest.txt"
	fi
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
	# Overlay files were normalized before copying. Keep APK-installed owners
	# and mode bits, including the system D-Bus helper and daemon state dirs.
	# Alpine installs doas without the setuid bit, and doas refuses to run
	# without it ("doas: not installed setuid"). Every entry that starts the
	# installer from the desktop runs it through doas as the live user, so
	# without the bit the install entry in the menu does nothing at all. This
	# has to come after the chown above: chown clears the setuid bit on every
	# file it touches, so a chmod before it is the same as no chmod at all, which
	# is what the first attempt at this fix did. The rules in etc/doas.conf stay
	# as they are: wheel may run the installer as root and nothing else.
	chmod u+s "$ROOTDIR/usr/bin/doas" 2>/dev/null || true
	# The same chown cleared sudo's setuid bit, and sudo refuses to run without
	# it: "sudo: /usr/bin/sudo must be owned by uid 0 and have the setuid bit
	# set". Every sudo in the live session failed, including the store's own
	# install path (sudo -A apk), while the description promised sudo. The
	# installed system gets sudo from its own package, so this is the live root.
	chmod u+s "$ROOTDIR/usr/bin/sudo" 2>/dev/null || true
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
	say "ISO components: apk repository=$(du -sb "$IMAGE/apks" | awk '{print $1}') bytes, boot=$(du -sb "$IMAGE/boot" | awk '{print $1}') bytes"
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
