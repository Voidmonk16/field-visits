import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fv/data/models.dart';
import 'package:fv/data/visit_repository.dart';
import 'package:fv/sync/fake_backend.dart';
import 'package:fv/sync/retry_policy.dart';
import 'package:fv/sync/sync_engine.dart';
import 'package:fv/sync/visit_backend.dart';

import 'test_support.dart';

class _Backend implements VisitBackend {
  _Backend(this.sendVisit);
  final Future<Delivery> Function(Visit) sendVisit;
  final calls = <String>[];

  @override
  Future<Delivery> send(Visit visit) {
    calls.add(visit.id);
    return sendVisit(visit);
  }
}

void main() {
  late FakeClock clock;
  late FakeBackend fake;
  late VisitRepository repo;
  late SyncEngine engine;
  const ok = Delivery(DeliveryResult.accepted);

  SyncEngine worker(
    VisitBackend backend, {
    Duration timeout = const Duration(seconds: 5),
  }) {
    final sync = SyncEngine(
      repo,
      backend,
      clock: clock.call,
      policy: RetryPolicy(random: fixedRandom(1)),
      timeout: timeout,
    );
    addTearDown(sync.dispose);
    return sync;
  }

  Future<void> save(String id) =>
      repo.saveVisit(id: id, shopName: id, outcome: Outcome.followUp);
  Future<Visit> read(String id) async => (await repo.find(id))!;

  setUp(() {
    clock = FakeClock(DateTime.utc(2026, 2, 1, 12));
    fake = FakeBackend();
  });

  test('startup recovers syncing visits after file reopen', () async {
    final file = FileDatabase();
    repo = VisitRepository(file.db, clock: clock.call);
    await save('a');
    final claim = (await repo.claim('a'))!;
    await fake.send(claim);
    repo = VisitRepository(await file.reopen(), clock: clock.call);
    expect((await read('a')).syncStatus, SyncStatus.syncing);
    await worker(fake).wake();
    expect((await read('a')).syncStatus, SyncStatus.synced);
    expect((await read('a')).attemptCount, 2);
    expect(fake.stored.keys, ['a']);
  });

  group('sync', () {
    setUp(() {
      repo = VisitRepository(memoryDatabase(), clock: clock.call);
      engine = worker(fake);
    });

    test('lost response retry creates one server visit', () async {
      fake.mode = SignalMode.commitThenDropResponse;
      await save('a');
      await engine.wake();
      expect((await read('a')).syncStatus, SyncStatus.pending);
      final first = fake.stored['a']!;
      clock.advance(const Duration(seconds: 5));
      await engine.wake();
      expect((await read('a')).syncStatus, SyncStatus.synced);
      expect((await read('a')).attemptCount, 2);
      expect(fake.stored.values.single, same(first));
    });

    test('server errors persist capped backoff', () async {
      fake.mode = SignalMode.serverError;
      await save('a');
      for (final seconds in [5, 10, 20, 40, 80, 160, 320, 640, 900, 900]) {
        await engine.wake();
        final row = await read('a');
        final delay = Duration(seconds: seconds);
        expect(row.nextAttemptAt, clock.now.add(delay));
        engine.pause();
        await engine.resume();
        expect((await read('a')).attemptCount, row.attemptCount);
        clock.advance(delay);
      }
    });

    test('invalid payload fails without a retry loop', () async {
      fake.mode = SignalMode.rejecting;
      await save('a');
      await engine.wake();
      clock.advance(const Duration(days: 2));
      await engine.resume();
      final row = await read('a');
      expect(row.attemptCount, 1);
      expect(row.syncStatus, SyncStatus.failed);
      expect(row.lastError, contains('rejected'));
      expect(row.nextAttemptAt, isNull);
      fake.mode = SignalMode.online;
      await engine.retry('a');
      expect((await read('a')).syncStatus, SyncStatus.synced);
    });

    test('one rejected visit does not block the rest', () async {
      final backend = _Backend(
        (v) async => v.id == 'a' ? const Delivery(DeliveryResult.rejected) : ok,
      );
      await save('a');
      await save('b');
      await worker(backend).wake();
      expect(backend.calls, ['a', 'b']);
      expect((await read('a')).syncStatus, SyncStatus.failed);
      expect((await read('b')).syncStatus, SyncStatus.synced);
    });

    test('concurrent runs do not double-send', () async {
      final backend = _Backend((v) async => ok);
      final sync = worker(backend);
      await save('a');
      await Future.wait([sync.wake(), sync.wake(), sync.resume()]);
      expect(backend.calls, ['a']);
      expect((await read('a')).attemptCount, 1);
    });

    test('visit saved during active sync is eventually delivered', () async {
      final started = Completer<void>();
      final response = Completer<Delivery>();
      final backend = _Backend((v) async {
        if (v.id == 'a') {
          started.complete();
          return response.future;
        }
        return ok;
      });
      final sync = worker(backend);
      await save('a');
      final run = sync.wake();
      await started.future;
      await save('b');
      final next = sync.wake();
      response.complete(ok);
      await Future.wait([run, next]);
      expect(backend.calls, ['a', 'b']);
      expect((await read('b')).syncStatus, SyncStatus.synced);
    });

    test('request timeout is retryable and releases the claim', () async {
      final lateResponse = Completer<Delivery>();
      final backend = _Backend(
        (v) async => v.id == 'a' ? lateResponse.future : ok,
      );
      final sync = worker(backend, timeout: const Duration(milliseconds: 15));
      await save('a');
      await save('b');
      await sync.wake();
      lateResponse.complete(ok);
      final row = await read('a');
      expect(row.syncStatus, SyncStatus.pending);
      expect(row.lastError, contains('No response'));
      expect(row.nextAttemptAt, clock.now.add(const Duration(seconds: 5)));
      expect((await read('b')).syncStatus, SyncStatus.synced);
      await sync.retry('a');
      expect((await read('a')).syncStatus, SyncStatus.synced);
    });

    test(
      'going online makes backed-off visits due but leaves failed ones alone',
      () async {
        fake.mode = SignalMode.rejecting;
        await save('failed');
        await engine.wake();
        fake.mode = SignalMode.offline;
        for (final id in ['a', 'b', 'c']) {
          await save(id);
        }
        await engine.wake();
        expect(await repo.dueVisits(), isEmpty);
        fake.mode = SignalMode.online;
        await engine.connectionRestored();
        expect(fake.stored.keys, unorderedEquals(['a', 'b', 'c']));
        expect((await read('failed')).syncStatus, SyncStatus.failed);
        await engine.retryFailed();
        expect((await read('failed')).syncStatus, SyncStatus.synced);
      },
    );

    test('paused worker defers older visits until resume', () async {
      engine.pause();
      await save('old');
      await engine.wake();
      expect((await read('old')).attemptCount, 0);
      clock.advance(const Duration(days: 1));
      expect(await repo.watchToday().first, isEmpty);
      await engine.resume();
      expect((await read('old')).syncStatus, SyncStatus.synced);
    });

    test('timer retries without a new external wake', () async {
      var attempts = 0;
      final backend = _Backend(
        (v) async =>
            ++attempts == 1 ? const Delivery(DeliveryResult.serverError) : ok,
      );
      clock.now = DateTime.now().toUtc();
      final liveRepo = repo;
      final sync = SyncEngine(
        liveRepo,
        backend,
        clock: clock.call,
        policy: RetryPolicy(random: fixedRandom(.01)),
      );
      addTearDown(sync.dispose);
      await liveRepo.saveVisit(
        id: 'timer',
        shopName: 'Market',
        outcome: Outcome.followUp,
      );
      await sync.wake();
      clock.advance(const Duration(milliseconds: 50));
      await liveRepo
          .watchToday()
          .firstWhere((rows) => rows.single.syncStatus == SyncStatus.synced)
          .timeout(const Duration(seconds: 3));
      expect(attempts, 2);
    });
  });
}
