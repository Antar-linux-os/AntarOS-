#!/bin/sh
set -eux
# Runs inside a privileged Alpine CI container with /repo mounted at /repo.
apk add --no-progress bash curl xorriso util-linux e2fsprogs cpio gzip file python3 apk-tools
cd /repo
sh antarlinux-kit.txt
chmod +x antarlinux-kit/overlay/usr/local/bin/antar-installer*
chmod +x antarlinux-kit/overlay/usr/local/bin/antar-store antarlinux-kit/overlay/usr/local/bin/antar-preflight
# Build the real image with the same Alpine builder as the normal workflow.
apk add --no-progress bash
ANTAR_ARCH=${ANTAR_ARCH:-x86_64} ANTAR_MODE=antar bash antarlinux-kit/build.sh
echo '== locate generated ISO'
ISO=$(ls antarlinux-kit/out/*.iso | head -1)
test -n "$ISO"
mkdir -p /tmp/iso /tmp/initrd-root /tmp/rootfs
echo '== mount ISO'
mount -o loop,ro "$ISO" /tmp/iso
echo '== find on-disc APKINDEX'
REPO=$(find /tmp/iso -name APKINDEX.tar.gz | sed 's#/APKINDEX.tar.gz$##' | grep "/apks/${ANTAR_ARCH:-x86_64}$" | head -1)
echo "REPO=$REPO"
test -n "$REPO"
INITRD=/tmp/iso/boot/initramfs-lts
test -r "$INITRD"
file "$INITRD"
mkdir -p /tmp/rootfs
cd /tmp/initrd-root
gzip -dc "$INITRD" | cpio -idm --quiet
cd /repo
mkdir -p /tmp/rootfs/media/cdrom /tmp/rootfs/tmp /tmp/rootfs/etc/apk/keys
cp -a /etc/apk/keys/. /tmp/rootfs/etc/apk/keys/
mount --bind /tmp/iso /tmp/rootfs/media/cdrom
# The initramfs contains boot plumbing. Reconstruct the live root by installing
# its exact APK world from the signed disc repo, then apply the project overlay.
for f in antarlinux-kit/packages/milestone1.list antarlinux-kit/packages/installer.list; do sed -e 's/#.*//' -e '/^[[:space:]]*$/d' "$f"; done | sort -u >/tmp/live-world
printf '%s\n' "$(cat /tmp/live-world)" >/tmp/rootfs/etc/apk/world
apk --root /tmp/rootfs --initdb --arch "${ANTAR_ARCH:-x86_64}" --keys-dir /tmp/rootfs/etc/apk/keys --repository /tmp/iso/apks add --no-progress $(cat /tmp/live-world) alpine-conf
cp -a antarlinux-kit/overlay/. /tmp/rootfs/
mkdir -p /tmp/rootfs/usr/share/antarlinux/packages
cp antarlinux-kit/packages/*.list /tmp/rootfs/usr/share/antarlinux/packages/
# For deterministic local package transaction/store query checks, use the exact signed
# on-disc Alpine index only. The user-facing store's online network path is checked separately.
cat >/tmp/rootfs/etc/apk/repositories <<'REPOS'
/media/cdrom/apks
REPOS

mount --bind /dev /tmp/rootfs/dev
mount -t proc proc /tmp/rootfs/proc
mount -t sysfs sys /tmp/rootfs/sys
echo '== 1. antar-preflight rejects /dev/us by disk name'
set +e
chroot /tmp/rootfs env ANTAR_REPO=/media/cdrom/apks /usr/local/bin/antar-preflight /dev/us firefox >/tmp/preflight-invalid.out 2>&1
RC=$?
set -e
test "$RC" -ne 0
grep -F 'Target disk is missing or not a block device: /dev/us' /tmp/preflight-invalid.out
echo 'PASS: /dev/us exits non-zero and names the missing target disk.'
echo '== 2. antar-preflight accepts valid loopback disk'
truncate -s 10G /tmp/installer-test-loop.img
LOOP=$(losetup -f)
losetup "$LOOP" /tmp/installer-test-loop.img
trap 'losetup -d "$LOOP" 2>/dev/null || true' EXIT
chroot /tmp/rootfs env ANTAR_REPO=/media/cdrom/apks /usr/local/bin/antar-preflight "$LOOP" firefox | tee /tmp/preflight-valid.out
grep -F "PASS: preflight succeeded for $LOOP" /tmp/preflight-valid.out
echo '== 3. antar-store plain search for v against local signed disc index'
chroot /tmp/rootfs env ANTAR_STORE_OFFLINE=1 ANTAR_REPO=/media/cdrom/apks /usr/local/bin/antar-store --search v >/tmp/store-query.txt 2>/tmp/store-query.err || { cat /tmp/store-query.err; exit 1; }
test -s /tmp/store-query.txt
python3 - <<'PYQUERY'
from pathlib import Path
rows=[x for x in Path('/tmp/store-query.txt').read_text().splitlines() if x.strip()]
assert rows, 'store search returned no rows'
print('PASS: antar-store plain search v returned',len(rows),'rows from local signed disc index; first rows:')
for row in rows[:3]: print(row)
PYQUERY
echo '== 4. install htop into loopback target and verify'
truncate -s 2G /tmp/test.img
mkfs.ext4 -F /tmp/test.img
mkdir -p /tmp/rootfs/mnt/test-root
mount -o loop /tmp/test.img /tmp/rootfs/mnt/test-root
mkdir -p /tmp/rootfs/mnt/test-root/etc/apk/keys
cp -a /tmp/rootfs/etc/apk/keys/. /tmp/rootfs/mnt/test-root/etc/apk/keys/
chroot /tmp/rootfs apk --root /mnt/test-root --initdb --arch "${ANTAR_ARCH:-x86_64}" --keys-dir /mnt/test-root/etc/apk/keys --repository /media/cdrom/apks add --no-progress htop
chroot /tmp/rootfs apk --root /mnt/test-root info -e htop
umount /tmp/rootfs/mnt/test-root
echo 'PASS: htop installed and verified in loopback target from signed disc repository.'
echo '== 5. installed Sakhr payload: the stamp is earned, not assumed'
INS=/repo/antarlinux-kit/overlay/usr/local/bin/antar-installer
VT=/tmp/sakhr-verify
rm -rf "$VT"
mkdir -p "$VT/live/usr/bin" "$VT/live/usr/local/bin" "$VT/live/usr/share/xsessions" \
	"$VT/live/usr/share/antarlinux" "$VT/live/etc"
for f in usr/bin/sakhr-shell usr/bin/sakhr-session usr/bin/sakhr-store usr/local/bin/antar-sakhr-x11; do
	printf 'payload %s\n' "$f" >"$VT/live/$f"
	chmod 0755 "$VT/live/$f"
done
printf '[Desktop Entry]\nExec=/usr/local/bin/antar-sakhr-x11\n' >"$VT/live/usr/share/xsessions/sakhr-x11.desktop"
printf '0123456789abcdef0123456789abcdef01234567\n' >"$VT/live/etc/antar-sakhr-commit"
printf '%s\n' usr/bin/sakhr-shell usr/bin/sakhr-session usr/bin/sakhr-store \
	usr/local/bin/antar-sakhr-x11 usr/share/xsessions/sakhr-x11.desktop \
	>"$VT/live/usr/share/antarlinux/sakhr-install-manifest.txt"
mk_target() {
	rm -rf "$1"
	mkdir -p "$1/etc/init.d"
	cp -a "$VT/live/." "$1/"
	printf '#!/bin/sh\n' >"$1/etc/init.d/antar-home-display"
	chmod +x "$1/etc/init.d/antar-home-display"
}
verify_target() {
	set +e
	sh "$INS" --verify-sakhr-target "$1" "$VT/live" >"$VT/out.txt" 2>&1
	RC=$?
	set -e
	cat "$VT/out.txt"
}
mk_target "$VT/good"
verify_target "$VT/good"
test "$RC" -eq 0
grep -F 'VERIFIED SAKHR PAYLOAD: 5 files match the live image; revision 0123456789abcdef0123456789abcdef01234567' "$VT/out.txt"
test "$(cat "$VT/good/etc/antar-sakhr-commit")" = 0123456789abcdef0123456789abcdef01234567
echo 'PASS: a complete matching payload earns the commit stamp.'
mk_target "$VT/noshell"
rm -f "$VT/noshell/usr/bin/sakhr-shell"
verify_target "$VT/noshell"
test "$RC" -ne 0
grep -F 'exists but /usr/bin/sakhr-shell is missing or not executable' "$VT/out.txt"
test ! -e "$VT/noshell/etc/antar-sakhr-commit"
echo 'PASS: a session entry whose binary is absent fails the install and leaves no stamp.'
mk_target "$VT/tampered"
printf 'extra\n' >>"$VT/tampered/usr/bin/sakhr-store"
verify_target "$VT/tampered"
test "$RC" -ne 0
grep -F 'does not match the live image: usr/bin/sakhr-store' "$VT/out.txt"
test ! -e "$VT/tampered/etc/antar-sakhr-commit"
echo 'PASS: a target file that differs from the live image fails the install and leaves no stamp.'
mk_target "$VT/nolist"
rm -f "$VT/live/usr/share/antarlinux/sakhr-install-manifest.txt"
verify_target "$VT/nolist"
test "$RC" -ne 0
grep -F 'carries no Sakhr install list' "$VT/out.txt"
test ! -e "$VT/nolist/etc/antar-sakhr-commit"
echo 'PASS: no live install list fails the install rather than copying a guess.'
echo "All requested CI checks passed for ${ANTAR_ARCH:-x86_64} using the local signed disc package index. Official-network repo query, live VM boot, and peak RAM measurement were not exercised."
