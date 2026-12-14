# Installing AntarLinuxOS Home onto a disk

The live image has never been installed onto a disk by us. Everything below is an
acceptance item for the installer, not a description of something that has been
proved: the live session is what the walks have exercised so far.

The installer is `antarlinux-kit/overlay/usr/local/bin/antar-installer`. It asks
for a user name and a password, refuses an empty password and refuses two
passwords that do not match, then runs `chpasswd` in the target root. The install
walk in CI is the instrument that should prove each item.

## What the installer must prove

1. **It installs and the installed system boots.** Install to a disk with
   `setup-disk`, shut down, boot the disk without the ISO attached, and reach a
   desktop. Until this happens, nothing else on this list has been tested.

2. **The account it creates has a password, and an empty one is refused.** Log in
   on the installed system as the account created during the install with the
   password that was typed, and then log in again with an empty password and
   confirm it is rejected. This is the item that keeps the live image's
   passwordless account from becoming an installed system's passwordless account:
   the live user is created with `adduser -D` and no password on purpose, because
   a live image you can walk up to and use is the point, and the installer is the
   only place that difference is made.

3. **Root is not left open.** On the installed system, root must not accept an
   empty password. The base image locks root, and nothing in the build unlocks it,
   but the installed root is copied from the live one by `setup-disk`, so this is
   checked rather than assumed.

4. **The installed sudoers is the one the desktop needs.** The installer writes
   `%wheel ALL=(ALL:ALL) ALL` and `<user> ALL=(ALL:ALL) ALL` into the installed
   root, which asks for a password. The live image's narrowed
   `%wheel ALL=(root) NOPASSWD: /sbin/apk` must not appear there as a NOPASSWD
   rule for anything wider, and the store must still be able to install a package
   after the install.

5. **The live image's CI machinery does not survive the install.** No
   `antar-ci-*` binaries, no serial getty wrapper in `/etc/inittab`, no probe in
   the installed system. Those are installed only when `ANTAR_CI_PROBE=1`, and the
   installed system must not carry them.

6. **Arabic and the machine's own clock.** The installed system comes up in
   Arabic with `Africa/Cairo` as its zone, and `/etc/localtime` points at the zone
   file, the same way the live session does.

7. **The store installs a package on the installed system**, as the created
   account, using the same launcher a person clicks. A store that can only list is
   decoration.

## What is not an acceptance item

- The live session's passwordless desktop user. It is deliberate.
- The lock screen. It is disabled on the live image because the live account has
  no password, and it is real only after an install.
