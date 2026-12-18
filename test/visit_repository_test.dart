import 'package:flutter_test/flutter_test.dart';
import 'package:fv/data/app_database.dart';
import 'package:fv/data/models.dart';
import 'package:fv/data/visit_repository.dart';

import 'test_support.dart';

void main() {
  late FakeClock clock;
  late VisitRepository repo;

  setUp(() {
    clock = FakeClock(DateTime(2026, 3, 8, 12).toUtc());
  });

  Future<void> save(String id, {String? shop, int? offset}) => repo.saveVisit(
    id: id,
    shopName: shop ?? id,
    outcome: Outcome.orderPlaced,
    tzOffsetMinutes: offset,
  );

  Future<Visit> read(String id) async => (await repo.find(id))!;
  Future<Visit> claim(String id) async => (await repo.claim(id))!;

  test('persistence across reopen uses a file-backed database', () async {
    final file = FileDatabase();
    repo = VisitRepository(file.db, clock: clock.call);
    await repo.saveVisit(
      id: 'a',
      shopName: '  Market  ',
      outcome: Outcome.followUp,
      note: 'Friday',
    );
    await save('b');
    final deadline = clock.now.add(const Duration(microseconds: 123456));
    await repo.markRetry(await claim('b'), deadline, 'Offline');
    await repo.saveDraft(const VisitDraft(formId: 'c', shopName: 'Bakery'));
    repo = VisitRepository(await file.reopen(), clock: clock.call);

    final visit = await read('a');
    expect(visit.shopName, 'Market');
    expect(visit.note, 'Friday');
    expect(visit.outcome, Outcome.followUp);
    expect(visit.syncStatus, SyncStatus.pending);
    expect(visit.attemptCount, 0);
    expect(visit.capturedAtUtc, clock.now);
    expect(visit.capturedAtUtc.isUtc, isTrue);
    expect((await repo.dueVisits()).single.id, 'a');
    expect((await read('b')).nextAttemptAt, deadline);
    expect((await read('b')).attemptCount, 1);
    expect((await repo.loadDraft())?.formId, 'c');
  });

  group('in-memory SQLite', () {
    late AppDatabase db;
    setUp(() {
      db = memoryDatabase();
      repo = VisitRepository(db, clock: clock.call);
    });

    test(
      'today uses current local boundaries and preserves capture time',
      () async {
        final start = DateTime(2026, 3, 8).toUtc();
        final end = DateTime(2026, 3, 9).toUtc();
        const tick = Duration(microseconds: 1);
        clock.now = start.subtract(tick);
        await save('before', offset: 840);
        clock.now = start;
        await save('first', offset: -720);
        clock.now = end.subtract(tick);
        await save('last', offset: 840);
        clock.now = end;
        await save('after', offset: -720);
        clock.now = start;
        final rows = await repo.watchToday().first;
        expect(rows.map((v) => v.id), ['last', 'first']);
        expect(
          rows.last.captureTime,
          start.subtract(const Duration(hours: 12)),
        );
        expect(
          rows.first.captureTime,
          end.subtract(tick).add(const Duration(hours: 14)),
        );
        expect((await repo.dueVisits()).map((v) => v.id), [
          'before',
          'first',
          'last',
          'after',
        ]);
      },
    );

    test('double save with the same ID produces one visit', () async {
      await Future.wait([save('a'), save('a')]);
      expect(await repo.watchToday().first, hasLength(1));
      await repo.markSynced(await claim('a'));
      await save('a', shop: 'replacement');
      final visit = await read('a');
      expect(visit.shopName, 'a');
      expect(visit.syncStatus, SyncStatus.synced);
      expect(visit.attemptCount, 1);
      expect(await repo.dueVisits(), isEmpty);
    });

    test('draft is cleared atomically with save', () async {
      const draft = VisitDraft(
        formId: 'a',
        shopName: 'A',
        outcome: Outcome.noOrder,
        note: 'Later',
      );
      await repo.saveDraft(draft);
      // Abort the second write, after the visit has already been inserted.
      await db.customStatement("""
      CREATE TRIGGER fail_clear BEFORE DELETE ON drafts
      BEGIN SELECT RAISE(ABORT, 'simulated storage failure'); END
    """);
      await expectLater(
        save('a'),
        throwsA(
          predicate<Object>(
            (e) => e.toString().contains('simulated storage failure'),
          ),
        ),
      );
      expect(await repo.find('a'), isNull);
      expect((await repo.loadDraft())?.note, 'Later');
      await db.customStatement('DROP TRIGGER fail_clear');
      await save('a');
      expect(await repo.find('a'), isNotNull);
      expect(await repo.loadDraft(), isNull);
      await repo.saveDraft(draft);
      expect(await repo.loadDraft(), isNull);
    });

    test(
      'invalid input and duplicate submissions preserve another draft',
      () async {
        await save('a');
        await repo.saveDraft(const VisitDraft(formId: 'b', shopName: 'New'));
        await expectLater(save('b', shop: '  '), throwsArgumentError);
        await save('a');
        expect((await repo.loadDraft())?.formId, 'b');
        expect(await repo.find('b'), isNull);
        expect(await repo.clearDraft('b'), 1);
        expect(await repo.loadDraft(), isNull);
      },
    );

    test('only one claim succeeds and stale completions are ignored', () async {
      await save('a');
      final results = await Future.wait([repo.claim('a'), repo.claim('a')]);
      final first = results.whereType<Visit>().single;
      expect(first.syncStatus, SyncStatus.syncing);
      expect(first.lastAttemptAt, clock.now);
      expect(first.attemptCount, 1);
      expect(await repo.requeue('a'), 0);
      final due = clock.now.add(const Duration(seconds: 3));
      await repo.markRetry(first, due, 'Timeout');
      expect(await repo.claim('a'), isNull);
      expect(await repo.earliestFutureDeadline(), due);
      clock.now = due;
      expect(await repo.earliestFutureDeadline(), isNull);
      expect((await repo.dueVisits()).single.lastError, 'Timeout');
      final second = await claim('a');
      expect(second.attemptCount, 2);
      expect(second.nextAttemptAt, isNull);
      expect(await repo.markSynced(first), 0);
      expect((await read('a')).syncStatus, SyncStatus.syncing);
      await repo.markSynced(second);
      final synced = await read('a');
      expect(synced.syncedAt, due);
      expect(synced.lastError, isNull);
      expect(await repo.requeue('a'), 0);
    });

    test(
      'recovery, reconnect and manual retry target separate states',
      () async {
        for (final id in ['a', 'b', 'c', 'd']) {
          await save(id);
        }
        await claim('a');
        final deadline = clock.now.add(const Duration(minutes: 1));
        await repo.markRetry(await claim('b'), deadline, 'Offline');
        await repo.markFailed(await claim('c'), 'Rejected');
        await repo.markRetry(
          await claim('d'),
          deadline.add(const Duration(seconds: 1)),
          'Busy',
        );
        expect(await repo.resetStuckSyncing(), 1);
        expect((await repo.dueVisits()).single.id, 'a');
        expect((await read('a')).attemptCount, 1);
        expect(await repo.earliestFutureDeadline(), deadline);
        expect(await repo.requeue('d'), 1);
        expect(await repo.clearPendingDeadlines(), 1);
        expect(await repo.earliestFutureDeadline(), isNull);
        expect((await read('c')).lastError, 'Rejected');
        expect((await read('c')).syncStatus, SyncStatus.failed);
        expect(await repo.requeue('c'), 1);
        await repo.markFailed(await claim('c'), 'Still rejected');
        expect(await repo.requeueFailed(), 1);
        expect(await repo.dueVisits(), hasLength(4));
      },
    );

    test(
      'summary counts syncing as waiting and recent shops are distinct',
      () async {
        for (final id in ['a', 'b', 'c', 'd']) {
          await save(id, shop: id == 'd' ? 'a' : id);
          clock.advance(const Duration(minutes: 1));
        }
        await repo.markSynced(await claim('a'));
        await claim('b');
        await repo.markFailed(await claim('c'), 'Invalid');
        final summary = await repo.watchSummary().first;
        expect(summary.total, 4);
        expect(summary.waiting, 2);
        for (final status in SyncStatus.values) {
          expect(summary.count(status), 1);
        }
        expect(summary.oldestWaitingAt, (await read('b')).capturedAtUtc);
        expect(await repo.watchRecentShops().first, ['a', 'c', 'b']);
        expect(await repo.watchRecentShops(limit: 2).first, ['a', 'c']);
      },
    );
  });
}
