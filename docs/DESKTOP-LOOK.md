# A modern look on this hardware

The wish, in the words of the person this edition is for (2026-12-10):

> فالخطة شكل Win 11 من غير التقل: شريط سفلي، ألوان هادية، زوايا مدوّرة لو رخصت، أيقونات متناسقة، وخط عربي مظبوط. وهقيس الرام قبل وبعد وأوريك الصور، وكل ثيم هتتأكد رخصته قبل ما يدخل.

A Windows 11-ish look without the weight: bottom bar, calm colours, rounded corners if they are cheap, coherent icons, a correct Arabic face. Memory measured before and after, pictures shown, and every theme's licence checked before it goes in.

He then asked for it in full, and named it: the home edition, carrying the whole plan. So the plan is not being trimmed. It is being put where it can run.

## Where this lands

- **The home edition** carries the whole plan: Kvantum, the compositor effects, the icon and font stack, the Windows 11-ish look. It is built for modern machines.
- **The light edition keeps the look it has.** It is the edition for his own machine, and the look he asked for is not affordable there. See `EDITIONS.md` for the hardware each edition targets.

That split is the honest reading of both messages: he wants the whole plan, and the machine he actually uses cannot carry it. The rest of this file is the record of why, item by item, so the difference between the editions is a written decision rather than an accident of packaging.

## What the home edition is built for

Home is for the ordinary user who knows nothing, on a modern machine. The number is
**4 GB of RAM or more, with GPU compositing**; a machine of that class is what every
home decision is measured against. It is not the machine the light edition is for, and
the light edition's own figure (Pentium 4-class, about 768 MB, SiS 330, no usable GPU
compositing) stays separate and unchanged.

The rule that follows: a refusal whose stated reason was the old machine's processor is
not a refusal any more. Each one is restated below with the cost measured on home's own
class, and a refusal that survives says what it costs on a 4 GB machine rather than on
a Prescott.

## The machine the light edition targets

Pentium 4 Prescott, about 768 MB of RAM, SiS 330 graphics with no usable GPU compositing. Two consequences decide almost every line below:

- **Anything that costs CPU per frame is a threat to that machine.** A full-screen recomposition per repaint is the difference between a desktop that responds and one that does not. That is what a compositor does.
- **ISO size is cheap; per-frame work is not.** An icon set or a font costs disk and nothing else. Shadows, blur and transparency cost every frame.

On a machine with a working GPU the same arithmetic comes out differently, which is exactly why the home edition exists.

## One line per proposed item

| Item | Verdict | Why |
|---|---|---|
| Kvantum (Qt style engine) | home edition, measured there | `kvantum` is in Alpine (GPL-2.0-or-later). It draws widgets from SVG and caches them; the cost is painting, not idle. |
| Graphite Kvantum theme | Not as-is | Not in Alpine. Taking it means vendoring a third-party theme into this repository and shipping its licence. We write our own Kvantum theme instead, so no third-party theme files enter either image. |
| Catppuccin Kvantum | Idea only | Same shipping problem. The part worth having is the calm palette, which we express in our own theme and palette files. |
| KvYaru-Colors | No | Imitates Ubuntu's colours, which is not the target, and it is another theme to vendor. |
| LXQt Onyxian Rounded (panel theme) | Idea only, and it is free | A panel theme is QSS plus a background image. We write our own; rounded panel ends are a drawing, not a compositor feature. |
| Openbox theme collections (Arc-Clone, Pelangi, Raven) | No | Dozens of third-party themes with mixed licences, none packaged. One Openbox theme of our own gives the flat, thin, light titlebar at zero cost. |
| Terroo Openbox themes (Yaru, Dracula, Nord) | No | Same reason. |
| Replace Openbox with KWin for blur and animations | Reconsidered on home's class, still no | The old reason was the Prescott, and it no longer applies: a 4 GB machine with GPU compositing runs KWin. The reason now is that KWin replaces the window management the edition is built on and brings a large part of KDE with it to draw shadows that picom draws without any of it. |
| Picom: shadows, blur, anti-tearing | Yes in home, measured there; never in light | Home's machine composites on the GPU, so the effects are drawn where they belong and the cost is measured on that class before the edition ships. On the light edition there is no GPU to draw them, so it stays out there. |
| Papirus icon theme | Both editions | `papirus-icon-theme` is in Alpine (GPL-3.0-only). Icon lookup is cached, so the cost is ISO size, not CPU. Ships with its licence. |
| Tela icon theme | No | Not in Alpine; another vendored set for a look Papirus already covers. |
| Inter or Noto Sans for the interface | Both editions | `font-inter` is in Alpine (OFL-1.1). Rendering cost is the same as any other face once cached. |
| Noto Sans Arabic for Arabic | Already there | `font-noto-arabic`, `font-noto-kufi-arabic` and `font-noto-naskh-arabic` are already in the image. Fontconfig preferences keep Arabic on Noto Sans Arabic and Latin on Inter, so Arabic shaping stays correct. |
| IBM Plex Sans Arabic | Not needed | Another Arabic face on top of three already shipped, for no gain in correctness. |
| Unify GTK applications with the Qt look | home edition | GTK3 themes are CSS. We ship our own small CSS matching our palette, so Firefox and the rest look related to LXQt without `lxappearance` (a switcher, not a look). |
| Rofi or Ulauncher as a Super-key launcher | Rofi: home edition, optional | `rofi` is in Alpine (MIT) and light. Ulauncher is Python and heavier. The panel already has a runner, so this is a convenience, not a look. |
| Betterlockscreen instead of xscreensaver | Optional, low value | `betterlockscreen` is not in Alpine; `i3lock` is. A lock screen is not part of a Windows 11 look, so it is not in the first cut. |
| `lxqt-tuning` dotfiles as a starting point | No | Third-party project, licence unchecked, and it would import somebody else's configuration wholesale. We write our own `/etc/skel` files. |
| Deliver through `/etc/skel` | Yes, and it is the right mechanism | New users inherit the look; reverting is deleting our files. Nothing is patched after install. |
| Ubuntu layout (top bar plus dock) or Windows/KDE layout | Windows/KDE | He asked for Windows 11, and one bottom taskbar is also the cheapest: no second panel, no dock. |

