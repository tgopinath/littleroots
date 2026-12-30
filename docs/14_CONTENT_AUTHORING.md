# 14. Content authoring

Everything a child sees comes from `tool/content/`. `build.py` checks it and writes `assets/content/*.json`, `assets/translations/*.json` and `docs/03_CURRICULUM.md`. Never edit those by hand.

```bash
python3 tool/content/build.py                         # everything except the map
python3 tool/content/build.py countries.geojson       # also the continents (Natural Earth 1:110m admin 0)
```

| File | Holds |
|---|---|
| `activities.py` | Activities, one `A(...)` call each |
| `guides.txt` | Real-world ideas, `|`-separated |
| `names.txt`, `labels.txt`, `strings.txt` | Object names, labels, interface text: `key|en|ta|hi` |
| `stories.py`, `parent_guide.py`, `strokes.py` | Stories, parent topics, tracing paths |
| `inventory.txt` | The brief's activity list, used for the curriculum table |

## Add an activity
```python
A(P, 31, 'sort_shells', ('Sorting shells', '…', '…'), ('Put the same shells together.', '…', '…'),
  'Notice small differences.', '3-5', 'sort', S(bins(...), a='shell', b='snail'), 'shell_walk', 'visual')
```
Arguments: area, number, slug, title, spoken line, objective, ages, type, config, real-world guide, then optional `corr`, `tier`, `icon`, `safety`, `langs`, `done`. Types and config are in [the engine document](07_ACTIVITY_ENGINE.md). A new one needs no Dart.

## Faces
A picture is written `kind:arguments`.

| Face | Draws |
|---|---|
| `o:apple` | Object picture `assets/objects/apple.webp` |
| `h:cup` | Its shadow |
| `t:cat` | A written card |
| `s:circle:2B5EA6` | A geometric shape and colour |
| `c:blue:2B5EA6` | A colour tablet |
| `k:stripes:A5553F` | A sock: plain, stripes, dots, checks or zigzag |
| `f:4` | A card with the numeral 4 |
| `q:5:apple` | A quantity: five apples |
| `b:ten`, `rod:7`, `r:1/3`, `coin:5` | Beads, number rod, fraction, coin |
| `a:bell` | A sound box that plays `bell.wav` |
| `m:africa:6FA05A` | A continent |

Or a map: `{face, label: {en, ta, hi}, name: key}` to change what is written or spoken. `face.dart` has the full set.

## Rules the build enforces
Three languages, a picture and name for every object, a sound file for every sound, a real-world guide for every activity, and none of: wrong, fail, score, points, win, lose, hurry, bad.

## Rules only people can check
- One new difficulty at a time; correct proportions and counts.
- The material shows the mistake. If it cannot, use `visual` or `open`, not a message.
- One short sentence to the child. No praise, no urgency.
- Safety names the real hazard and what the adult does.
- New items stay `review: pending` until an educator and native speakers sign.

## Add a picture or sound
Add the object to `tool/assets/render_objects.py` or the sound to `tool/make_sounds.py`, record its source in [assets](09_ASSETS.md), and add its name to `names.txt`. Only original, public-domain, OFL or licensed work.

## Recorded narration
Put a recording at `assets/narration/<lang>/<key>.m4a`, where the key is the activity id, and list the folder under `assets:` in `pubspec.yaml`. It is used before the device's voice.
