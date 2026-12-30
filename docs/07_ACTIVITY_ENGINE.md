# 7. Activity engine

An activity is data. A new one needs no Dart unless it needs a new kind of interaction.

## Definition (`schemaVersion` 1)
| Field | Meaning |
|---|---|
| `id`, `area`, `order` | e.g. `mathematics.spindle_box` |
| `title`, `say` | `{en, ta, hi}`; `say` is the one-sentence instruction, spoken by Listen |
| `objective`, `ages`, `materials`, `safety` | For parents |
| `type`, `config` | Interaction and its initial state |
| `correction` | `fit` (won't go in) · `visual` (looks wrong) · `supply` (runs out) · `open` (nothing to correct) |
| `demo` | `auto`: Watch plays the first correct moves |
| `completion` | `arranged`, `explored` or `open` |
| `alternatives` | Access routes, e.g. `tap_to_place`, `labels`, `captions` |
| `assets` | Pictures and sounds used, checked to exist |
| `extension` | A real-world guide id (required) |
| `review`, `version`, `tier` | `pending`/`approved`, content version, `free`/`full` |

## Interaction types
| Type | Used for |
|---|---|
| `board` layouts `sort` `match` `fit` `sequence` `stack` `count` `build` `beads` | Drag and drop, matching, shape fitting, sorting, sequencing, counting, stacking, assembly, puzzles, audio matching |
| `trace` | Letters, numerals, shapes |
| `lesson` | Three-period lesson, vocabulary, parts of things |
| `pour` `scrub` `frame` | Practical life |
| `draw` `mix` `music` | Open creative work |
| `predict` | Float/sink, magnetism |
| `dial` | Clock, moon, day and night |
| `scene` | Grace and courtesy |
| `memory` | Visual memory |

## The board
A layout turns `config` into **pieces** and **slots**. The board owns all interaction, so every layout gets drag, multi-touch, tap-then-tap, keyboard, screen-reader labels, left-hand mirroring and demonstrations without extra code.

`Slot.accepts` decides `fit`. With `visual`, a slot takes any piece and the picture shows the truth. `BoardLogic` is plain Dart and unit-tested.

Guidance: after three tries that do not fit, a quiet line offers "Would you like to see how?". It never speaks unasked.

## Safety of content
JSON only. Unknown types, missing languages, missing assets or a missing extension fail validation. A pack is accepted only when its SHA-256 matches its manifest.