## The 29 candidates from the research list, decided

A research list of 29 projects arrived on 2026-12-10, with licences and a cost note for each. The list was then set aside, so every line below is a decision this repository owns rather than a tick on somebody's page. Where the list and the build disagree, the measured build wins and the line says so.

| # | Item | Verdict | One line |
|---|---|---|---|
| 1 | alpine-conf | Already the base | `setup-alpine` and `setup-disk` are what our installer already writes through. Nothing to add. |
| 2 | alpine-desktop-setup | Shape and wording only | Its own README needs a network at install time, so it goes beside our installer as a model, never instead of it. The list's cost note ("ISO size only") is wrong on that point. |
| 3 | yad | No | zenity is already in the image and its dialogs are in the 1.0.0 install run. A second dialog toolkit is another package for the same job. |
| 4 | IceWM | No | The LXQt panel already gives the single bottom taskbar and left start button the edition is judged on, and swapping the window manager would throw away the window behaviour 1.0.0 proves. |
| 5 | Papirus | Yes, both editions | Icon lookup is cached, so the cost is ISO bytes and not processor. It ships with its licence file. |
| 6 | Kvantum | Ships in home, default decided by the number | It costs ISO bytes always and RAM only in the Qt programs that load it. The home measurement against Fusion decides whether it becomes the default style. |
| 7 | Rofi | No | The start menu already opens (`start_menu_opens=yes` in 1.0.0). A second launcher is one more thing to learn, not one less. |
| 8 | Cairo (Arabic face) | Yes, and tried as the interface face in home | A modern Arabic sans built for screens. Noto Sans Arabic stays installed as the fallback, and the frame decides which one the menus use. |
| 9 | Noto Sans Arabic | Already there | Three Arabic Noto faces are in the image and fontconfig already binds Arabic script to them. |
| 10 | Amiri | No in the image, one store click | A classical naskh for documents and printing, not for menus and buttons. |
| 11 | Scheherazade New | No in the image, one store click | Built for full diacritics in books. It is not an interface face. |
| 12 | bicon | No | It makes Arabic appear on the text console, and the edition's own rule is that nothing needs the console. |
| 13 | FeatherPad | No for now | mousepad is in the image and appears in the 1.0.0 frame. A swap needs its own proof and buys a beginner nothing visible. |
| 14 | zathura | Yes | The image ships no PDF viewer at all, and a Windows user double-clicks a PDF on the first day. It is keyboard-driven and loads only when a file is opened. |
| 15 | mpv | Already there | It is in the image and in the menu. |
| 16 | Audacious | Already there | It is in the image and in the menu. |
| 17 | apk-gtk3 | No | Last change in its code was 2017, and the store's own install already works (`store_works=PASS`). |
| 18 | AppStream | No | Its descriptions have to come from Alpine's own packaging and are not guaranteed per package, so the store would promise text it may not have. |
| 19 | apk-tools | Already the engine | The store calls it; nothing to add. |
| 20 | hblock | The one to use if filtering is asked for, off by default | It writes a hosts file once at boot and runs nothing afterwards, so it is the only filter in the list that costs nothing at runtime. |
| 21 | dnscrypt-proxy | No | Tens of megabytes of RAM held all the time, for a filter the family DNS filter already tries to be. |
| 22 | blocky | No | A Go daemon with a browser interface is the heaviest of the three on a machine with 1.25 GB. |
| 23 | alpine-make-vm-image | Not applicable | The kit builds its own image and the workflow already reproduces it from the same scripts. |
| 24 | squashfs-tools | Already used | It produces the filesystem the live image boots from. |
| 25 | QEMU | Already used | Every build boots the image in it before anything is published. |
| 26 | Ventoy | Already used | The Ventoy boot is a proven path in every release body. |
| 27 | zram-init | Yes, first item after 1.0.0 | Worth having on 4 GB as well as on 1.25 GB, and it ships with before-and-after memory numbers rather than a claim. |
| 28 | earlyoom | Yes, with its own measurement | A freeze is the worst thing that can happen on any machine; this turns it into one closed program. It is proven not to take the desktop down before it is kept. |
| 29 | haveged | Reconsidered on home's class, still no | The old reason was the single Prescott core. On a modern machine its cost is affordable, and it still buys nothing: the kernel gathers entropy on its own long before the desktop starts. |

