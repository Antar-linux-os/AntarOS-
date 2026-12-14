#!/bin/sh
# ============================================================
#  ملف تعريف AntarLinuxOS لسكربت mkimage.sh الرسمي
#
#  يُنسخ إلى  ~/.mkimage/  ويُحمّل تلقائياً. لأنه يُحمّل بعد
#  mkimg.base.sh فإن أي دالة نعرّفها هنا (مثل syslinux_gen_config)
#  تتغلب على النسخة الافتراضية.
# ============================================================

profile_antarhome() {
	title="AntarLinuxOS home"
	desc="توزيعة عربية خفيفة مبنية على ألباين"
	profile_abbrev="antarhome"
	image_name="antarlinuxos-home"

	arch="x86_64"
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

	# Normal Plasma boots need kernel modesetting. Keep nomodeset only in the VESA entry.
	# Mount the prebuilt read-only SquashFS live root from the ISO.
	kernel_cmdline="console=tty0 console=ttyS0,115200 antar_squashfs_root=1"

	# 10 ثوانٍ في قائمة الإقلاع، تكفي لاختيار المدخل الآمن
	syslinux_timeout="100"
	syslinux_prompt="0"

	apkovl="genapkovl-antarhome.sh"
	hostname="antarhome"

	# The disc repository is either everything a package install would need, or,
	# when the installer copies the live root instead, only the programs the store
	# adds on top of it. ANTAR_DISC_REPO comes from the build.
	if [ "${ANTAR_DISC_REPO:-full}" = store-only ]; then
		apks=$(antar_store_list)
	else
		apks=$(antar_pkg_list)
	fi
}

antar_store_list() {
	sed -e 's/#.*//' -e '/^[[:space:]]*$/d' "${ANTAR_KIT:-.}/packages-home/store-only.list" |
		tr '\n' ' '
}

antar_pkg_list() {
	# مستودع القرص = الأساس + الدرايفرات والفيرموير + ما يُثبَّت من المتجر.
	# ما يُثبَّت فعلياً في النظام الحيّ هو ما في milestone1، والباقي يُنقل مع
	# المُثبِّت أو يُثبَّت من المتجر بلا إنترنت: extras فيه ليبرأوفيس، وheavy
	# فيه wine، فيستطيع المستخدم تثبيتهما من القرص بعد الإقلاع.
	# The store's own bundled programs belong on the disc in every mode. They are
	# not in the live root, so without them the store promises "available from
	# disc" for programs the disc does not carry: build 77 asked the full disc for
	# galculator with the network down and apk answered "no such package".
	_lists="milestone1 installer drivers target extras heavy store-only"
	for f in $_lists; do
		sed -e 's/#.*//' -e '/^[[:space:]]*$/d' \
			"${ANTAR_KIT:-.}/packages-home/$f.list"
	done | tr '\n' ' '
}

# قائمة إقلاع من مدخلين: عادي، وآمن (VESA) لو فشل درايفر SiS.
# نصوص قائمة الإقلاع بالإنجليزية لأن خط إقلاع syslinux لا يرسم العربية.
#
# mkimg.base.sh ينسخ قائمة ثابتة من وحدات syslinux ويترك menu.c32 خارجها،
# وبدونه لا يرسم syslinux أي قائمة: يظهر سطر "boot:" وحده، ومع PROMPT 0
# لا يرى المستخدم المدخلين أبداً ولا يستطيع اختيار المدخل الآمن على جهاز BIOS.
# القائمة هنا هي نفس قائمة ألباين مع menu.c32 مضافاً، وما عدا ذلك لم يتغير.
build_syslinux() {
	local _fn
	mkdir -p "$DESTDIR"/boot/syslinux
	apk fetch --root "$APKROOT" --stdout syslinux | tar -C "$DESTDIR" -xz usr/share/syslinux
	for _fn in isohdpfx.bin isolinux.bin ldlinux.c32 libutil.c32 libcom32.c32 mboot.c32 menu.c32; do
		mv "$DESTDIR"/usr/share/syslinux/$_fn "$DESTDIR"/boot/syslinux/$_fn
	done
	rm -rf "$DESTDIR"/usr
}

syslinux_gen_config() {
	_ver=${ANTAR_IMAGE_VERSION:-$(cat "${ANTAR_KIT:-.}/VERSION" 2>/dev/null || echo 1.0.2)}
	echo "UI menu.c32"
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
	_ver=${ANTAR_IMAGE_VERSION:-$(cat "${ANTAR_KIT:-.}/VERSION" 2>/dev/null || echo 1.0.2)}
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
