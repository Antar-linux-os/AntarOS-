# Roadmap

What is next, in plain language. Nothing here is promised for a date.

## The order of work
Work is done in stages, one at a time, and each stage is committed to this repository
as it happens rather than at the end.

1. **1.0.0, the first stable release.** Every build published before it is a beta,
   beta 0.1.1 through beta 0.1.8, and 1.0.0 supersedes them. Unless something in 1.0.0
   turns out to be genuinely broken, the next release after it is a major one.
2. **The professional set-up.** The changelog, the roadmap, this file's neighbours, an
   issue for every known defect with its evidence and affected versions, a QA checklist
   a release must pass, a stated version and tag policy, `INSTALL.md` in Arabic and
   English with real frames of every installer screen, and a README that claims
   nothing the test runs have not shown.
3. **The extra editions, in this order.** Each one is published and the repository is
   tidy before the next one starts. What each edition contains, and which machine it
   is for, is in `docs/EDITIONS.md`.
   - **The home edition**, first in this order by his instruction of 2026-12-10 09:41:
     it starts the moment 1.0.0 is published, with no gap and no waiting for a fresh
     instruction. He called it Full at first and renamed it home the same morning. The
     same LXQt system with the Windows 11-ish look he sent, made easy for someone
     arriving from Windows, for a modern machine with GPU compositing. The light edition
     keeps the look it has, because the look he asked for does not run on the machine the
     light edition is for. The per-item cost and the decision on every candidate is in
     `docs/DESKTOP-LOOK.md`; what the edition contains is in `docs/EDITIONS.md`.
   - **armv7**, the 32-bit ARM edition, described as verified under emulation only
     until it has run on real ARM hardware. It moves behind home.
   - **an ease edition**, for a person who wants the everyday things already there.
   - **a complete edition**, with everything a new user needs on first boot.
4. **The Alpine rule.** Alpine's releases are checked every day. When a new Alpine
   appears, the image is rebuilt on it and published as 2.0.0 or later, after the
   result is reported and agreed.
5. **Anything else that raises the standard**, decided as it comes up and written down
   in this repository with its reasoning.

## Open now
- **The family DNS filter.** The kit builds one, but the running system never applies
  it: the boot path this image uses does not unpack the overlay that carries it. So
  the published image has no filter, and nothing in the README or the release notes
  says it has one. Next step is a decision: wire it into the boot path properly, or
  remove it from the kit so the code and the product agree.
- **The installing window on machines without graphics acceleration.** On a virtual
  machine with no GPU, the window can be a blank rectangle for a few seconds while
  the package installs, because the installer has the processor. A window that is
  already drawn and simply stays up is the next idea to try.
- **The media player's interface is English.** VLC is what ships, and Alpine 3.25 packages no
  Arabic catalogue for it at all: `vlc-qt` carries no `.mo` or `.qm` file and there is no
  `vlc-lang`. Celluloid is the Arabic alternative - its catalogue is `celluloid-lang`, 0.8 MB,
  and its strings do come up in Arabic in a real session - but it segfaults in libgio when its
  window closes, in one round of two. So the Arabic player is blocked on a crash and not on a
  package, and until that crash has a cause the player interface stays English. Said here
  rather than left out of the release notes.
- **Real hardware.** Every release so far was tested in a virtual machine. Old
  graphics cards, sound, and wireless are untested.

## Next
- **Win+Shift+S, the screenshot shortcut.** It is the Windows key people reach for in
  their first week: a screenshot is table stakes on a desktop for an ordinary user, and
  the home edition is the one made for someone arriving from Windows. Win+V and Win+P can
  wait behind it. This is written down as a candidate rather than left as an empty row in
  the shortcuts table, so the first home update starts from a decision and not from a gap.
- A store that installs from the disc when there is no network, from its own window,
  and says so when it falls back.
- A progress line in the installing window instead of a fixed message, so a slow
  install looks alive.
- A 64-bit Pro edition rebuilt on the same installer as the main edition; the old
  Pro image could erase the stick it booted from.
- One page listing every release with its checksum, for mirrors that want a manifest.

## Later
- A mirror on a file host, once the license and the checksums are in place.
- Automated publishing of the evidence: every release carrying its own frames and
  proof file as an attachment.
