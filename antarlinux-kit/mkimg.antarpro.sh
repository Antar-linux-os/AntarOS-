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

syslinux_gen_config() {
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
