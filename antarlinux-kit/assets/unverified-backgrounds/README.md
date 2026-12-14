# Pictures with no recorded origin

This folder holds the **record** of pictures that were in the ISO overlays and are
no longer in this tree. It does not hold their bytes: the repository is public, so
a blob here is distributed just as surely as one in the image, and excluding a
folder from the build is not the same as not shipping it.

`NOTES.md` lists every one of them: its original path in the kit, its sha256, its
size, why it does not ship, and the commit that still has the bytes. None of them
can pass `ci/check-backgrounds.sh`, which fails any picture under
`overlay*/usr/share/backgrounds/antar` with no licence line in
`assets/BACKGROUNDS.manifest`.

To bring one back: restore its bytes into the overlay path from the commit named
in `NOTES.md`, add a line to `assets/BACKGROUNDS.manifest` with its sha256, size,
licence and source, and run `ci/check-backgrounds.sh`. Nothing else is needed.
