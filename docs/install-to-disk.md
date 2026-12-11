# Install to disk: the recipe that works

What the AntarLinuxOS installer does to a disk, what it needs from the ISO, and
the failures that shaped it. Written so the next Home image can be installed with
it without rediscovering any of this.

Everything here is proven by `installmode=setup-disk` runs that end with the
installed disk booting on its own: `install_run=PASS`, `installed_boot=PASS`,
`installed_network=PASS`, `installed_tty0=PASS`.

## Two paths

**setup-disk (default).** Alpine's own installer does the work:

```sh
ERASE_DISKS="$DISK" setup-disk -m sys "$DISK"
```

Partitioning, filesystems, package bootstrap and the bootloader are Alpine's.
The installer only validates first, then repairs the two things setup-disk
leaves wrong for us: the `doas` setuid bit and `console=tty0` in the boot entry.

**copy install (`ANTAR_INSTALL_MODE=copy`).** The live SquashFS root is written
to one ext4 partition and extlinux is installed by hand. BIOS machines only: a
UEFI install would need `grub-efi` in the image, which it does not carry yet.

## What the ISO has to carry

- `apks/` on the boot medium: the signed repository and its APKINDEX. The
  installer does not assume a mount point; it takes the first `/media/*/apks`
  that exists, because a USB stick or a Ventoy partition is not a CD.
- `antar-rootfs.squashfs` (copy path only)
- `boot/vmlinuz-lts`, used when the copied root has no kernel of its own
- `usr/share/syslinux/*.c32` and `usr/share/syslinux/mbr.bin` (copy path)
- in the live root: `setup-disk`, `sfdisk`, `mkfs.ext4`, `blkid`, `tar`,
  `extlinux`, and `zenity` for the graphical path
- `doas` (or `sudo`) with the setuid bit, or the desktop install entry refuses
  to start

## The disk layout it produces

setup-disk, `-m sys` on a blank disk: `/boot` as its own partition (`/dev/vda1`),
swap (`/dev/vda2`), `/` (`/dev/vda3`), syslinux in the MBR. Because `/boot` is
separate, the boot entry lives on a filesystem the installer has to look for
rather than under the mounted root.

copy install, on the same disk: one bootable partition of type 83, created with

```sh
printf 'label: dos\n, , 83, *\n' | sfdisk --force -q "$DISK"
mkfs.ext4 -F -O ^metadata_csum_seed,^64bit -L ANTARROOT "$PART"
```

then the live root tarred across (excluding `/proc /sys /dev /run /tmp /mnt
/media /var/log /var/cache/apk /home /root /etc/mtab /etc/resolv.conf`),
`/etc/fstab` written by UUID, extlinux installed into `/boot` with every `.c32`
module beside it, `mbr.bin` written to the first 440 bytes, and:

```
DEFAULT antar
PROMPT 0
TIMEOUT 30
LABEL antar
  LINUX /vmlinuz-lts
  INITRD /initramfs-lts
  APPEND root=UUID=<uuid> rootfstype=ext4 modules=ata_piix,ahci,libahci,sd-mod,usb-storage,ext4,virtio_blk quiet console=tty0
```

## The exact command the test guest runs

```sh
ANTAR_NONINTERACTIVE=1 \
ANTAR_INSTALL_MODE="$INSTALL_MODE" \
ANTAR_LANGUAGE=ar ANTAR_KEYBOARD=us,ara ANTAR_APPS= \
ANTAR_USER=antar ANTAR_PASSWORD=antar ANTAR_PASSWORD_CONFIRM=antar \
ANTAR_DISK=/dev/vda ANTAR_CONFIRM_ERASE=yes \
    /usr/local/bin/antar-installer
```

`ANTAR_CONFIRM_ERASE=yes` is the only thing that lets `setup-disk` touch a disk;
without it the installer stops after the summary. The test boots the ISO with a
blank virtio disk attached, the guest runs that command, then the same disk is
booted again without the ISO to prove the installed system stands alone.

## Three things that broke, and the fix for each

**1. `doas` had no setuid bit on the installed system.** Alpine ships it
without, and the installed desktop's install entry calls it, so the entry did
nothing. A `chown` anywhere later in the build clears the bit again. Fix: the
installer sets it on the target (`chmod u+s "$TARGET/usr/bin/doas"`), and the
build fails if `doas` or `sudo` is not setuid inside the SquashFS.

**2. The new filesystem could not be mounted.** `mke2fs` 1.47 writes
`metadata_csum_seed` by default and this kernel cannot mount a filesystem that
carries it: the mount failed with `Invalid argument` on a filesystem `mke2fs`
had just created without complaint. Fix: `mkfs.ext4 -F -O
^metadata_csum_seed,^64bit`, and the installer now prints `blkid`, the ext
filesystems the kernel knows, and `dmesg` when a mount refuses.

**3. `console=tty0` was never written into the installed boot entry.** The edit
ran before the heredoc that rewrites `extlinux.conf`, so it was overwritten in
the copy path and missed entirely in the setup-disk path, where `/boot` is a
separate partition. Fix: `ensure_tty0` runs after the boot entry exists, from
both paths, and checks `/boot/extlinux.conf`, `/boot/syslinux.cfg` and
`/boot/syslinux/syslinux.cfg`, including the separate `/boot` partition.

One more, from the same family: `setup-disk` unmounts the installed root on
success, so the installer finds the new root by its Alpine marker instead of
assuming `/mnt` is still mounted, and it detaches its own scratch mount lazily,
because a busy `/mnt` used to fail the whole install at the next mount.

## What the gate measures

`install_run`, `installed_boot`, `installed_network`, `installed_tty0`, then
four screen measurements: `installed_frame`, `installed_signin`,
`start_menu_opens`, `store_works`.

The first four are the install question and pass. The last four read the
installed session's screen, and on the kwin Home image they fail because the
installed session's output goes off shortly after sign-in while kwin,
plasmashell and the store are all running. That is a display question, not an
install one: the installer, the boot entry and the installed system are sound.
