# Installer work handoff

Repository: `Omar-Abouelwafa-coding8/AntarOS-`
Branch: `test/zenity-installer-ci`
This is a CI-only branch. No release workflow, tag, release, or upload is part of this work.

## Current changes in this iteration

- `antarlinux-kit/overlay/usr/local/bin/antar-preflight`: read-only gate for target block-device validity/size/mount state, required tools and trusted keys, local signed APK index and resolution of the base + selected-app transaction. Direct usage: `antar-preflight /dev/sdX [package ...]`.
- `antarlinux-kit/overlay/usr/local/bin/antar-installer`: invokes `antar-preflight` after app/disk selection and before final confirmation or any destructive setup-disk call; copies the preflight tool into installed systems.
- `antarlinux-kit/overlay/usr/local/bin/antar-store`: adds `--search QUERY` for deterministic checking of the store's actual apk JSON search command; `ANTAR_STORE_OFFLINE=1` reads configured cached indexes. Normal GUI operation still refreshes and uses official Alpine repositories, and requires network access.
- `antarlinux-kit/genapkovl-antar.sh`, `antarlinux-kit/make-bundle.py`, and `antarlinux-kit/antarlinux-kit.txt`: ensure the new preflight executable is included and executable in the live image and source bundle.
- `antarlinux-kit/tests/ci-container-check.sh`: tests missing `/dev/us`, valid loopback preflight, `antar-store --search v` against the signed on-disc index, and installation/verification of `htop` to an ext4 loopback target.
- `.github/workflows/test-installer.yml`: CI-only check workflow, no publication steps.

## Earlier verified facts

The previous CI run built the ISO, extracted the gzip initramfs, and installed the signed live package set from the disc repository: `OK: 741.4 MiB in 389 packages`. A prior installer test run was invalid because its Zenity fixture caused an early dialog exit. The initial noninteractive attempt also failed because the hook did not take effect. Neither is evidence the installer preflight passed.

## Still unverified

The extracted preflight CI has been iterated; current requested checks are still pending a successful CI run. Online store query, full setup-disk installation, selected-app checks in the installed system, live VM boot, and 1 GB peak RAM measurement are not verified. Keep the existing release assets and fallback installer untouched. Do not dispatch release workflow until parent reviews the CI log.
