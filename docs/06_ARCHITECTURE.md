# 6. Technical architecture

Flutter 3.50 / Dart 3.14, feature-first.

```
lib/app          app, router, state (Riverpod)
lib/core         theme · database (Drift, encrypted SQLite) · audio · localization · privacy · voice
lib/engine       definition (schema + validation) · board (pieces/slots) · activities (one widget per interaction)
lib/features     classroom · explore · real_world · peace_corner · stories · gallery · onboarding · parent
lib/shared       components
assets/content   activities.json · real_world.json · stories.json · objects.json · guide.json
tool/            content authoring, object rendering, sound synthesis, icons
```

## Decisions
| Decision | Why |
|---|---|
| Flutter widgets + CustomPainter; **Flame not included** | No activity needs a game loop or physics engine. Water, stacking and pendulum-like motion are small painters. Saves size and battery |
| No Rive/Lottie | Motion is a handful of tweens |
| Learning areas are data, not feature folders | Eight near-identical folders would hold no code. One shelf screen reads the catalogue |
| Content is authored in `tool/content/*.py` and compiled to JSON | One validated source in three languages; the app only reads JSON and never runs downloaded code |
| Database encrypted (sqlite3mc), key in Keychain/Keystore | Children's records at rest |
| No INTERNET permission | The strongest privacy promise is one the OS enforces |
| Audio synthesised by `tool/make_sounds.py` | Original, licence-free, small |
| Own speech channel (`Speech.kt`, `AppDelegate.swift`) instead of a plugin | Needs one call and one answer; chooses only voices installed on the device; every remaining iOS plugin works with Swift Package Manager, so CocoaPods is not needed |
| Local notifications not included | Session reminders appear in the app at a natural stopping point |

## Flow of one piece of work
`activities.json` → `ActivityDefinition.parse` (validates) → `ActivityScreen` (Listen/Watch/Return, timing) → interaction widget → `onReady` → `ActivitySessions` row → recommender and dashboard read it.

## Failure behaviour
Bad content item: skipped and reported in the parent's content screen. Missing voice: text and demonstration still work. Database cannot open: a plain error screen with "try again", never a silent wipe.
