import 'package:drift/drift.dart';

class ChildProfiles extends Table {
  TextColumn get id => text()();
  TextColumn get nickname => text().withLength(min: 1, max: 24)();
  TextColumn get avatar => text()();
  TextColumn get ageGroup => text()();
  TextColumn get language => text()();
  TextColumn get secondLanguage => text().nullable()();
  TextColumn get access => text().withDefault(const Constant('{}'))();
  BoolColumn get recommendations => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

@TableIndex(name: 'sessions_profile', columns: {#profileId, #startedAt})
class ActivitySessions extends Table {
  TextColumn get id => text()();
  TextColumn get profileId => text().references(ChildProfiles, #id, onDelete: KeyAction.cascade)();
  TextColumn get activityId => text()();
  DateTimeColumn get startedAt => dateTime()();
  IntColumn get seconds => integer().withDefault(const Constant(0))();
  IntColumn get demos => integer().withDefault(const Constant(0))();
  IntColumn get repeats => integer().withDefault(const Constant(0))();
  BoolColumn get finished => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}

class ParentNotes extends Table {
  TextColumn get id => text()();
  TextColumn get profileId => text().references(ChildProfiles, #id, onDelete: KeyAction.cascade)();
  TextColumn get activityId => text().nullable()();
  TextColumn get body => text()();
  DateTimeColumn get createdAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

class SavedCreations extends Table {
  TextColumn get id => text()();
  TextColumn get profileId => text().references(ChildProfiles, #id, onDelete: KeyAction.cascade)();
  TextColumn get kind => text()();
  BlobColumn get png => blob()();
  DateTimeColumn get createdAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

class StoryProgress extends Table {
  TextColumn get profileId => text().references(ChildProfiles, #id, onDelete: KeyAction.cascade)();
  TextColumn get storyId => text()();
  IntColumn get page => integer()();
  @override
  Set<Column> get primaryKey => {profileId, storyId};
}

class Preferences extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {key};
}

class ContentPacks extends Table {
  TextColumn get id => text()();
  TextColumn get version => text()();
  TextColumn get sha256 => text()();
  BlobColumn get content => blob()();
  DateTimeColumn get installedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

class SubscriptionEntitlements extends Table {
  TextColumn get productId => text()();
  TextColumn get state => text()();
  DateTimeColumn get updatedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {productId};
}

class ConsentRecords extends Table {
  TextColumn get id => text()();
  TextColumn get document => text()();
  TextColumn get version => text()();
  DateTimeColumn get acceptedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}

class DataExportHistory extends Table {
  TextColumn get id => text()();
  TextColumn get scope => text()();
  DateTimeColumn get exportedAt => dateTime()();
  @override
  Set<Column> get primaryKey => {id};
}
