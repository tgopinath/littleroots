# 11. Accessibility plan (target: WCAG 2.2 AA principles)

| Need | What the app does |
|---|---|
| Cannot drag (2.5.7) | Tap a piece, tap its place |
| Blind / low vision | Every piece and place has a name and state; placements are announced; text to 200 % |
| Keyboard / switch | Every control and piece takes focus and activates; visible 3 px focus ring |
| Colour vision | Optional names on colour tablets and sorting pieces; no meaning by colour alone in the interface |
| Deaf / hard of hearing | Every spoken line is also on screen; sound matching shows a wave picture on request |
| Motion sensitivity | Follows the system setting and has its own switch |
| One hand / left hand | Tray mirrors; controls stay in the bottom bar |
| Slow processing | No timers. Narration speed 0.6–1.0 |
| Small motor control | 64 dp targets; generous snapping; accidental brief touches do nothing |

Honest limits: pink tower, tracing and drawing depend on sight or fine movement. Each names a hands-on activity with the same aim. We do not claim to treat any condition.

Test: automated tap-target, label and contrast checks in CI; TalkBack, VoiceOver, Switch Access and 200 % text by hand on real devices before release.
