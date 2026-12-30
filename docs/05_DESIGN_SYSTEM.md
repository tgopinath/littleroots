# 5. Design system

**Idea:** a quiet room with morning light. The interface is linen and paper; the *materials* carry the colour.

## Colour tokens (`lib/core/theme/tokens.dart`)
| Token | Value | Use |
|---|---|---|
| cream | #FAF6ED | Background |
| wood | #C6A17D | Shelf, tray edge |
| sage / forest | #A8B89A / #526D50 | Selection / primary action, focus |
| terracotta, mustard, dustyBlue, lavender | #D6A08C #E7CB83 #A5BCCB #C7BDD9 | Area identity, only as a tint |
| ink / inkSoft | #343B32 / #5F665B | Text. The brief's #70776B gives 4.3:1 on cream, below AA for body text, so it is darkened |
| white | #FFFFFF | Paper, cards |

Learning materials keep authentic colours (`MaterialColors`): pink tower #E58FA5, brown stair #7A4A2B, red rods #C2322D, number rods red/blue, golden beads #D9A528, geometric solids blue. These never follow the theme.

High-contrast mode darkens ink and outlines every piece.

## Type
**Andika** (SIL OFL) for Latin: made for new readers, with single-storey *a* and *g* that match how children write. Noto Sans Tamil and Noto Sans Devanagari follow. Sizes 15 / 18 / 22 / 28 / 40; scales to 200 %.

## Shape, space, touch
Radius 20 (cards), 28 (tray). Spacing in 4s. Child targets at least 64 dp, parent targets at least 48 dp. One soft shadow under an object; none on interface chrome.

## Icons
Child controls are large rounded glyphs with a spoken label. A real object is used in place of an icon wherever one exists.

## Illustration
Two families, both rendered in the same light by `tool/assets/render_objects.py`:
1. **Real things** (fruit, vegetables, kitchen, solids): 3D models.
2. **Wooden figures** (animals, vehicles, clothes, weather): painted puzzle pieces with engraved lines. They look like classroom toys, so they never pretend to be photographs.

No faces on objects, except the feelings cards.

## Motion
150–350 ms, ease-out, one thing at a time. A piece that does not fit slides home; it does not shake. No confetti, bounce loops or parallax. Reduced motion makes moves instant and stills the Peace Corner scenes.

## Logo
A seedling whose two leaves open above three roots: growth above, independence below. Forest and sage on cream. Keep clear space of one leaf; do not add a face, outline or gradient.
