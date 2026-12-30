# Publishing checklist

Nothing here has been submitted. Boxes are for the person who does it.

## 1. People
- [ ] Montessori educator signs each activity (`review: approved`)
- [ ] Tamil and Hindi native speakers sign all text
- [ ] Lawyer reviews privacy policy, terms, consent and the store declarations
- [ ] Sessions with children, with their parents' written consent

## 2. Product
- [ ] Letter sounds and narration recorded; animal recordings licensed
- [ ] Contact address and public policy page added (`lib/core/privacy/documents.dart`, version 1.0)
- [ ] Tested on a low-cost Android phone, an Android tablet, an iPhone and an iPad
- [ ] TalkBack, VoiceOver, switch access, 200 % text, left hand
- [ ] Voice navigation checked with the network off
- [ ] Sound delay of piano and drums checked on devices
- [ ] iOS: network traffic watched for one full session; expected: none except the store

## 3. Purchases
- [ ] Create `littleroots_monthly`, `littleroots_yearly` (one subscription group), `littleroots_lifetime` (one-time)
- [ ] Prices: ₹149, ₹999, ₹2,499
- [ ] Decide on receipt validation. The app trusts the device's store today, and does not notice an expired plan by itself until the store reports it
- [ ] Build with `--dart-define=LR_FULL_LIBRARY=false`
- [ ] Buy, cancel, restore and reinstall with test accounts

## 4. Google Play
- [ ] Upload key made, kept outside git, `android/key.properties` filled
- [ ] `flutter build appbundle --release`; raise the build number each time
- [ ] Store listing, icon, feature graphic, phone and tablet screenshots
- [ ] [Data safety](DATA_SAFETY.md), [target audience, Families and rating](AUDIENCE_AND_RATING.md)
- [ ] [Closed test](CLOSED_TESTING.md), then production

## 5. App Store
- [ ] Bundle id, team, signing in Xcode
- [ ] [Privacy answers](DATA_SAFETY.md), age rating, Kids Category choice
- [ ] **Encryption question.** The app encrypts its database with SQLite3 Multiple Ciphers, which is not part of iOS. `ITSAppUsesNonExemptEncryption` is left unset on purpose; answer it with legal advice, then set it
- [ ] iPhone and iPad screenshots, [reviewer notes](REVIEWER_NOTES.md), TestFlight

## 6. After
- [ ] Reply address watched daily for the first month
- [ ] Staged rollout: 10 %, 50 %, 100 %
