#!/bin/sh
# Size breakdown of a built image, measured from the root it was built from and
# from the ISO it became. Every number is printed with the command that
# produced it, so none of them is a guess. Where a number cannot be measured,
# the line says so instead of estimating.
#
# Usage: size-breakdown.sh ROOTDIR ISO [SQUASHFS]
set -u

ROOT=${1:?rootfs directory}
ISO=${2:?iso path}
SQUASH=${3:-}

say() { printf '%s\n' "$*"; }
bytes() { du -sk "$1" 2>/dev/null | awk '{printf "%.0f", $1 * 1024}'; }
installed_db="$ROOT/lib/apk/db/installed"

say "=== sizes"
say "iso_bytes: $(stat -c %s "$ISO")   [stat -c %s $ISO]"
if [ -n "$SQUASH" ] && [ -f "$SQUASH" ]; then
	say "squashfs_bytes: $(stat -c %s "$SQUASH")   [stat -c %s $SQUASH]"
fi
say "root_tree_bytes: $(bytes "$ROOT")   [du -sk $ROOT]"
say "root_files: $(find "$ROOT" | wc -l)   [find $ROOT | wc -l]"

# A real ext4 holding exactly this tree, when the build container can make one:
# that is the installed-to-disk figure, not an estimate of it.
if command -v mkfs.ext4 >/dev/null 2>&1 && command -v mount >/dev/null 2>&1; then
	_tree=$(bytes "$ROOT")
	_img=/tmp/antar-installed-size.ext4
	_mnt=/tmp/antar-installed-size.mnt
	rm -f "$_img"; mkdir -p "$_mnt"
	_blocks=$(( (_tree / 4096) + (_tree / 4096 / 20) + 4096 ))
	if dd if=/dev/zero of="$_img" bs=4096 count="$_blocks" 2>/dev/null &&
		mkfs.ext4 -q -F -O ^metadata_csum_seed,^64bit "$_img" >/dev/null 2>&1 &&
		mount -o loop "$_img" "$_mnt" 2>/dev/null; then
		( cd "$ROOT" && tar -cf - . ) | ( cd "$_mnt" && tar -xf - ) 2>/dev/null
		say "installed_to_disk_bytes: $(bytes "$_mnt")   [tree written into a fresh ext4, du -sk on the mount]"
		say "installed_fs_bytes: $(stat -c %s "$_img")   [the ext4 image holding the tree]"
		umount "$_mnt" 2>/dev/null
	else
		say "installed_to_disk_bytes: not measured (no loop mount in this container)"
	fi
	rm -f "$_img"; rmdir "$_mnt" 2>/dev/null
else
	say "installed_to_disk_bytes: not measured (mkfs.ext4 is not in the build container)"
fi

if [ -f "$installed_db" ]; then
	say ""
	say "=== packages"
	awk -F: '/^P:/{p=substr($0,3)} /^I:/{printf "%12d %s\n", substr($0,3), p}' "$installed_db" | sort -rn > /tmp/antar-pkgs.txt
	say "packages_installed: $(wc -l < /tmp/antar-pkgs.txt)   [stanzas in $installed_db]"
	say "packages_total_bytes: $(awk '{s+=$1} END{print s+0}' /tmp/antar-pkgs.txt)   [sum of the I: fields]"
	say "top20_by_installed_size:"
	head -20 /tmp/antar-pkgs.txt | while read -r _s _p; do say "  $_s $_p"; done
fi

say ""
say "=== directories"
say "top_level:"
for _d in "$ROOT"/*; do
	[ -d "$_d" ] || continue
	printf '%12d %s\n' "$(bytes "$_d")" "${_d#$ROOT}"
done | sort -rn | head -10
say "under_usr:"
for _d in "$ROOT"/usr/*; do
	[ -d "$_d" ] || continue
	printf '%12d %s\n' "$(bytes "$_d")" "${_d#$ROOT}"
done | sort -rn | head -10

say ""
say "=== interface chain"
for _p in usr/lib/qt6 usr/lib/lxqt usr/share/lxqt usr/share/icons usr/share/fonts \
	usr/share/themes usr/share/openbox usr/share/plasma usr/lib/kf6 \
	usr/local/bin/sakhr-shell usr/share/sakhr-shell usr/local/bin/antar-store \
	usr/share/antarlinux usr/share/lxqt/themes; do
	if [ -e "$ROOT/$_p" ]; then
		printf '%12d /%s\n' "$(bytes "$ROOT/$_p")" "$_p"
	else
		say "           - /$_p (not present in this edition)"
	fi
done
say "qt6_libraries_bytes: $(ls -l "$ROOT"/usr/lib/libQt6*.so.6* 2>/dev/null | awk '{s+=$5} END{print s+0}')   [sum of /usr/lib/libQt6*.so.6*]"
say "qt6_library_count: $(ls "$ROOT"/usr/lib/libQt6*.so.6* 2>/dev/null | wc -l)"
say "font_files: $(find "$ROOT/usr/share/fonts" -type f 2>/dev/null | wc -l)   [find $ROOT/usr/share/fonts -type f]"

say ""
say "=== candidates for removal"
say "icon_themes:"
for _d in "$ROOT"/usr/share/icons/*; do
	[ -d "$_d" ] || continue
	printf '%12d %s\n' "$(bytes "$_d")" "${_d#$ROOT}"
done | sort -rn
for _p in usr/share/doc usr/share/man usr/include usr/share/locale usr/share/i18n \
	var/cache/apk usr/share/qt6/doc usr/share/gtk-doc; do
	if [ -e "$ROOT/$_p" ]; then
		printf '%12d /%s\n' "$(bytes "$ROOT/$_p")" "$_p"
	else
		say "           - /$_p (not present)"
	fi
done
say "locale_dirs: $(ls "$ROOT"/usr/share/locale 2>/dev/null | wc -l)   [ls $ROOT/usr/share/locale]"
if [ -f "$installed_db" ]; then
	say "who_pulls_the_trim_candidates:"
# An empty answer used to mean two different things: no package requires it, or
# the package is not installed at all. The two read the same in a report and one
# of them had me looking for a dependency that did not exist, so they are now
# printed apart.
for _p in mesa-rusticl clang23-libs libclc flite tango-icon-theme adwaita-icon-theme sof-firmware; do
	if apk --root "$ROOT" info -e "$_p" >/dev/null 2>&1; then
		_dep=$(apk --root "$ROOT" info -r "$_p" 2>/dev/null | tr '\n' ' ')
		printf '  %-20s installed, required by: %s\n' "$_p" "${_dep:-nothing}"
	else
		printf '  %-20s not installed\n' "$_p"
	fi
done
say "dev_and_doc_packages:"
	awk -F: '/^P:/{p=substr($0,3)} /^I:/{i=substr($0,3); if (p ~ /-(dev|doc)$/) printf "%12d %s\n", i, p}' "$installed_db" | sort -rn | head -15
fi
