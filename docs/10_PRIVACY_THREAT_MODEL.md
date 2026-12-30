# 10. Child privacy threat model

**Data held:** nickname, avatar, age band, activity times, parent notes, drawings. On this device only, encrypted.

| Threat | Risk | Control | Left over |
|---|---|---|---|
| App or SDK sends data out | High | No INTERNET permission on Android; no analytics, ads or crash SDK | iOS has no such permission; checked by dependency review and proxy test |
| Lost or shared phone | Med | DB encrypted, key in Keystore/Keychain; excluded from cloud backup | An unlocked phone shows the app |
| Child reaches purchases, links, settings | Med | Parental gate (written-number task), closes on leaving | A gate deters, it is **not** verifiable consent |
| Child deletes work or profiles | Med | Behind gate, second confirmation | – |
| Microphone misuse | High | Off by default; parent enables; press to talk; on-device recognition required; nothing recorded or saved | Depends on the OS recogniser honouring on-device mode |
| Export leaks a child's record | Med | Parent-only, plain warning, logged locally | The parent chooses where it goes |
| Tampered content pack | Med | SHA-256 manifest; JSON only; schema validation | Needs a signing key before remote packs ship |
| Sibling sees another's record | Low | Records keyed by profile; history only in parent area | – |
| Profile not really deleted | Med | Cascade + `secure_delete` + test on every table | OS-level snapshots |
| Creepy inference | High | No scores, no diagnosis, no cross-child comparison; recommender is five readable rules | – |

## Legal review still required
COPPA, GDPR/UK Age Appropriate Design Code, India DPDP Act and Rules, Google Play Families, Apple Kids Category. **No compliance is claimed.** Verifiable parental consent is not built, because nothing is collected off the device; if any network feature arrives, consent must be designed first.
