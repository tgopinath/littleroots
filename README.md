# LittleRoots
**Grow naturally. Learn independently.** A Montessori-inspired learning world for children aged 2–8, by BanianTree. Android and iOS, phone and tablet. English, Tamil, Hindi.

LittleRoots works offline, has no accounts, advertising or analytics, and keeps every record encrypted on the device. It is *inspired by* Montessori principles; it is not certified by, or affiliated with, any Montessori organisation, and it does not replace physical materials.

**State:** working MVP, not released. Educator, native-speaker, legal, device and child testing are open: [milestones](docs/12_MILESTONES.md).

## Run
Flutter 3.50.4 (Dart 3.14). Android: JDK 21, SDK 37. iOS: Xcode with Swift Package Manager.

```bash
flutter pub get
flutter run
```

## Check
```bash
dart analyze lib test
flutter test                                   # logic, every activity, every screen, whole journeys
LR_SHOTS=build/shots flutter test test/screenshots --run-skipped   # pictures of every screen
```
Run one `flutter test` at a time; two in the same folder fight over native build files.

## Build
```bash
flutter build appbundle --release              # Play
flutter build ios --release --no-codesign      # then sign in Xcode
```
Release signing reads `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`). Keep it and the keystore out of git; without it the build uses a debug key. `--dart-define=LR_FULL_LIBRARY=false` turns on the free/full split once store products exist.

## Change content
Edit `tool/content/`, then `python3 tool/content/build.py`. See [content authoring](docs/14_CONTENT_AUTHORING.md). After changing database tables: `dart run build_runner build`.

## Documents
[PRD](docs/01_PRD.md) · [Montessori alignment](docs/02_MONTESSORI_ALIGNMENT.md) · [Curriculum](docs/03_CURRICULUM.md) · [Navigation](docs/04_NAVIGATION.md) · [Design system](docs/05_DESIGN_SYSTEM.md) · [Architecture](docs/06_ARCHITECTURE.md) · [Activity engine](docs/07_ACTIVITY_ENGINE.md) · [Database](docs/08_DATABASE.md) · [Assets](docs/09_ASSETS.md) · [Privacy threat model](docs/10_PRIVACY_THREAT_MODEL.md) · [Accessibility](docs/11_ACCESSIBILITY.md) · [Milestones](docs/12_MILESTONES.md) · [Acceptance](docs/13_ACCEPTANCE.md) · [Content authoring](docs/14_CONTENT_AUTHORING.md) · [Brand](docs/15_BRAND.md) · [Publishing](docs/store/PUBLISHING.md)
