# A modern look on this hardware

The wish, in Yahya's own words (09:18, 2026-12-10):

> فالخطة شكل Win 11 من غير التقل: شريط سفلي، ألوان هادية، زوايا مدوّرة لو رخصت، أيقونات متناسقة، وخط عربي مظبوط. وهقيس الرام قبل وبعد وأوريك الصور، وكل ثيم هتتأكد رخصته قبل ما يدخل.

A Windows 11-ish look without the weight: bottom bar, calm colours, rounded corners if they are cheap, coherent icons, a correct Arabic face. Memory measured before and after, pictures shown, and every theme's licence checked before it goes in.

He then asked for it in full, and named it: the home edition, carrying the whole plan. So the plan is not being trimmed. It is being put where it can run.

## Where this lands

- **The home edition** carries the whole plan: Kvantum, the compositor effects, the icon and font stack, the Windows 11-ish look. It is built for modern machines.
- **The light edition keeps the look it has.** It is the edition for his own machine, and the look he asked for is not affordable there. See `EDITIONS.md` for the hardware each edition targets.

That split is the honest reading of both messages: he wants the whole plan, and the machine he actually uses cannot carry it. The rest of this file is the record of why, item by item, so the difference between the editions is a written decision rather than an accident of packaging.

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
| Replace Openbox with KWin for blur and animations | home edition: measured; light edition: never | KWin pulls a large part of KDE as dependencies, and its compositor needs OpenGL or XRender. On the light edition's hardware that is per-frame CPU work on a single-core Prescott. |
| Picom: shadows, blur, anti-tearing | home edition: measured; light edition: never | Blur and shadows are compositor effects: per-frame work with no GPU to do it on the old machine. The anti-tearing claim needs a GLX vsync path the SiS 330 does not have, so on that machine it would cost without delivering. |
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

## What the home edition carries

1. **Palette.** A neutral light default and a dark variant, expressed in three places from one set of colours: the Qt palette for LXQt, our own Kvantum theme, and our own GTK3 CSS.
2. **Bottom taskbar.** Already at the bottom. Shorter, neutral background with rounded ends drawn into its own background image, quick-launch group centred with spacers. The Arabic clock and the window list stay.
3. **Rounded corners.** In the home edition they can be real, because picom is there; in the light edition they are only ever artwork.
4. **Icons.** Papirus as the default set, with its licence file shipped.
5. **Fonts.** Inter for Latin, Noto Sans Arabic for Arabic, with fontconfig rules that bind Arabic script to the Arabic face and leave shaping alone.
6. **Window decorations.** One Openbox theme of our own: flat, light, thin border, three small buttons on the right.
7. **Effects.** Picom with shadows and blur, its configuration in `/etc/skel` so it can be reverted, and its cost measured on the home edition's own hardware class rather than assumed.
8. **Unchanged in both editions.** The green Arabic wallpaper and the Arabic login screen stay exactly as they are.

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
