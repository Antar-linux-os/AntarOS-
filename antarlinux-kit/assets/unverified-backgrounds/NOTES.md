# Pictures removed from the tree before the release

These pictures were in the ISO overlays and are **not in this tree**. They were taken out on
2026-12-14 because the licence gate cannot pass a picture whose origin nobody recorded, and a
public repository distributes the bytes even when the build does not: excluding a folder from the
image is not the same as not shipping it.

Nothing was rewritten. Every one of these blobs is still in the history, and the last commit that
carried them at the paths below is **f858e94**, so any of them can be restored with:

```

git show f858e94:antarlinux-kit/assets/unverified-backgrounds/<archive path> > <file>

```

To put one back in the image: restore the bytes into the overlay path, add a line to
`assets/BACKGROUNDS.manifest` with its sha256, size, licence and source, and run
`ci/check-backgrounds.sh`.

| original path (in the kit) | kept at, until f858e94 | sha256 | bytes | why it does not ship |
| --- | --- | --- | --- | --- |
| `overlay/usr/share/backgrounds/antar/choices/antar-wall-01.jpg` | `assets/unverified-backgrounds/choices/antar-wall-01.jpg` | `1bc9038f74854cce86d580dc1764ab6d3b218e851f3e2366420b530a52a081a8` | 55550 | six calligraphy-and-palm pictures he sent on 2026-12-13; authorship never stated, no provenance |
| `overlay/usr/share/backgrounds/antar/choices/antar-wall-02.jpg` | `assets/unverified-backgrounds/choices/antar-wall-02.jpg` | `954d01615fd2fc3911e1c989bd80e4d170c6abfb65fef573ae3aa614748b0ac4` | 328780 | six calligraphy-and-palm pictures he sent on 2026-12-13; authorship never stated, no provenance |
| `overlay/usr/share/backgrounds/antar/choices/antar-wall-03.jpg` | `assets/unverified-backgrounds/choices/antar-wall-03.jpg` | `3bda73b326f79ae9a46b01f12a9bf8ace0cf396934e8d2f7d0b85c02bee85542` | 261167 | six calligraphy-and-palm pictures he sent on 2026-12-13; authorship never stated, no provenance |
| `overlay/usr/share/backgrounds/antar/choices/antar-wall-04.jpg` | `assets/unverified-backgrounds/choices/antar-wall-04.jpg` | `f2d37b769e7b053499617bb818c358dd0c7547e182f0814ce8289579e52704a1` | 155664 | six calligraphy-and-palm pictures he sent on 2026-12-13; authorship never stated, no provenance |
| `overlay/usr/share/backgrounds/antar/choices/antar-wall-05.jpg` | `assets/unverified-backgrounds/choices/antar-wall-05.jpg` | `a79ee4cfae8b83b1eb70c871aa89d71470566e2499106f42b3f3438fdd132791` | 460126 | six calligraphy-and-palm pictures he sent on 2026-12-13; authorship never stated, no provenance |
| `overlay/usr/share/backgrounds/antar/choices/antar-wall-06.jpg` | `assets/unverified-backgrounds/choices/antar-wall-06.jpg` | `f2ee6a4d4e25aad34508716734607797fa227a2b4f9c33cf69fb7dc8094bf218` | 453085 | six calligraphy-and-palm pictures he sent on 2026-12-13; authorship never stated, no provenance |
| `overlay/ and overlay-pro/usr/share/backgrounds/antar/04-glyphs.jpg` | `assets/unverified-backgrounds/light/04-glyphs.jpg` | `4898e1e400c13c95a54421e0754b5d5682bc95c6666e42b651417d6b8c530a48` | 71401 | origin never recorded; cannot pass the licence gate |
| `overlay/ and overlay-pro/usr/share/backgrounds/antar/05-desert-camels.jpg` | `assets/unverified-backgrounds/light/05-desert-camels.jpg` | `cdaf77399f0d264e0e531f085e1e21fdda5c1bc568501a5c6c4f352dc71f9862` | 160964 | origin never recorded; a stock-looking desert photograph |
| `overlay/ and overlay-pro/usr/share/backgrounds/antar/06-desert-stars.jpg` | `assets/unverified-backgrounds/light/06-desert-stars.jpg` | `8a461e01d2431a9405672a9a2829f0665dcc8ae7c39748c1b1f6044f6f5647be` | 373957 | origin never recorded; a stock-looking desert night photograph |
| `overlay/ and overlay-pro/usr/share/backgrounds/antar/07-calligraphy-teal.jpg` | `assets/unverified-backgrounds/light/07-calligraphy-teal.jpg` | `4330d31427a5a793d4a12d640049703266b0e991dd09fc1c9b16cc65df0db65c` | 338777 | the Freepik/Magnific stock photo itself; their terms forbid redistribution |
| `overlay/ and overlay-pro/usr/share/backgrounds/antar/08-calligraphy-gold.jpg` | `assets/unverified-backgrounds/light/08-calligraphy-gold.jpg` | `ae81637625f25692cb9dad92f73f779061f9d8a3f82d0eb77c78d52ac3ede5aa` | 120562 | origin never recorded; stock-looking gold calligraphy |
| `overlay/usr/share/backgrounds/antar/default.png` | `assets/unverified-backgrounds/light/default.png` | `dcc0b67b9992e248efbd7c16a723a31a2f01b14707524c63f04cfda90fac795d` | 629405 | the penguin mascot on a blue beam; the mascot is ours, the background's origin never was |
| `overlay-pro/usr/share/backgrounds/antar/04-glyphs.jpg` | `assets/unverified-backgrounds/pro/04-glyphs.jpg` | `4898e1e400c13c95a54421e0754b5d5682bc95c6666e42b651417d6b8c530a48` | 71401 | origin never recorded; cannot pass the licence gate |
| `overlay-pro/usr/share/backgrounds/antar/05-desert-camels.jpg` | `assets/unverified-backgrounds/pro/05-desert-camels.jpg` | `cdaf77399f0d264e0e531f085e1e21fdda5c1bc568501a5c6c4f352dc71f9862` | 160964 | origin never recorded; a stock-looking desert photograph |
| `overlay-pro/usr/share/backgrounds/antar/06-desert-stars.jpg` | `assets/unverified-backgrounds/pro/06-desert-stars.jpg` | `8a461e01d2431a9405672a9a2829f0665dcc8ae7c39748c1b1f6044f6f5647be` | 373957 | origin never recorded; a stock-looking desert night photograph |
| `overlay-pro/usr/share/backgrounds/antar/07-calligraphy-teal.jpg` | `assets/unverified-backgrounds/pro/07-calligraphy-teal.jpg` | `4330d31427a5a793d4a12d640049703266b0e991dd09fc1c9b16cc65df0db65c` | 338777 | the Freepik/Magnific stock photo itself; their terms forbid redistribution |
| `overlay-pro/usr/share/backgrounds/antar/08-calligraphy-gold.jpg` | `assets/unverified-backgrounds/pro/08-calligraphy-gold.jpg` | `ae81637625f25692cb9dad92f73f779061f9d8a3f82d0eb77c78d52ac3ede5aa` | 120562 | origin never recorded; stock-looking gold calligraphy |

## The six he sent

The six `antar-wall-0*.jpg` files came from the project owner on 2026-12-13 as 2736x864 JPEGs,
resized to 2560x1440 by filling the missing height from each picture's own edge colours, artwork
untouched. He has not said in so many words that he made them, and they are the same visual
family as the stock photo above. They are out of the tree until their origin is settled; he still
has them on his own phone, and the history still has them here.
