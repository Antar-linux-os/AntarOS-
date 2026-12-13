#!/bin/sh
# ============================================================
#  ملف تعريف AntarLinuxOS لسكربت mkimage.sh الرسمي
#
#  يُنسخ إلى  ~/.mkimage/  ويُحمّل تلقائياً. لأنه يُحمّل بعد
#  mkimg.base.sh فإن أي دالة نعرّفها هنا (مثل syslinux_gen_config)
#  تتغلب على النسخة الافتراضية.
# ============================================================

profile_antar() {
	title="AntarLinuxOS"
	desc="توزيعة عربية خفيفة مبنية على ألباين"
	profile_abbrev="antar"
	image_name="antarlinuxos"

	arch="x86 x86_64"
	image_ext="iso"
	output_format="iso"

	kernel_flavors="lts"
	kernel_addons=
	# Hybrid BIOS + UEFI boot support for x86 PCs.
	grub_mod="all_video disk part_gpt part_msdos linux normal configfile search search_label efi_gop fat iso9660 cat echo ls test true help gzio"

	initfs_cmdline="modules=loop,squashfs,overlayfs,sd-mod,usb-storage,iso9660,sr_mod,ahci,libahci,ata_piix"

	# ميزات initramfs: بدونها لا يجد النواة قرص الإقلاع ولا يركّب squashfs
	initfs_features="ata base ide scsi usb virtio squashfs cdrom ext4 mmc nvme raid dhcp bootchart antar"

	# توقيع modloop وبصمة مفتاح مستودع الإقلاع داخل initramfs:
	# بدونها يرفض النظام الحيّ تثبيت الحزم من القرص.
	modloop_sign="yes"

	# لا nomodeset هنا، وهذا قرار لا سهو.
	#
	# كان هنا سابقاً بحجة ترك ضبط الشاشة لدرايفر X (xf86-video-sis) بدل درايفر
	# النواة. الحجة لا تصحّ في هذه النواة: Alpine's linux-lts x86_64 config has no
	# CONFIG_FB_SIS and no CONFIG_DRM_SIS, so no sisfb module is built and there is
	# no kernel driver for a SiS card to hold back. The driver's documentation and
	# its uapi header still ship (linux-doc, linux-headers), which is why the kernel
	# docs name the SiS 330 series while the image carries no such module: the source
	# is still in the tree, Alpine simply does not enable it. What nomodeset did
	# do was stop i915, amdgpu, nouveau, virtio-gpu and qxl from driving the display
	# on every machine that is not SiS, and stop simpledrm from picking up the
	# firmware framebuffer. X then autodetected fbdev, needed a /dev/fb0 that
	# nomodeset had kept from existing, and the machine showed a black screen.
	#
	# A SiS card is still driven, exactly as before, by the X sis driver
	# (xf86-video-sis), which does its own modesetting and asks nothing of the
	# kernel. The safe-graphics entry keeps nomodeset and VESA for old cards, and
	# the tty1 recovery message still sends a stranded user there. Measured four
	# ways - BIOS and UEFI, with and without this word - in
	# .github/workflows/install-vm.yml, and the boot-tree artifact prints the
	# kernel's own display options from the ISO's /boot/config-*.
	# Do not add nomodeset back for the reason given above: it is not true here.
	# Mount the prebuilt read-only SquashFS live root from the ISO.
	kernel_cmdline="console=tty0 console=ttyS0,115200 antar_squashfs_root=1"

	# 10 ثوانٍ في قائمة الإقلاع، تكفي لاختيار المدخل الآمن
	# ANTAR_BOOT_TIMEOUT exists for the CI machine: it boots the safe entry by
	# pressing Down and Enter, and the loader has to still be counting down when
	# those keys arrive. The shipping image keeps ten seconds; a CI image can ask
	# for longer, and the walk then proves the entry rather than the timeout.
	syslinux_timeout="${ANTAR_BOOT_TIMEOUT:-100}"
	# ANTAR_BOOT_PROMPT exists for the same machine: if the menu fails to draw for any
	# reason, a prompt still accepts a label name, and the safe entry can be chosen by
	# typing it. The shipping image hides the prompt as before.
	syslinux_prompt="${ANTAR_BOOT_PROMPT:-0}"

	apkovl="genapkovl-antar.sh"
	hostname="antar"

	apks=$(antar_pkg_list)
}

antar_pkg_list() {
	# مستودع القرص = الأساس + الدرايفرات والفيرموير + خيارات المتصفح.
	# ما يُثبَّت فعلياً في النظام الحيّ هو الأساس وحده (ملف world في
	# genapkovl)، والباقي ينقله المُثبِّت إلى النظام المُنصَّب.
	_lists="milestone1 installer drivers target extras"
	for f in $_lists; do
		sed -e 's/#.*//' -e '/^[[:space:]]*$/d' \
			"${ANTAR_KIT:-.}/packages/$f.list"
	done | tr '\n' ' '
}

