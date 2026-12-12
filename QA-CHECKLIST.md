# QA checklist

What a release must pass before it is published. Every item is checked in the build
that produced the ISO being published, not in an earlier one. If a step did not run
in that build, the release is not published.

## 0. The checks themselves

Every check in this file has to be shown to fail before it is trusted. Three checks
written on 2026-12-12 each had a blind spot, and each one was found by making it fail on
purpose: the kit drift check compared only the base64 blobs and reported the text half
clean while eleven files in the shipped kit were stale; the settings check never read
`panelHeight`, because its list of keys was maintained by hand and that one was not on
it; and the one-owner-per-key check could not see a capital letter in `XK_Left`, so the
duplicate it was built to catch passed.

**A check must not build the condition it then asserts. It has to read what the system
has.** The shortcut probe set both keyboard layout toggles itself before checking that the
toggles were active, so it passed in every world, including the one where the image set
only one of them: the document promised Ctrl+Shift and the session never switched it on.
The probe was not blind - it was measuring its own setup and reporting it as the machine's.
Where a check needs a condition to exist, the condition has to come from the system under
test (the session's own file, the image's own config), and the check has to print what it
read, so a reader can tell the system's state from the harness's.

A check that has never been seen to fail is a check you are trusting. A check whose
absence cannot be told apart from a pass is worse than no check at all. So: break it on
purpose, watch it fail with the sentence that names the thing it caught, put it back, and
write in the commit message what the failure said. A check that cannot say what it did
not look at is not finished.

## 1. Build
- [ ] The image is built inside Alpine Linux 3.25 from the committed kit, on a
      dispatch of `.github/workflows/build.yml` with `edition=light`, `preflight=false`,
      `boots=all`, `publish=draft`, the tag and the version. A dispatch that stops on
      "نسخة غير معروفة" never reached the build: the guard reads its variables from the
      step's own `env` block, and that is what broke on 2026-12-10.
- [ ] The SquashFS and initramfs check passes before QEMU starts.
- [ ] The ISO is one file, under 2 GiB (2,147,483,648 bytes). It is never split.
- [ ] Both `usr/bin/doas` and `usr/bin/sudo` are setuid inside the produced image
      (`ls -l` shows `rws`). The install entry runs doas, and sudo is what the store
      and the terminal use; neither works without that bit, so the entry and the store
      do nothing at all. The same chown late in the build clears both bits; the build
      and the workflow both fail now if either is missing.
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

## 4b. Every surface that draws a number
- [ ] Every screen that shows a number uses Latin digits, and it is checked on each
      one rather than assumed from the one that was looked at: the panel clock, the
      calendar, the file manager's sizes and dates, the store's sizes and prices, the
      settings window, and the installer's first screen. The rule and its reason are in
      `src/core/settingsstore.cpp` (`d4b3eb7`): a person arriving from Windows has Latin
      digits everywhere, and an Arabic-first system that opens with ٥ and ٣ in its file
      sizes reads as harder, not more Arabic. Arabic-Indic stays a choice in the settings
      window, never the opening state.
- [ ] The reason this is an assertion and not a note: the shell draws its own digits by
      that rule, while a Qt program left to `QLocale` with `LANG=ar_EG.UTF-8` draws
      Arabic-Indic. Two surfaces, two answers, one desktop - and the installer shows a
      number before the desktop exists at all.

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
- [ ] The files were published the way that is measured to work: creating a release
      from inside a workflow returns `403 Resource not accessible by integration` even
      with `contents: write`, so the release is created with the owner's own key and
      its files are uploaded by `.github/workflows/publish-assets.yml` from the build's
      own artifact. Uploading to an existing release from a runner is proven; creating
      one is not.

## 7. A measurement has to prove it exists before its silence counts

Four times in one morning the failure was not the thing being measured: it was the
instrument. Each time the run reported nothing, and nothing was read as "fine" or as
"the feature failed".

The rule, and its other half:

- **Any tool that measures must prove it is present before we read its silence as a
  result.**
- **A thing that runs without saying that it ran is not running**, because we cannot
  tell it apart from a thing that fell over.

The proof is one line, written before anything else:

- [ ] The harness inside the image writes a first line to the serial: who it is and
      its version. If that line is absent, the verdict is not "the test failed", it is
      "no test ran", and its output means nothing.

The four, in the same form, because they are one shape:

- [ ] `qemu-system-i386` against an x86_64 ISO: the emulator runs, the guest never
      boots, and neither writes a word about it. The emulator is chosen from
      `ANTAR_ARCH`, and the guest's own first serial line is the proof it started.
- [ ] A verdict read from a harness exit code we killed ourselves: `run_vm` ends with
      `wait` on a process it killed, so it exits 143. The status is logged before it is
      ignored; the marker in the guest is the claim.
- [ ] An ISO built without `ANTAR_CI_PROBE=1`: no serial getty, no walk script, so no
      marker can ever appear. The walk waited forty-five minutes for a file that was
      not in the image. The CI build sets it, and a shipping build does not.
- [ ] A diagnostic that needs a new image: changing what we can see inside the guest
      costs a build, so the first thing the harness does is say it is there.

In one line: **we read the absence of evidence as evidence of absence, and most of the
time the evidence was missing, not the thing.**
