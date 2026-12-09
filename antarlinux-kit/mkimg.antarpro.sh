#!/bin/sh
# Separate modern x86_64 profile. The antar and existing editions remain unchanged.
profile_antarpro() {
    title="AntarLinuxOS Pro"
    desc="Modern Arabic desktop edition based on KDE Plasma"
    profile_abbrev="antarpro"
    image_name="antarlinuxos-pro"
    arch="x86_64"
    image_ext="iso"
    output_format="iso"
    kernel_flavors="lts"
    kernel_addons=
    grub_mod="all_video disk part_gpt part_msdos linux normal configfile search search_label efi_gop fat iso9660 cat echo ls test true help gzio"
    initfs_cmdline="modules=loop,squashfs,sd-mod,usb-storage quiet"
    initfs_features="ata base bootchart cdrom dhcp ext4 mmc nvme raid scsi squashfs usb virtio nfit"
    modloop_sign="yes"
    kernel_cmdline="quiet"
    syslinux_timeout="100"
    syslinux_prompt="0"
    apkovl="genapkovl-antarpro.sh"
    hostname="antarpro"
    apks=$(antarpro_pkg_list)
}

antarpro_pkg_list() {
    for f in live apps extra; do
        sed -e 's/#.*//' -e '/^[[:space:]]*$/d' "${ANTAR_KIT:-.}/packages-pro/$f.list"
    done | tr '\n' ' '
}

# Same reason as the full edition: mkimg.base.sh leaves menu.c32 out of the
# image, and without it syslinux draws no menu at all, so the safe entry below
# cannot be chosen on a BIOS machine.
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
    echo "UI menu.c32"
    echo "TIMEOUT ${syslinux_timeout:-100}"
    echo "PROMPT ${syslinux_prompt:-0}"
    echo "DEFAULT antarpro"
    cat <<-EOF_MENU

    LABEL antarpro
    MENU LABEL AntarLinuxOS Pro (normal)
    KERNEL /boot/vmlinuz-lts
    INITRD /boot/initramfs-lts
    APPEND $initfs_cmdline $kernel_cmdline

    LABEL antarprosafe
    MENU LABEL AntarLinuxOS Pro (safe graphics)
    KERNEL /boot/vmlinuz-lts
    INITRD /boot/initramfs-lts
    APPEND $initfs_cmdline nomodeset $kernel_cmdline
EOF_MENU
}
