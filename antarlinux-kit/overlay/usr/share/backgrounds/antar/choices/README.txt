Optional wallpapers for the light edition.

What is here: the four pictures this project can show and prove, and a plain
gradient for anyone who wants no picture at all.

  00-arabic-green.jpg  square kufic «الله» in an eight-point star, deep teal
  01-kufic-gold.jpg    the same emblem in gold
  02-arabesque.jpg     eight-fold star-and-cross lattice, no lettering
  03-rosette.jpg       sixteen-fold rosette, no lettering
  09-gradient.png      the plain gradient, no picture

00-arabic-green.jpg is the same file as the shipped default, so a person who
picked another picture can come back to it.

Where each came from is recorded, with its licence, in
assets/BACKGROUNDS.manifest at the top of the kit, and the build fails if a
picture here has no line there. The credits page inside the image is generated
from the same file.

Six other pictures were offered here until 2026-12-14: six calligraphy-and-palm
pictures that came from the project owner on 2026-12-13 with authorship never
stated. They are held in antarlinux-kit/assets/unverified-backgrounds/choices/
and no longer ship. One line in the manifest, with a licence, brings any of them
back here.

How they reach a person: /usr/local/bin/antar-choose-wallpaper lists whatever is
in this directory, in Arabic, and sets the chosen one through pcmanfm-qt. The
list is read from the directory every time, so removing a picture means deleting
it here and nothing else.

The default wallpaper is NOT one of these. It stays
/usr/share/backgrounds/antar/00-arabic-green.jpg and is not changed by this
directory or by the chooser.