### The one item he added himself

**LibreOffice** ships in the store, not in the image. There is a hard number behind that beyond the freeze risk: the 32-bit ISO is 1,940,455,424 bytes and the one-file release rule stops at 2,147,483,648, which leaves about 207 MB, and a LibreOffice writer install is larger than that. It cannot ship in the 32-bit image even if it were free to run. Whether it installs cleanly and opens on that image is being tested, and the answer goes in the release notes rather than in a hope.

### Where the list was right, and where it was not

- Right: Papirus and Kvantum cost ISO bytes rather than idle memory; hblock is the cheap filter and dnscrypt-proxy and blocky are not; Calamares drags in KDE's tools; KWin and picom are per-frame work on a SiS 330.
- Not right: alpine-desktop-setup costs more than "ISO size only", because it needs a network while installing; and AppStream cannot fill a store with descriptions Alpine does not package.
- Missing from it: nothing in the image can be shipped that pushes the ISO past 2 GiB, which is the constraint that decides LibreOffice before any measurement does.

## What the home edition carries

1. **Palette.** A neutral light default and a dark variant, expressed in three places from one set of colours: the Qt palette for LXQt, our own Kvantum theme, and our own GTK3 CSS.
2. **Bottom taskbar.** Already at the bottom. Shorter, neutral background with rounded ends drawn into its own background image, quick-launch group centred with spacers. The Arabic clock and the window list stay.
3. **Rounded corners.** In the home edition they can be real, because picom is there; in the light edition they are only ever artwork.
4. **Icons.** Papirus as the default set, with its licence file shipped.
5. **Fonts.** Inter for Latin, Noto Sans Arabic for Arabic, with fontconfig rules that bind Arabic script to the Arabic face and leave shaping alone.
6. **Window decorations.** One Openbox theme of our own: flat, light, thin border, three small buttons on the right.
7. **Effects.** Picom with shadows and blur, its configuration in `/etc/skel` so it can be reverted, and its cost measured on the home edition's own hardware class rather than assumed.
8. **Unchanged in both editions, and this is a rule rather than a default.** The green Arabic wallpaper and the Arabic login screen stay exactly as they are: not replaced, not recoloured, and no second default wallpaper added. A wallpaper changes only after the picture itself has been shown and approved, because a picture is the thing being decided.

Everything above is either a file we write or a package from Alpine's own repositories. Nothing is copied from a third-party theme.

## What will be measured, and how

Two guests, because the two editions target different machines.

**The light edition's shape:** 768 MB of RAM and a Prescott-class CPU model, which is the closest QEMU offers to his machine.

- **Idle memory** after login, from `free -m` once the desktop has settled.
- **A fixed repaint workload** (scripted window moves and a scrolling page) timed in wall-clock seconds.
- **Picom with shadows, XRender backend**, on the same workload, to put a number on the item the light edition refuses. That number is the argument for the split.
- **A frame**, described only as it appears.

**The home edition's shape:** a machine with GPU compositing, at least 2 GB of RAM.

- The same idle-memory and repaint measurements, before and after its look is applied.
- **Kvantum against Fusion** on the same workload, to say what the style engine costs when it is affordable.
- **Picom with shadows and blur**, so the home edition's claim is a measurement too.
- **ISO size** before and after, for both editions.
- **A frame before and a frame after**, described only as it appears.

The numbers go into this file, next to the claim they support, before either edition is built.
