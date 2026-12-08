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
	# لا صورة إقلاع EFI: الجهاز الهدف قديم ويقلع بـ BIOS
	grub_mod="all_video disk part_gpt part_msdos linux normal configfile search search_label efi_gop fat iso9660 cat echo ls test true help gzio"

	initfs_cmdline="modules=loop,squashfs,sd-mod,usb-storage"

	# ميزات initramfs: بدونها لا يجد النواة قرص الإقلاع ولا يركّب squashfs
	initfs_features="ata base bootchart cdrom dhcp ext4 mmc nvme raid scsi squashfs usb virtio"

	# توقيع modloop وبصمة مفتاح مستودع الإقلاع داخل initramfs:
	# بدونها يرفض النظام الحيّ تثبيت الحزم من القرص.
	modloop_sign="yes"

	# nomodeset: نترك ضبط الشاشة لدرايفر X (xf86-video-sis) بدل درايفر النواة.
	# rootflags=size=1000M: حجم ذاكرة النظام الحيّ (النظام كله يُبنى في الرام).
	kernel_cmdline="nomodeset rootflags=size=1000M console=tty0 console=ttyS0,115200"

	# 10 ثوانٍ في قائمة الإقلاع، تكفي لاختيار المدخل الآمن
	syslinux_timeout="100"
	syslinux_prompt="0"

	apkovl="genapkovl-antar.sh"
	hostname="antar"

	apks=$(antar_pkg_list)
}

antar_pkg_list() {
	# مستودع القرص = الأساس + الدرايفرات والفيرموير + خيارات المتصفح.
	# ما يُثبَّت فعلياً في النظام الحيّ هو الأساس وحده (ملف world في
	# genapkovl)، والباقي ينقله المُثبِّت إلى النظام المُنصَّب.
	_lists="milestone1 installer drivers browser-options heavy everyday extras target"
	for f in $_lists; do
		sed -e 's/#.*//' -e '/^[[:space:]]*$/d' \
			"${ANTAR_KIT:-.}/packages/$f.list"
	done | tr '\n' ' '
}

# قائمة إقلاع من مدخلين: عادي، وآمن (VESA) لو فشل درايفر SiS.
# نصوص قائمة الإقلاع بالإنجليزية لأن خط إقلاع syslinux لا يرسم العربية.
grub_gen_config() {
	cat <<-EOF
	set timeout=10
	set default=0
	menuentry "AntarLinuxOS 1.0 (normal)" {
		linux /boot/vmlinuz-lts $initfs_cmdline $kernel_cmdline
		initrd /boot/initramfs-lts
	}
	menuentry "AntarLinuxOS 1.0 (safe graphics - VESA)" {
		linux /boot/vmlinuz-lts $initfs_cmdline nomodeset rootflags=size=1000M console=tty0 console=ttyS0,115200 antar_safe=1
		initrd /boot/initramfs-lts
	}
	EOF
}

syslinux_gen_config() {
	echo "TIMEOUT ${syslinux_timeout:-100}"
	echo "PROMPT ${syslinux_prompt:-0}"
	echo "DEFAULT antar"
	cat <<-EOF

	LABEL antar
	MENU LABEL AntarLinuxOS 1.0 (normal)
	KERNEL /boot/vmlinuz-lts
	INITRD /boot/initramfs-lts
	APPEND $initfs_cmdline $kernel_cmdline

	LABEL antarsafe
	MENU LABEL AntarLinuxOS 1.0 (safe graphics - VESA)
	KERNEL /boot/vmlinuz-lts
	INITRD /boot/initramfs-lts
	APPEND $initfs_cmdline nomodeset rootflags=size=1000M console=tty0 console=ttyS0,115200 antar_safe=1
	EOF
}
