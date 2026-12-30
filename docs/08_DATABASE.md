# 8. Database schema (v1)

Encrypted SQLite through Drift. Ids are UUID v4, times are UTC text. Child-owned tables cascade on profile deletion.

| Table | Holds |
|---|---|
| `child_profiles` | nickname, avatar, age group, languages (JSON), access preferences (JSON), recommendations on/off |
| `activity_sessions` | profile, activity, started, seconds, demos watched, finished, repeats |
| `parent_notes` | profile, optional activity, text. Also serves as *ActivityObservations*: an observation is a note tied to an activity |
| `saved_creations` | profile, kind, PNG bytes, created |
| `story_progress` | profile, story, page |
| `preferences` | key/value: *ParentPreferences*, *AudioPreferences*, session reminder |
| `content_packs` | id, version, sha256, bytes, installed |
| `subscription_entitlements` | product, state, updated |
| `consent_records` | document, version, accepted at |
| `data_export_history` | exported at, scope |

Entities from the brief kept out of SQL on purpose:
- **ActivityDefinitions / ActivityCategories**: immutable, versioned, live in validated JSON. Copying them would create a second truth.
- **LearningRecommendations**: computed from sessions each time, so "reset" really forgets.
- **LanguagePreferences / AccessibilityPreferences**: columns on the profile, because they belong to a child.

Not stored: birth date, real name, photo, voice, location, device identifiers, answers right or wrong.

Migrations: `schemaVersion` steps in `AppDatabase.migration`; each new version adds a test that opens the previous one.
