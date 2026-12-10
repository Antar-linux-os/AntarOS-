# Versions, tags and releases

## Versions
`MAJOR.MINOR.PATCH`, in `antarlinux-kit/VERSION`. That one file is the only place the
number lives: the boot menus, the terminal banner, the window titles and the release
body all read it.

- `PATCH` for a rebuild that fixes something without changing what the system is.
- `MINOR` for a new capability the user can see.
- `MAJOR` for a change that breaks the way the system is installed or used.

## Tags and releases
- One release per edition per version. The tag is `build-<n>`, counting up across the
  whole project, never reused.
- The title is `AntarLinuxOS <version>` for 32-bit and `AntarLinuxOS 64 <version>` for
  64-bit. A build published before the first stable release is a beta, and its title
  says so: `AntarLinuxOS beta <version>`, `AntarLinuxOS 64 beta <version>`,
  `AntarLinuxOS Pro beta <version>`.
- The betas are numbered in the order they were published, not in the order they were
  built: `build-21` is beta 0.1.1, `build-20` is beta 0.1.2, `build-22` is Pro beta
  0.1.3, `build-23` is beta 0.1.4, `build-25` is beta 0.1.5, `build-26` is beta 0.1.6,
  `build-27` is beta 0.1.7, `build-28` is beta 0.1.8. `build-20` and `build-21` were
  created at the same second and published fifteen seconds apart, which is why the
  publication order puts 21 first.
- One ISO and one `SHA256SUMS.txt` per release, under 2 GiB. An image is never split.
- The 64-bit edition carries the `latest` label. The 32-bit one does not.
- A published release is final. Its tag and its files never change. If a release is
  wrong, the next version fixes it.
- A title or body may be corrected in place when the text is wrong, and the correction
  is recorded here. On 2026-12-10 the owner renamed every published build that came
  before 1.0.0 to the beta numbering above. Tags, files, sizes and checksums were not
  touched, and each body now says that 1.0.0 supersedes it.
- A release body may be corrected in place when its text is wrong, and the correction
  is committed to this repository in the same breath.
- Drafts are made by the workflow, checked against [QA-CHECKLIST.md](QA-CHECKLIST.md),
  and published only after their frames have been looked at.

## Branches
- `main` carries what a reader needs: the README, the docs and screenshots, the
  license, and `antarlinux-kit.txt`, the single file that rebuilds the kit.
- The kit sources and the CI workflow live on `work/live-x86`; the bundle on `main` is
  regenerated from them with `antarlinux-kit/make-bundle.py`, so the bundle and the
  sources never disagree.
- Builds are dispatched from `test/live-x86`, which mirrors `work/live-x86`.
- `main` is protected: no force-pushes, no deletion. History is not rewritten.

## What the publish step needs
A workflow cannot create a release here. Measured on 2026-12-10: the publish job
reaches `POST /releases` with `Contents: write` printed by the runner and the
repository set to read and write, and GitHub answers
`HTTP 403: Resource not accessible by integration`, in a long job and a short one
alike. Changing the workflow permission setting does not move it.

What does work, and is what every release now uses:
1. The release is created with the owner's own key, as a draft, with the body the
   kit's `antarlinux-kit/ci/publish-release.sh` generates from the build's own
   evidence. The script's checks run for real: the proof lines, the ISO size against
   the size the build booted, one file, under 2 GiB.
2. The files are uploaded by `.github/workflows/publish-assets.yml`, which downloads
   the build's own `antar-<arch>-release` artifact and uploads the ISO and
   `SHA256SUMS.txt` to that release. Uploading to an existing release from a runner
   works; creating one does not. The runner also prints the byte count and the
   SHA256 it computed from the file it received, so the body's hash is evidence, not
   a number typed by hand.
3. The draft is published with the title, the `latest` label for 64-bit, and no
   pre-release flag.

## How a release is made
1. Change the kit, commit it, push to `test/live-x86`.
2. Dispatch `build.yml` with `edition=light|pro`, `preflight=false`, `arch`,
   `boots=all`, `publish=false`, the tag and the version. `publish=draft` and
   `publish=true` cannot work, for the reason above; the build's own artifact is what
   gets published.
3. Download the evidence, look at every frame, and check
   [QA-CHECKLIST.md](QA-CHECKLIST.md).
4. Create the draft with the owner's key using `antarlinux-kit/ci/publish-release.sh`,
   dispatch `publish-assets.yml` with the tag, the run id and the artifact name, then
   publish the draft with the title, the `latest` label for 64-bit, and no pre-release
   flag.
5. Add the version to [CHANGELOG.md](CHANGELOG.md).
