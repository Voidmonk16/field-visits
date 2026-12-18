import 'package:drift/drift.dart';

import 'models.dart';

// Preserve sub-second ordering and retry deadlines through SQLite round trips.
class UtcInstant extends TypeConverter<DateTime, int> {
  const UtcInstant();

  @override
  DateTime fromSql(int value) =>
      DateTime.fromMicrosecondsSinceEpoch(value, isUtc: true);

  @override
  int toSql(DateTime value) => value.microsecondsSinceEpoch;
}

@UseRowClass(Visit)
class Visits extends Table {
  TextColumn get id => text()();
  TextColumn get shopName => text()();
  TextColumn get outcome => textEnum<Outcome>()();
  TextColumn get note => text().nullable()();
  IntColumn get capturedAtUtc => integer().map(const UtcInstant())();
  IntColumn get tzOffsetMinutes => integer()();
  TextColumn get syncStatus =>
      textEnum<SyncStatus>().clientDefault(() => SyncStatus.pending.name)();
  IntColumn get attemptCount => integer().withDefault(const Constant(0))();
  IntColumn get lastAttemptAt => integer().map(const UtcInstant()).nullable()();
  IntColumn get nextAttemptAt => integer().map(const UtcInstant()).nullable()();
  TextColumn get lastError => text().nullable()();
  IntColumn get syncedAt => integer().map(const UtcInstant()).nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@UseRowClass(VisitDraft)
class Drafts extends Table {
  TextColumn get formId => text()();
  TextColumn get shopName => text()();
  TextColumn get outcome => textEnum<Outcome>().nullable()();
  TextColumn get note => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {formId};
}
