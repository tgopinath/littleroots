# Data safety and privacy answers (draft)

Check against the final build before submitting.

## Google Play Data safety
| Question | Answer | Why |
|---|---|---|
| Does the app collect or share required user data types? | No | Nothing leaves the device; there is no INTERNET permission |
| Data processed only on the device | Nickname, age group, activity record, notes, drawings | Not "collected" in Google's sense |
| Audio | Not collected | Off by default; recognised on the device while a button is held; not stored |
| Purchase history | Handled by Google Play | The app stores the active product id locally |
| Encrypted in transit | Not applicable | No transfer |
| Can users ask for deletion? | They delete it themselves: Grown-ups > Privacy | |
| Permissions | `RECORD_AUDIO`, `BILLING` | |
| Advertising id | Not used; permission removed | |

## App Store privacy
**Data Not Collected.** `ios/Runner/PrivacyInfo.xcprivacy`: tracking off, no tracking domains, no collected data; the app's own code calls no required-reason API, and packages that do carry their own manifests. Confirm in Xcode's privacy report.

Microphone text shown by iOS: "Used only while the hold-to-speak button is pressed, so your child can open places by voice. Nothing is recorded."
