# QA checklist

What a release must pass before it is published. Every item is checked in the build
that produced the ISO being published, not in an earlier one. If a step did not run
in that build, the release is not published.

## 1. Build
- [ ] The image is built inside Alpine Linux 3.25 from the committed kit, on a
      dispatch of `.github/workflows/build.yml` with `build=full`, `boots=all`,
      `publish=draft`, the tag and the version.
- [ ] The SquashFS and initramfs check passes before QEMU starts.
- [ ] The ISO is one file, under 2 GiB (2,147,483,648 bytes). It is never split.
- [ ] `usr/bin/doas` is setuid inside the produced image (`ls -l` shows `rws`).
      The install entry in the desktop runs it, and doas refuses to run without
      that bit, so the entry does nothing at all. A chown late in the build clears
      the bit; the build and the workflow both fail now if it is missing.
- [ ] `boot/syslinux/menu.c32` is in the ISO and `syslinux.cfg` starts with
      `UI menu.c32`. Without them syslinux draws no menu, and the safe-graphics
      entry cannot be chosen on a BIOS machine.

## 2. Boot
- [ ] BIOS: the image boots to the Arabic LXQt desktop.
- [ ] UEFI: the image boots to the same desktop; the X health line says healthy.
- [ ] Ventoy: the image boots from a Ventoy stick on BIOS.
- [ ] The boot menu entries carry the version being released.

## 3. Install
- [ ] The installer runs to the end on a virtual disk with no network.
- [ ] The installed system boots to its own desktop.
- [ ] `install-proof.txt` reports PASS for every line it contains, and the lines are:
      `install_run`, `installed_boot`, `installed_x_healthy`, `installed_network`,
      `marker_gate`, `plain_boot_login_prompt`, `store_works`, `start_menu_opens`.
- [ ] Logging in at the login screen starts the session.

## 4. Store
- [ ] Searching from the store's window returns rows.
- [ ] The list shows its rows, not an empty grid.
- [ ] Installing from the list asks for the password, installs, and shows a result
      window with text.
- [ ] The package is present afterwards and reports its version.

## 5. Evidence
- [ ] Every frame is looked at, and described from the frame alone.
- [ ] The desktop frame shows a window open and the memory line.
- [ ] A frame shows the login screen, and one shows the boot menu.
- [ ] If a frame and a log disagree, the release notes say so.

## 6. Release page
- [ ] The title reads `AntarLinuxOS <version>` or `AntarLinuxOS 64 <version>`.
- [ ] The body names the right architecture for the edition, in both languages.
- [ ] Size and SHA256 are filled in, and `SHA256SUMS.txt` matches the ISO.
- [ ] Exactly one ISO and one `SHA256SUMS.txt` are attached.
- [ ] Known issues list only what was measured in this build.
- [ ] The test-results line is the real one from this build.
- [ ] The 64-bit edition carries the `latest` label; the 32-bit one does not.
- [ ] The release is published from its draft only after every line above is true.
- [ ] The publish step had write permission. Check the repository's Actions
      workflow permission first: `403 Resource not accessible by integration` on
      `POST /releases` is what a read-only setting produces. If the setting is
      already read and write, the fault is in the publish path itself, not in the
      image, and nothing is published from that build until it is measured and
      fixed.
