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
# ANTAR_CI_PROBE=1 puts the CI harness inside the image: the serial getty that
# starts the install walk, and the probe that runs it. Without it the ISO boots
# and nothing in it can ever report what happened, which is how the walk "ran"
# for 45 minutes without a single marker. A shipping build does not set it.
# ANTAR_BOOT_TIMEOUT=300: the CI image holds its boot menu for thirty seconds so the
# runner can choose the safe-graphics entry by pressing Down and Enter. A shipping
# build keeps the profile's ten seconds.
# ANTAR_BOOT_PROMPT=1 as well: the loader then accepts a typed label name, which is how
# the runner chooses the safe-graphics entry when the drawn menu does not appear.
ANTAR_ARCH=${ANTAR_ARCH:-x86_64} ANTAR_MODE=antar ANTAR_CI_PROBE=1 ANTAR_BOOT_TIMEOUT=300 ANTAR_BOOT_PROMPT=1 bash antarlinux-kit/build.sh
echo '== locate generated ISO'
ISO=$(ls antarlinux-kit/out/*.iso | head -1)
test -n "$ISO"
mkdir -p /tmp/iso /tmp/initrd-root /tmp/rootfs
echo '== mount ISO'
mount -o loop,ro "$ISO" /tmp/iso
# What the loader will actually read, verbatim, as a few kilobytes of text instead of a
# two gigabyte ISO: the boot tree with sizes, every config file it carries, and whether
# the modules a drawn menu needs are present. A menu that does not draw cannot be
# diagnosed from a screenshot of the kernel it fell through to.
echo '== the boot tree and the loader config, for the record'
{
	echo "ISO: $ISO"
	echo "--- files under boot/, with sizes:"
	ls -lR /tmp/iso/boot 2>/dev/null
	for cfg in /tmp/iso/boot/syslinux/syslinux.cfg /tmp/iso/boot/syslinux/isolinux.cfg /tmp/iso/boot/grub/grub.cfg; do
		[ -f "$cfg" ] || continue
		echo "--- $cfg, verbatim:"
		cat "$cfg"
	done
	echo "--- the kernel's own display options, from the image:"
	for cfg in /tmp/iso/boot/config-*; do
		[ -f "$cfg" ] || continue
		echo "### $cfg"
		grep -E '^CONFIG_(FB|FB_EFI|FB_VESA|FB_SIS|DRM_SIS|DRM_SIMPLEDRM|DRM_I915|DRM_AMDGPU|DRM_NOUVEAU|DRM_VIRTIO_GPU|DRM_QXL)=' "$cfg" || echo 'none of those symbols exist in this kernel'
	done
	echo "--- the modules a drawn menu needs:"
	for m in menu.c32 vesamenu.c32 ldlinux.c32 libcom32.c32 libutil.c32; do
		f=$(find /tmp/iso/boot -name "$m" 2>/dev/null | head -n 1)
		if [ -n "$f" ]; then echo "$m: $(stat -c %s "$f") bytes at $f"; else echo "$m: ABSENT"; fi
	done
} > /repo/antarlinux-kit/out/boot-tree.txt 2>&1
cat /repo/antarlinux-kit/out/boot-tree.txt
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
# The package list is passed as arguments, not as a command substitution that
# gets split: one package name with a space in it would become two packages.
{ cat /tmp/live-world; echo alpine-conf; } | xargs -r apk --root /tmp/rootfs --initdb --arch "${ANTAR_ARCH:-x86_64}" --keys-dir /tmp/rootfs/etc/apk/keys --repository /tmp/iso/apks add --no-progress
cp -a antarlinux-kit/overlay/. /tmp/rootfs/
# The recovery message tells a user whose display never started to choose one named
# line from the boot menu. Compare that line with the line the ISO actually carries,
# character for character: a message that sends someone to an entry that is not
# there is worse than no message. build.sh writes /etc/antar-version from the kit's
# VERSION, and the menu is built from the same file, so the file is written here the
# same way rather than guessed.
echo '== the recovery message names an entry the boot menu carries'
printf '%s\n' "$(cat antarlinux-kit/VERSION)" > /tmp/rootfs/etc/antar-version
MENU_SAFE=$(grep -rh 'MENU LABEL AntarLinuxOS .* (safe graphics - VESA)' /tmp/iso/boot/ 2>/dev/null | sed 's/^[[:space:]]*MENU LABEL //' | head -n 1)
test -n "$MENU_SAFE"
MSG_SAFE=$(chroot /tmp/rootfs /usr/local/bin/antar-video-help --print | sed -n 's/^[[:space:]]*\(AntarLinuxOS .* (safe graphics - VESA)\)$/\1/p' | head -n 1)
test -n "$MSG_SAFE"
if [ "$MENU_SAFE" != "$MSG_SAFE" ]; then
	echo "the message names [$MSG_SAFE] but the boot menu carries [$MENU_SAFE]"
	exit 1
fi
echo "both name: $MENU_SAFE"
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
echo '== 4. install linux-lts into a loopback target and verify'
# linux-lts is named on purpose: its post-install trigger runs mkinitfs, which is
# the step that turns a package install into a bootable system. It is asserted to
# be in target.list below, so a change to the lists fails here instead of leaving
# this test quietly installing something that no longer matters.
PKG=linux-lts
grep -qx "$PKG" antarlinux-kit/packages/target.list || { echo "$PKG is not in target.list any more"; exit 1; }
echo "test package: $PKG (named in target.list)"
echo 'NOTE: --no-scripts below means this container check does NOT test package'
echo '      triggers, including mkinitfs. The vm job owns that: it installs to a'
echo '      real disk and then boots from it.'

truncate -s 2G /tmp/test.img
mkfs.ext4 -F /tmp/test.img
mkdir -p /tmp/rootfs/mnt/test-root
mount -o loop /tmp/test.img /tmp/rootfs/mnt/test-root
mkdir -p /tmp/rootfs/mnt/test-root/etc/apk/keys
cp -a /tmp/rootfs/etc/apk/keys/. /tmp/rootfs/mnt/test-root/etc/apk/keys/
# --no-scripts: package triggers run unshare and mount, which a container does
# not allow (the error is "unshare: Invalid argument"). This step proves the disc
# repository resolves and installs the package; the real installation, with its
# triggers, is proven on a virtual machine in the vm job.
chroot /tmp/rootfs apk --root /mnt/test-root --initdb --arch "${ANTAR_ARCH:-x86_64}" --keys-dir /mnt/test-root/etc/apk/keys --repository /media/cdrom/apks add --no-progress --no-scripts "$PKG"
chroot /tmp/rootfs apk --root /mnt/test-root info -e "$PKG"
umount /tmp/rootfs/mnt/test-root
echo "PASS: $PKG installed and verified in loopback target from signed disc repository."
echo "Four requested CI checks passed for ${ANTAR_ARCH:-x86_64} using the local signed disc package index. Official-network repo query, live VM boot, and peak RAM measurement were not exercised."
