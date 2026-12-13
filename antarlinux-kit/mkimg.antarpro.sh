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

# The same defect the light image had, in the same place: MENU LABEL lines with no UI
# module, so no menu was drawn on any BIOS machine and Pro's safe entry could not be
# chosen either. Alpine's build_syslinux copies a fixed list of syslinux modules and
# menu.c32 is not on it, so the module is copied here and the build fails if the
# package stops shipping it.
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

section_syslinux() {
    [ "$ARCH" = x86 ] || [ "$ARCH" = x86_64 ] || return 0
    [ "$output_format" = "iso" ] || return 0
    build_section syslinux "$(apk fetch --root "$APKROOT" --simulate syslinux | sort | checksum) menu.c32"
}

syslinux_gen_config() {
    echo "UI menu.c32"
    echo "MENU TITLE AntarLinuxOS Pro"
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
