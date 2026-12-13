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

# Build the ordinary live system once into an installed root, then squash it.
# At boot mkinitfs mounts this read-only root from the ISO; it does not install
# packages into RAM. Runtime writes use a tmpfs overlay only.
if [ "$MODE" = antar ]; then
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
	LIVE_PKGS=$(for f in milestone1 installer drivers target; do sed -e 's/#.*//' -e '/^[[:space:]]*$/d' "$KIT/packages/$f.list"; done | sort -u | tr '\n' ' ')
	chroot "$ROOTDIR" /sbin/apk add --no-progress $LIVE_PKGS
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
	cp "$KIT"/packages/*.list "$ROOTDIR/usr/share/antarlinux/packages/"
	# Apply the live config as an overlay on the installed root, without producing an apkovl.
	cp -a "$KIT/overlay/." "$LIVE_OVL/"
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
	mkdir -p "$LIVE_OVL/etc/runlevels/boot" "$LIVE_OVL/etc/runlevels/default"
	for svc in hostname loopback devfs cgroups elogind; do ln -sf "/etc/init.d/$svc" "$LIVE_OVL/etc/runlevels/boot/$svc"; done
	for svc in antar-setup dnsmasq dbus lxdm antar-x-fallback dhcpcd; do ln -sf "/etc/init.d/$svc" "$LIVE_OVL/etc/runlevels/default/$svc"; done
	# CI-only Xorg fallback monitor retries vesa, then fbdev when X is unhealthy.
	# CI-only serial getty is injected into ROOTDIR below before SquashFS; it
	# must not be appended after the root image has already been packed.
	cp -a "$LIVE_OVL/." "$ROOTDIR/"
	# One version string for the whole image: the boot menus, the login motd and
	# the terminal banner all read it instead of each carrying its own number.
	ANTAR_VERSION=$(cat "$KIT/VERSION" 2>/dev/null || echo 1.0.2)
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
	# A file that carries a shebang and is not executable is invisible at build
	# time and fatal at boot: OpenRC skips a non-executable init script without a
	# word, so the service it names never runs and the machine comes up without
	# it. That is exactly how the display manager was lost. The paths below are the
	# ones this project ships into; anything of ours that starts with #! must be
	# executable or the build stops here.
	# Only directories that exist are scanned: find exits non-zero for a path that
	# is not there, and under set -e that killed the build with no message at all,
	# which is the same silent failure this check exists to remove.
	SCANDIRS=''
	for d in etc/init.d etc/local.d usr/local/bin usr/local/sbin; do
		[ -d "$ROOTDIR/$d" ] && SCANDIRS="$SCANDIRS $ROOTDIR/$d"
	done
	BADEXEC=$(find $SCANDIRS -type f ! -perm -u+x -exec grep -l -m1 '^#!' {} + 2>/dev/null || true)
	if [ -n "$BADEXEC" ]; then
		echo 'refusing to build: these files carry a shebang but are not executable:' >&2
		echo "$BADEXEC" >&2
		exit 1
	fi
	echo 'every script this project ships is executable'
	# Every package in the image that the repositories give a language catalogue
	# must carry that catalogue. This reads the image's own package database, not
	# the lists: a list says what somebody meant to install, the database says what
	# a user gets, and tonight they disagreed by seventeen packages. A desktop that
	# says it is Arabic and opens its installer, editor and archive manager with
	# English chrome is not half translated, it is broken in the place a person
	# looks first, so this fails the build rather than reporting a count.
	_inst=$(mktemp); _avail=$(mktemp)
	sed -n 's/^P://p' "$ROOTDIR/lib/apk/db/installed" 2>/dev/null | sort -u > "$_inst"
	apk search -q '*-lang' 2>/dev/null | sed 's/-[0-9][0-9.]*-r[0-9]*$//' | sort -u > "$_avail"
	_lang_missing=''; _lang_checked=0
	while read -r _p; do
		if ! grep -qx "$_p-lang" "$_avail"; then continue; fi
		_lang_checked=$((_lang_checked + 1))
		if grep -qx "$_p-lang" "$_inst"; then continue; fi
		_lang_missing="$_lang_missing $_p"
	done < "$_inst"
	rm -f "$_inst" "$_avail"
	echo "lang check: lang_missing=$(printf '%s\n' $_lang_missing | wc -w | tr -d ' ') of $_lang_checked packages that have a catalogue"
	if [ -n "$_lang_missing" ]; then
		echo "refusing to build: the repositories have a language catalogue for these installed packages and the image does not carry it:$_lang_missing" >&2
		exit 1
	fi
	# The claim this project makes is Arabic, not "has a catalogue": a package can
	# ship a -lang with no Arabic in it, and then its chrome is still English while
	# the check above is green. Compare the Arabic catalogues with every catalogue
	# in the image and print the number that cannot speak Arabic, with the size the
	# catalogues added, because every build has to stay inside one ISO under 2 GB.
	_all_mo=$(mktemp); _ar_mo=$(mktemp)
	ls "$ROOTDIR"/usr/share/locale/*/LC_MESSAGES/*.mo 2>/dev/null | sed 's|.*/||' | sort -u > "$_all_mo"
	ls "$ROOTDIR"/usr/share/locale/ar/LC_MESSAGES/*.mo 2>/dev/null | sed 's|.*/||' | sort -u > "$_ar_mo"
	_no_ar=$(comm -23 "$_all_mo" "$_ar_mo" | tr '\n' ' ')
	echo "arabic check: ar_missing=$(printf '%s\n' $_no_ar | wc -w | tr -d ' ') of $(wc -l < "$_all_mo" | tr -d ' ') catalogues in the image have no Arabic; arabic_catalogues=$(wc -l < "$_ar_mo" | tr -d ' '); locale size=$(du -sh "$ROOTDIR/usr/share/locale" 2>/dev/null | cut -f1)"
	if [ -n "$_no_ar" ]; then
		echo "catalogues without Arabic:$_no_ar" >&2
	fi
	# The list is a maintained reading, not a stderr line nobody keeps: it goes to a
	# file beside the ISO so the roadmap entry can be updated from a run's numbers
	# instead of from anyone's memory.
	{
		echo "arabic coverage, $(date -u +%Y-%m-%dT%H:%M:%SZ)"
		echo "ar_missing=$(printf '%s\n' $_no_ar | wc -w | tr -d ' ') of $(wc -l < "$_all_mo" 2>/dev/null || echo 0)"
		printf '%s\n' $_no_ar | sed '/^$/d'
	} > "$KIT/out/lang-gaps.txt" 2>/dev/null || true
	rm -f "$_all_mo" "$_ar_mo"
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
	# Modes, owners and groups, for every file the package database describes with
	# a non-default one. apk records F:<dir>, M:<dir acl>, then R:<name> and, only
	# when the file's acl is not the default, a:<uid>:<gid>:<mode> with the mode in
	# octal. Reading M: as a file's mode is what made the first version of this
	# check print "0 of 0": M: is the directory's own acl, the file's is a:.
	_dbdump=$(mktemp)
	awk 'BEGIN { RS="\n\n" } /(^|\n)P:doas(\n|$)/ { print; exit }' "$ROOTDIR/lib/apk/db/installed" > "$_dbdump" 2>/dev/null || true
	_acl=$(mktemp)
	awk -F: '
		/^F:/ { dir = substr($0, 3); pending = 0; next }
		/^M:/ { next }
		/^R:/ { file = substr($0, 3); pending = 1; next }
		/^a:/ && pending { print dir "/" file "\t" $2 ":" $3 ":" $4; pending = 0; next }
		/^Z:/ { pending = 0; next }
	' "$ROOTDIR/lib/apk/db/installed" > "$_acl" 2>/dev/null || true
	_acl_checked=0; _acl_bad_n=0; _acl_bad=''
	while IFS="$(printf '\t')" read -r _rel _want; do
		[ -n "$_rel" ] || continue
		_acl_checked=$((_acl_checked + 1))
		# The path needs its separator: the first version joined the root and the
		# relative name without one, so every single file read as missing and the
		# check reported 64529 differences out of 16121 files. A count larger than
		# the population is the check telling on itself.
		_have=$(stat -c '%u:%g:%a' "$ROOTDIR/$_rel" 2>/dev/null || echo 'missing')
		_wu=${_want%%:*}; _rest=${_want#*:}; _wg=${_rest%%:*}; _wm=${_rest##*:}
		_hu=${_have%%:*}; _rest=${_have#*:}; _hg=${_rest%%:*}; _hm=${_rest##*:}
		if [ "$_wu" = "$_hu" ] && [ "$_wg" = "$_hg" ] && [ $((0$_wm)) -eq $((0$_hm)) ] 2>/dev/null; then
			continue
		fi
		_acl_bad_n=$((_acl_bad_n + 1))
		_acl_bad="$_acl_bad $_rel(want $_want have $_have)"
	done < "$_acl"
	# Counted, not counted by words: each entry is five words, which is how the
	# first version printed more differences than files it had looked at.
	echo "mode check: $_acl_bad_n of $_acl_checked files with a recorded acl do not match the database"
	# A small number here is correct, not suspicious: apk writes a: only for files
	# whose acl is not the default, so the population is exactly the unusual ones,
	# setuid and setgid and non-root, and doas lives in it. Zero is not small, it is
	# the parser having found nothing, and it must say so instead of passing.
	if [ "$_acl_checked" -eq 0 ]; then
		echo 'refusing to build: the package database yielded no file acl to compare, so this check measured nothing' >&2
		cat "$_dbdump" >&2
		exit 1
	fi
	if [ -n "$_acl_bad" ]; then
		echo "mode check: these differ from what the package database records:$_acl_bad" >&2
		echo '--- doas as the database records it:' >&2
		cat "$_dbdump" >&2
		echo '--- end of doas' >&2
		# A diagnostic build may ask for the image anyway, to answer a question this
		# check cannot: whether the installer opens a window. Such a build says so in
		# its own log, and it cannot gate a merge: the blocking build stays red until
		# the differences are explained. The zero case above is not exempt, because a
		# check that measured nothing has no result to wave through.
		if [ "${ANTAR_CI_MODE_CHECK_WARN:-0}" = "1" ]; then
			echo 'mode check: continuing because ANTAR_CI_MODE_CHECK_WARN=1 asked for the image despite these differences; this build cannot gate a merge' >&2
		else
			exit 1
		fi
	fi
	rm -f "$_acl" "$_dbdump"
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
	if [ "${ANTAR_CI_PROBE:-0}" != "1" ]; then
		# The other half of the rule: a shipping image must not carry the harness
		# at all, not even by accident. If a file named antar-ci is in the tree,
		# the build stops here rather than shipping a probe to someone's machine.
		LEAK=$(find "$ROOTDIR" -name 'antar-ci*' 2>/dev/null)
		if [ -n "$LEAK" ]; then
			echo "refusing to build a shipping image that carries the CI harness:" >&2
			echo "$LEAK" >&2
			exit 1
		fi
		if grep -q 'antar-ci-getty' "$ROOTDIR/etc/inittab" 2>/dev/null; then
			echo 'refusing to build a shipping image whose inittab starts a CI getty' >&2
			exit 1
		fi
		echo 'shipping image: no CI harness in the tree'
	fi
	if [ "${ANTAR_CI_PROBE:-0}" = "1" ]; then
		install -D -m 0755 "$KIT/ci/antar-ci-guest-probe" "$ROOTDIR/usr/local/bin/antar-ci-guest-probe"
		install -D -m 0755 "$KIT/ci/antar-ci-open-app" "$ROOTDIR/usr/local/bin/antar-ci-open-app"
		install -D -m 0755 "$KIT/ci/antar-ci-terminal" "$ROOTDIR/usr/local/bin/antar-ci-terminal"
		install -D -m 0755 "$KIT/ci/antar-ci-getty" "$ROOTDIR/usr/local/bin/antar-ci-getty"
		install -D -m 0755 "$KIT/ci/antar-ci-install-walk" "$ROOTDIR/usr/local/bin/antar-ci-install-walk"
		install -D -m 0755 "$KIT/ci/antar-ci-first-boot-report" "$ROOTDIR/usr/local/bin/antar-ci-first-boot-report"
		printf '%s\n' "$(cat "$KIT/VERSION" 2>/dev/null || echo unknown)" >"$ROOTDIR/etc/antar-ci-version"
		install -D -m 0644 "$KIT/ci/antar-ci-open-app.desktop" "$ROOTDIR/etc/xdg/autostart/antar-ci-open-app.desktop"
		printf '%s\n' 'ttyS0::respawn:/usr/local/bin/antar-ci-getty' >> "$ROOTDIR/etc/inittab"
		# These are written into the live root by this script, not by the
		# overlay, so the manifest the installer reads has to name them too.
		for p in usr/local/bin/antar-ci-guest-probe usr/local/bin/antar-ci-open-app \
			usr/local/bin/antar-ci-terminal usr/local/bin/antar-ci-getty \
			usr/local/bin/antar-ci-install-walk \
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
	say "Live root source tree size: $(du -sh "$ROOTDIR" | awk '{print $1}')"
	mksquashfs "$ROOTDIR" "$ROOTFS" -noappend -comp xz -b 128K
	say "Live root SquashFS size: $(stat -c %s "$ROOTFS") bytes"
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
fi

say "انتهى البناء. الملف الناتج:"
ls -l "$OUT"/*.iso
