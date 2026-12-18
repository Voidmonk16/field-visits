import 'package:drift/drift.dart';

import '../core/clock.dart';
import 'app_database.dart';
import 'models.dart';

class VisitRepository {
  VisitRepository(this._db, {this._clock = utcNow});

  final AppDatabase _db;
  final Clock _clock;
  $VisitsTable get _visits => _db.visits;

  Future<void> saveVisit({
    required String id,
    required String shopName,
    required Outcome outcome,
    String? note,
    int? tzOffsetMinutes,
  }) async {
    final shop = shopName.trim();
    if (shop.isEmpty || id.trim().isEmpty) {
      throw ArgumentError('A visit ID and shop name are required.');
    }
    final now = _clock().toUtc();
    await _db.transaction(() async {
      await _db
          .into(_visits)
          .insert(
            VisitsCompanion.insert(
              id: id,
              shopName: shop,
              outcome: outcome,
              note: Value(note),
              capturedAtUtc: now,
              tzOffsetMinutes:
                  tzOffsetMinutes ?? now.toLocal().timeZoneOffset.inMinutes,
            ),
            onConflict: DoNothing(target: [_visits.id]),
          );
      await clearDraft(id);
    });
  }

  Future<VisitDraft?> loadDraft() => _db.select(_db.drafts).getSingleOrNull();

  Future<void> saveDraft(VisitDraft draft) => _db.transaction(() async {
    // Only one form is active. Discard late writes for an already saved form.
    if (await find(draft.formId) != null) return;
    await _db.delete(_db.drafts).go();
    await _db
        .into(_db.drafts)
        .insert(
          DraftsCompanion.insert(
            formId: draft.formId,
            shopName: draft.shopName,
            outcome: Value(draft.outcome),
            note: Value(draft.note),
          ),
        );
  });

  Future<int> clearDraft(String id) =>
      (_db.delete(_db.drafts)..where((d) => d.formId.equals(id))).go();

  Future<Visit?> find(String id) =>
      (_db.select(_visits)..where((v) => v.id.equals(id))).getSingleOrNull();

  // Resubscribe on resume and local midnight. The next calendar day may
  // begin more or less than 24 hours after this one.
  Stream<List<Visit>> watchToday() {
    final now = _clock().toLocal();
    final start = DateTime(now.year, now.month, now.day).toUtc();
    final end = DateTime(now.year, now.month, now.day + 1).toUtc();
    return (_db.select(_visits)
          ..where(
            (v) =>
                v.capturedAtUtc.isBiggerOrEqualValue(
                  start.microsecondsSinceEpoch,
                ) &
                v.capturedAtUtc.isSmallerThanValue(end.microsecondsSinceEpoch),
          )
          ..orderBy([
            (v) => OrderingTerm.desc(v.capturedAtUtc),
            (v) => OrderingTerm.desc(v.rowId),
          ]))
        .watch();
  }

  Stream<VisitSummary> watchSummary() => watchToday().map(VisitSummary.new);

  Stream<List<String>> watchRecentShops({int limit = 5}) {
    final shops = _db.selectOnly(_visits)
      ..addColumns([_visits.shopName])
      ..groupBy([_visits.shopName])
      ..orderBy([
        OrderingTerm.desc(_visits.capturedAtUtc.max()),
        OrderingTerm.asc(_visits.shopName),
      ])
      ..limit(limit);
    return shops.map((row) => row.read(_visits.shopName)!).watch();
  }

  Expression<bool> _due($VisitsTable v, int now) =>
      v.syncStatus.equalsValue(SyncStatus.pending) &
      (v.nextAttemptAt.isNull() | v.nextAttemptAt.isSmallerOrEqualValue(now));

  Future<List<Visit>> dueVisits() {
    final now = _clock().microsecondsSinceEpoch;
    return (_db.select(_visits)
          ..where((v) => _due(v, now))
          ..orderBy([
            (v) => OrderingTerm.asc(v.capturedAtUtc),
            (v) => OrderingTerm.asc(v.rowId),
          ]))
        .get();
  }

  Future<DateTime?> earliestFutureDeadline() async {
    final now = _clock().microsecondsSinceEpoch;
    final next =
        await (_db.select(_visits)
              ..where(
                (v) =>
                    v.syncStatus.equalsValue(SyncStatus.pending) &
                    v.nextAttemptAt.isBiggerThanValue(now),
              )
              ..orderBy([(v) => OrderingTerm.asc(v.nextAttemptAt)])
              ..limit(1))
            .getSingleOrNull();
    return next?.nextAttemptAt;
  }

  Future<Visit?> claim(String id) async {
    final now = _clock().microsecondsSinceEpoch;
    final claimed =
        await (_db.update(
          _visits,
        )..where((v) => v.id.equals(id) & _due(v, now))).writeReturning(
          VisitsCompanion.custom(
            syncStatus: Variable(SyncStatus.syncing.name),
            attemptCount: _visits.attemptCount + const Constant(1),
            lastAttemptAt: Variable(now),
            nextAttemptAt: const Constant(null),
          ),
        );
    return claimed.singleOrNull;
  }

  // A late response from an expired attempt cannot finish a newer claim.
  Future<int> _finish(Visit claim, VisitsCompanion changes) =>
      (_db.update(_visits)..where(
            (v) =>
                v.id.equals(claim.id) &
                v.syncStatus.equalsValue(SyncStatus.syncing) &
                v.attemptCount.equals(claim.attemptCount),
          ))
          .write(changes);

  Future<int> markSynced(Visit claim) => _finish(
    claim,
    VisitsCompanion(
      syncStatus: const Value(SyncStatus.synced),
      syncedAt: Value(_clock().toUtc()),
      lastError: const Value(null),
      nextAttemptAt: const Value(null),
    ),
  );

  Future<int> markRetry(Visit claim, DateTime nextAttemptAt, String error) =>
      _finish(
        claim,
        VisitsCompanion(
          syncStatus: const Value(SyncStatus.pending),
          nextAttemptAt: Value(nextAttemptAt.toUtc()),
          lastError: Value(error),
        ),
      );

  Future<int> markFailed(Visit claim, String error) => _finish(
    claim,
    VisitsCompanion(
      syncStatus: const Value(SyncStatus.failed),
      nextAttemptAt: const Value(null),
      lastError: Value(error),
    ),
  );

  Future<int> _requeue(Expression<bool> Function($VisitsTable) filter) =>
      (_db.update(_visits)..where(filter)).write(
        const VisitsCompanion(
          syncStatus: Value(SyncStatus.pending),
          nextAttemptAt: Value(null),
        ),
      );

  Future<int> requeue(String id) => _requeue(
    (v) =>
        v.id.equals(id) &
        (v.syncStatus.equalsValue(SyncStatus.pending) |
            v.syncStatus.equalsValue(SyncStatus.failed)),
  );

  Future<int> requeueFailed() =>
      _requeue((v) => v.syncStatus.equalsValue(SyncStatus.failed));

  Future<int> clearPendingDeadlines() => _requeue(
    (v) =>
        v.syncStatus.equalsValue(SyncStatus.pending) &
        v.nextAttemptAt.isNotNull(),
  );

  Future<int> resetStuckSyncing() =>
      _requeue((v) => v.syncStatus.equalsValue(SyncStatus.syncing));
}
