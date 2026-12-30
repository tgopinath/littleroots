# 13. Acceptance criteria

| # | Criterion | Evidence |
|---|---|---|
| A1 | Every bundled activity validates and builds | `test/unit/content_test.dart`, `all_phone_test.dart` and its three companions |
| A2 | Every board activity can be finished with a finger, start to end | `board_touch_test.dart` |
| A3 | Wrong size never enters a `fit` slot; a wrong tower is accepted and is not "ready" | `board_logic_test.dart` |
| A4 | Pink tower is 10 cubes, 1–10 cm, one colour | `materials_test.dart` |
| A5 | Drag and tap both place a piece; one that does not belong goes back | `board_touch_test.dart` |
| A6 | Listen, Watch and Return exist on every activity, 64 dp or larger | `all_*_test.dart` |
| A7 | Deleting a profile leaves no row in any table | `database_test.dart` |
| A8 | Child screens contain no purchase, link or setting | `flows_test.dart` |
| A9 | All UI keys and all child text exist in EN, TA and HI | `content_test.dart` |
| A10 | No banned words ("wrong", "fail", "score"…) in child text | `content_test.dart` |
| A11 | At least 60 real-world guides, each with every required field | `content_test.dart` |
| A12 | No INTERNET permission in the release manifest | CI step |
| A13 | Phone, tablet, landscape and 200 % text show no overflow | `all_*_test.dart`, `flows_test.dart` |
| A15 | Every demonstration runs, ends, and puts the tray back | `demos_test.dart` |
| A16 | Set-up, first work, return and saved record; gate; new policy version | `flows_test.dart` |
| A14 | Android and iOS release builds succeed | CI |

Human sign-off (educator, translators, lawyer, device testing) is separate and listed in `12_MILESTONES.md`.
