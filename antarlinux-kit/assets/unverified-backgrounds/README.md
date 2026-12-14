# Pictures with no recorded origin

These pictures were in the shipped overlays until 2026-12-14. They are kept here,
still in the repository and still in the history, but they are **not in the
image** and the build does not copy them: `ci/check-backgrounds.sh` fails on any
picture under `overlay*/usr/share/backgrounds/antar` that has no licence line in
`assets/BACKGROUNDS.manifest`, and none of these has one.

To put one back: move it into the overlay directory it came from, add a line to
`assets/BACKGROUNDS.manifest` with its sha256, size, licence and source, and run
`ci/check-backgrounds.sh`. Nothing else is needed.

## light/ and pro/
The five pictures that shipped in both editions, plus the light edition's old
`default.png` (the penguin on a blue beam, which was the picture shown when no
other picture was present).

- `04-glyphs.jpg` - dark, gold geometric marks. Origin never recorded.
- `05-desert-camels.jpg` - desert photograph, camels at sunset. Origin never recorded.
- `06-desert-stars.jpg` - desert night photograph, Milky Way. Origin never recorded.
- `07-calligraphy-teal.jpg` - the Freepik/Magnific stock photo, second copy of the
  picture that used to ship as `00-arabic-green.jpg`. Their terms forbid
  redistribution, so this one must not ship under any circumstances.
- `08-calligraphy-gold.jpg` - gold calligraphy on black. Origin never recorded.
- `light/default.png` - the penguin mascot on a blue beam and gradient. The mascot
  is ours; where the background came from was never recorded.

## choices/
Six calligraphy-and-palm pictures the project owner sent on 2026-12-13 as
2736x864 JPEGs, resized to 2560x1440 by filling the missing height from each
picture's own edge colours, artwork untouched. He has not said in so many words
that he made them, and none of them carries a provenance. They are the same
visual family as the Freepik picture above, which is the reason they are not
shipping until their origin is known.
