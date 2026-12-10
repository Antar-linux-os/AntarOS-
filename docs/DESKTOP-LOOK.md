# A modern look on this hardware

The wish, in Yahya's own words (09:18, 2026-12-10):

> فالخطة شكل Win 11 من غير التقل: شريط سفلي، ألوان هادية، زوايا مدوّرة لو رخصت، أيقونات متناسقة، وخط عربي مظبوط. وهقيس الرام قبل وبعد وأوريك الصور، وكل ثيم هتتأكد رخصته قبل ما يدخل.

A Windows 11-ish look without the weight: bottom bar, calm colours, rounded corners if they are cheap, coherent icons, a correct Arabic face. Memory measured before and after, pictures shown, and every theme's licence checked before it goes in.

He also pasted a longer plan of candidate items. This file judges them one by one. Nothing here is implemented yet: 1.0.0 comes first, then the read-through, then the affordable subset as its own release.

## The machine this has to run on

Pentium 4 Prescott, about 768 MB of RAM, SiS 330 graphics with no usable GPU compositing. Two consequences decide almost every line below:

- **Anything that costs CPU per frame is a threat to the project.** On this machine a full-screen recomposition per repaint is the difference between a desktop that responds and one that does not. That is what a compositor does.
- **ISO size is cheap; per-frame work is not.** An icon set or a font costs disk and nothing else. Shadows, blur and transparency cost every frame.

## One line per proposed item

| Item | Verdict | Why |
|---|---|---|
| Kvantum (Qt style engine) | Affordable, measure it | `kvantum` is in Alpine (GPL-2.0-or-later). It draws widgets from SVG and caches them; the cost is painting, not idle. Measured against Fusion on a fixed workload before it is adopted. |
| Graphite Kvantum theme | Not as-is | Not in Alpine. Taking it means vendoring a third-party theme into this repository and shipping its licence. We write our own small Kvantum theme instead, so no third-party theme files enter the image. |
| Catppuccin Kvantum | Idea only | Same shipping problem. The part worth having is the calm palette, which we can express in our own theme and palette files. |
| KvYaru-Colors | No | Imitates Ubuntu's colours, which is not the target, and it is another theme to vendor. |
| LXQt Onyxian Rounded (panel theme) | Idea only, and it is free | A panel theme is QSS plus a background image. We write our own: rounded panel corners are a drawing, not a compositor feature, so they cost nothing. |
| Openbox theme collections (Arc-Clone, Pelangi, Raven) | No | Dozens of third-party themes with mixed licences, none packaged. One Openbox theme of our own gives the flat, thin, light titlebar at zero cost. |
| Terroo Openbox themes (Yaru, Dracula, Nord) | No | Same reason. |
| Replace Openbox with KWin for blur and animations | **No** | This is the one item that would cost the project its point. KWin pulls a large part of KDE as dependencies, and its compositor needs OpenGL or XRender: on SiS 330 that is per-frame CPU work on a single-core Prescott. Measured below so the answer is a number, not an opinion. |
| Papirus icon theme | Affordable | `papirus-icon-theme` is in Alpine (GPL-3.0-only). Icon lookup is cached, so the cost is ISO size, not CPU. Ships with its licence. |
| Tela icon theme | No | Not in Alpine; another vendored set for a look Papirus already covers. |
| Inter or Noto Sans for the interface | Affordable | `font-inter` is in Alpine (OFL-1.1). Font rendering cost is the same as any other face once cached. |
| Noto Sans Arabic for Arabic | Already there | `font-noto-arabic`, `font-noto-kufi-arabic` and `font-noto-naskh-arabic` are already in the image. Fontconfig preferences keep Arabic on Noto Sans Arabic and Latin on Inter, so Arabic shaping stays correct. |
| IBM Plex Sans Arabic | Not needed | Another Arabic face on top of three already shipped, for no gain in correctness. |
| Picom: shadows, blur, anti-tearing | **No, and the promise does not hold** | Blur and shadows are compositor effects: per-frame CPU work with no GPU to do it. The anti-tearing claim needs a GLX vsync path, which this hardware does not have, so XRender compositing would add cost without delivering the promised benefit. Measured below. |
| Unify GTK applications with the Qt look | Affordable | GTK3 themes are CSS. We ship our own small CSS matching our palette, so Firefox and the rest look related to LXQt without `lxappearance` (a switcher, not a look). |
| Rofi or Ulauncher as a Super-key launcher | Rofi: affordable, optional | `rofi` is in Alpine (MIT) and light. Ulauncher is Python and heavier. The panel already has a runner, so this is a convenience, not a look, and it waits. |
| Betterlockscreen instead of xscreensaver | Optional, low value | `betterlockscreen` is not in Alpine; `i3lock` is. A lock screen is not part of a Windows 11 look, so it is out of this release. |
| `lxqt-tuning` dotfiles as a starting point | No | Third-party project, licence unchecked, and it would import somebody else's configuration wholesale. We write our own `/etc/skel` files. |
| Deliver through `/etc/skel` | Yes, and it is the right mechanism | New users inherit the look; reverting is deleting our files. Nothing is patched after install. |
| Ubuntu layout (top bar plus dock) or Windows/KDE layout | Windows/KDE | He asked for Windows 11, and one bottom taskbar is also the cheapest: no second panel, no dock. |

## The plan inside the budget

1. **Palette.** A neutral light default and a dark variant, expressed in three places from one set of colours: the Qt palette for LXQt, our own Kvantum theme, and our own GTK3 CSS. No transparency.
2. **Bottom taskbar.** Already at the bottom. Shorten it, give it a neutral background with rounded ends drawn into its own background image, and centre the quick-launch group with spacers. The Arabic clock and the window list stay.
3. **Rounded corners, where they are free.** Panel ends and menu corners are drawings in our own QSS and artwork. Window corners stay square: rounding windows needs the compositor, and the compositor is out.
4. **Icons.** Papirus as the default set, with its licence file shipped.
5. **Fonts.** Inter for Latin, Noto Sans Arabic for Arabic, with fontconfig rules that bind Arabic script to the Arabic face and leave shaping alone.
6. **Window decorations.** One Openbox theme of our own: flat, light, thin border, three small buttons on the right.
7. **Unchanged.** The green Arabic wallpaper and the Arabic login screen stay exactly as they are.

Everything above is either a file we write or a package from Alpine's own repositories. Nothing is copied from a third-party theme.

## What will be measured, and how

Same ISO, a guest shaped like his machine: 768 MB of RAM and a Prescott-class CPU model, which is the closest QEMU offers.

- **Idle memory** after login, from `free -m` once the desktop has settled, before and after.
- **A fixed repaint workload** (scripted window moves and a scrolling page) timed in wall-clock seconds, before and after, so "cheap" and "expensive" are numbers in this file.
- **Kvantum against Fusion** on the same workload, to decide whether the Qt style engine is affordable at all.
- **Picom with shadows, XRender backend**, on the same workload, to put a number on the item that is otherwise a matter of opinion.
- **ISO size** before and after.
- **A frame before and a frame after**, described only as it appears.

The numbers go into this file, next to the claim they support, before the look release is built.
