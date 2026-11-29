# Credits

## Character sprites

- **Kenney "Toon Characters 1"** by Kenney (www.kenney.nl)
  - Source page: https://kenney.nl/assets/toon-characters-1
  - Mirror used for download: https://opengameart.org/content/toon-characters-1
  - License: **Creative Commons CC0 1.0** (public domain) — free for personal,
    educational and commercial use, attribution not required.
    License text included in `assets/characters/KENNEY_LICENSE.txt`.
  - 6 base characters used (Male person, Male adventurer, Female person,
    Female adventurer, Robot, Zombie) with poses: idle, kick, attackKick,
    jump, fall, run0-2, cheer0, hurt, walk0-1 (HD PNGs).
  - 4 additional in-game characters are our own recolored variants of the
    CC0 sprites (hue-shifted shirts/skin): الفرعون (pharaoh), بنت البلد (bent),
    الصعيدي (saidi), الأسطورة (legend). CC0 allows modification.

All character names, stats, game text and UI are original to this project.
No assets from Head Ball 2 / Masomo were used.

## What we searched

- Kenney.nl (CC0 asset pages) — **used: Toon Characters 1** (verified CC0 on
  the asset page and in the pack's License.txt).
- OpenGameArt.org — mirror of the same Kenney pack; also has a "Head Soccer
  (football)" listing but it is a forum project post, not a clearly licensed
  sprite pack, so it was not used.
- itch.io CC0 chibi packs (e.g. Sprited CC0 pack) — pixel-art style, not
  suitable for this cartoon soccer look.
- No free CC0 pack of dedicated big-head *soccer* characters was found, so
  the Kenney toon characters (big-head cartoon style with kick/jump/run
  poses) were used, plus a detailed CustomPainter fallback in
  `lib/characters.dart` if any sprite fails to load.
