# Boot advice from outside, checked

On 2026-12-10 Yahya passed on a list of suggestions written by another chatbot: replace our boot scripts with Alpine's mkimage, switch to Limine, add initramfs modules, add `nomodeset`, add mesa and more display drivers, install Calamares, and change how the store asks for root. This file is the answer, item by item, checked against the kit itself rather than against memory, with the file each answer comes from.

The short version: most of it we already do, two items are wrong for this project, and **none of it was the cause of the boot faults we had.**

## What actually broke booting

Two defects, both now fixed and both now gates that fail the build:

- **No boot menu was drawn.** syslinux draws no menu without `menu.c32` and a `UI` line, and Alpine's own image script does not include the module. Fixed in `mkimg.antar.sh` (both profiles define the menu and the module is in the boot tree), and the workflow's gate step fails the run if `boot/syslinux/menu.c32` or the `UI` line is missing from the produced ISO.
- **The install entry and the store did nothing.** `doas` and `sudo` had both lost their setuid bit to the `chown -R 0:0` over `/usr` in the image build. Fixed in `build.sh` (both bits set after the chown), and the build gate lists the produced SquashFS and dies if either binary lacks the bit. Tracked as issue #8.

Neither has anything to do with the bootloader, the initramfs or the display drivers.

## The items

### 1. Use Alpine's official mkimage instead of hand-building the ISO

**Verdict: partly true as advice, wrong about us. We already do it.**

The kit builds with Alpine's official `mkimage` through a profile of our own, `antarlinux-kit/mkimg.antar.sh`, which is copied into `~/.mkimage` and overrides the base profile's functions where we need to (the syslinux menu, the GRUB menu, the kernel command line). That is exactly the "take `mkimg.standard.sh` and adapt it" approach, and it has been the build since the kit existed. Source: `mkimg.antar.sh` header, `build.sh` lines that copy the profile into `~/.mkimage`.

### 2. Replace GRUB and syslinux with Limine

**Verdict: partly true, recommendation unjustified.**

Limine is real, and it is packaged in Alpine. The claim that combining GRUB for UEFI with syslinux for BIOS causes most boot problems on real hardware and Ventoy is an assertion with nothing behind it, and it does not describe our faults (see above). Switching would throw away a boot path we have proven on BIOS, UEFI and Ventoy and require proving all three again, in exchange for no defect it fixes. It stays an option, not a fix.

### 3. Include ata, scsi, usb, cdrom, squashfs and overlay in the initramfs

**Verdict: true as a principle, already done.**

`mkimg.antar.sh` sets `initfs_cmdline` with `loop,squashfs,overlayfs,sd-mod,usb-storage,iso9660,sr_mod,ahci,libahci,ata_piix`, and the kit carries its own mkinitfs feature file at `config/mkinitfs/features.d/antar.modules`. That is why the image finds its SquashFS from a hard disk, a USB stick and a Ventoy partition.

### 4. Add `nomodeset` to the safe entry

**Verdict: true, already done, and more widely than suggested.**

`nomodeset` is in the profile's default kernel command line, so the normal entry carries it as well as the safe one, and the safe entry adds `antar_safe=1` on top. The reason is the one the advice gives: let the X driver (`xf86-video-sis` and the rest) drive the display instead of kernel mode setting, which is what old cards need. Source: `mkimg.antar.sh`, the profile comment and both menu entries (syslinux and GRUB).

### 5. Include mesa and the intel, ati and nouveau drivers

**Verdict: true, already done.**

`mesa-dri-gallium`, `mesa-egl` and `mesa-gl` are in the image, and the driver list carries about twenty `xf86-video-*` packages, including intel, ati, nouveau, sis, siliconmotion, fbdev and the older chips. One honest nuance: the image ships a subset of `linux-firmware` (i915, amdgpu, radeon, brcm, rtlwifi, rtw88), not the whole package, which is enormous.

### 6. Install Calamares instead of our installer

**Verdict: wrong for us.**

Calamares is not packaged in Alpine at all: the package index returns nothing for it. It would drag in KPMCore, Qt and Python, and it exists to partition disks and set up dual boot, which is a deliberate non-goal here: our installer writes through Alpine's own `setup-disk`, erases the whole disk, and does it with no network. That offline install is the property 1.0.0 exists to prove.

### 7. Change the store's command to `pkexec apk add` or doas/sudo to fix "Install failed"

**Verdict: wrong diagnosis; the remedy is a wash.**

The store already runs `sudo -A apk`. The failures came from sudo and doas both lacking their setuid bit, so nothing could escalate at all. That is fixed in `build.sh` and gated by the build. `pkexec` would add polkit and a policy file to reach the same place.

## The number in the opening line

The advice praised "232 MB of RAM in use". That figure is not ours and has no source here. Our own 64-bit frame reads 277.79 MiB of 714.50 with a terminal window open, and the 32-bit figure is measured with its own frame. The README states the measured numbers rather than a fraction.