# --- الوحدة التي ترسم القائمة ---------------------------------------------------
# سكربت ألباين ينسخ قائمةً ثابتة من وحدات syslinux ولا ينسخ menu.c32، وهي الوحدة
# التي ترسم قائمة الإقلاع. كانت النتيجة صورةً بلا قائمة على أي جهاز BIOS: شاشة
# سوداء عشر ثوانٍ ثم المدخل العادي، ورسالة الاستعادة على tty1 تدعو المستخدم إلى
# اختيار المدخل الآمن من قائمة لا وجود لها. ننسخ الوحدة مع تبعياتها، ونفشل البناء
# إن غابت، بدل أن نسلّم صورةً قائمتها غير موجودة بصمت.
build_syslinux() {
	local _fn
	mkdir -p "$DESTDIR"/boot/syslinux
	apk fetch --root "$APKROOT" --stdout syslinux | tar -C "$DESTDIR" -xz usr/share/syslinux
	for _fn in isohdpfx.bin isolinux.bin ldlinux.c32 libutil.c32 libcom32.c32 mboot.c32 menu.c32; do
		mv "$DESTDIR"/usr/share/syslinux/$_fn "$DESTDIR"/boot/syslinux/$_fn ||
			die "syslinux module $_fn is missing from the syslinux package"
	done
	rm -rf "${DESTDIR:?}"/usr
}

# بصمة القسم في mkimage هي قائمة الحزم وحدها: قسم syslinux مبنيٌّ بقائمة ملفات
# أقدم كان سيُستعاد كما هو ويعيد صورةً بلا menu.c32. اسم الوحدة يدخل البصمة.
section_syslinux() {
	[ "$ARCH" = x86 ] || [ "$ARCH" = x86_64 ] || return 0
	[ "$output_format" = "iso" ] || return 0
	build_section syslinux "$(apk fetch --root "$APKROOT" --simulate syslinux | sort | checksum) menu.c32"
}

# قائمة إقلاع من مدخلين: عادي، وآمن (VESA) لو فشل درايفر SiS.
# نصوص قائمة الإقلاع بالإنجليزية لأن خط إقلاع syslinux لا يرسم العربية.
syslinux_gen_config() {
	_ver=$(cat "${ANTAR_KIT:-.}/VERSION" 2>/dev/null || echo 1.0.2)
	# UI menu.c32 draws the menu the two MENU LABEL lines below describe. Without it
	# those lines are inert text, nothing is drawn, and there is no way to choose the
	# safe entry on a BIOS machine by arrow or by typing.
	echo "UI menu.c32"
	echo "MENU TITLE AntarLinuxOS $_ver"
	echo "TIMEOUT ${syslinux_timeout:-100}"
	echo "PROMPT ${syslinux_prompt:-0}"
	echo "DEFAULT antar"
	cat <<-EOF

	LABEL antar
	MENU LABEL AntarLinuxOS $_ver (normal)
	KERNEL /boot/vmlinuz-lts
	INITRD /boot/initramfs-lts
	APPEND $initfs_cmdline $kernel_cmdline

	LABEL antarsafe
	MENU LABEL AntarLinuxOS $_ver (safe graphics - VESA)
	KERNEL /boot/vmlinuz-lts
	INITRD /boot/initramfs-lts
	APPEND $initfs_cmdline nomodeset console=tty0 console=ttyS0,115200 antar_safe=1 antar_squashfs_root=1
	EOF
}


# قائمة GRUB (مسار UEFI): نفس شكل قائمة syslinux — الاسم، ووقت الانتظار،
# والمدخل الآمن. القائمة الافتراضية من mkimage تسمّي المدخل "Linux lts" وتنتظر
# ثانية واحدة، فيرى مستخدم UEFI شيئاً مختلفاً تماماً عن مستخدم BIOS.
grub_gen_config() {
	local _f _initrd
	_ver=$(cat "${ANTAR_KIT:-.}/VERSION" 2>/dev/null || echo 1.0.2)
	echo "set timeout=10"
	echo "set default=0"
	for _f in $kernel_flavors; do
		_initrd="/boot/initramfs-$_f"
		cat <<-EOF

		menuentry "AntarLinuxOS $_ver (normal)" {
			linux	/boot/vmlinuz-$_f $initfs_cmdline $kernel_cmdline
			initrd	$_initrd
		}

		menuentry "AntarLinuxOS $_ver (safe graphics - VESA)" {
			linux	/boot/vmlinuz-$_f $initfs_cmdline nomodeset console=tty0 console=ttyS0,115200 antar_safe=1 antar_squashfs_root=1
			initrd	$_initrd
		}
		EOF
	done
}

# Add the prebuilt installed system as a read-only SquashFS file on the ISO.
build_antar_rootfs() {
	cp "$ANTAR_ROOTFS" "$DESTDIR/antar-rootfs.squashfs"
	: > "$DESTDIR/.boot_repository"
}

section_antar_rootfs() {
	[ -n "${ANTAR_ROOTFS:-}" ] || return 0
	build_section antar_rootfs "$ARCH" "$(sha256sum "$ANTAR_ROOTFS" | cut -d' ' -f1)"
}
