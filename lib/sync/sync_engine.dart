import 'dart:async';

import '../core/clock.dart';
import '../core/constants.dart';
import '../data/models.dart';
import '../data/visit_repository.dart';
import 'retry_policy.dart';
import 'visit_backend.dart';

class SyncEngine {
  SyncEngine(
    this._repo,
    this._backend, {
    this._clock = utcNow,
    RetryPolicy? policy,
    this.timeout = requestTimeout,
  }) : _policy = policy ?? RetryPolicy();

  final VisitRepository _repo;
  final VisitBackend _backend;
  final Clock _clock;
  final RetryPolicy _policy;
  final Duration timeout;
  Timer? _timer;
  Future<void>? _active;
  bool _rerunRequested = false;
  bool _recovered = false;
  bool _foreground = true;
  bool _disposed = false;

  void pause() {
    _foreground = false;
    _timer?.cancel();
  }

  void dispose() {
    _disposed = true;
    pause();
  }

  Future<void> resume() {
    _foreground = true;
    return wake();
  }

  Future<void> connectionRestored() async {
    await _repo.clearPendingDeadlines();
    await wake();
  }

  Future<void> retry(String id) async {
    await _repo.requeue(id);
    await wake();
  }

  Future<void> retryFailed() async {
    await _repo.requeueFailed();
    await wake();
  }

  // All triggers share one drain, including triggers during startup recovery.
  Future<void> wake() {
    if (!_foreground || _disposed) return Future.value();
    _timer?.cancel();
    _rerunRequested = true;
    return _active ??= _drain();
  }

  Future<void> _drain() async {
    try {
      if (!_recovered) {
        await _repo.resetStuckSyncing();
        _recovered = true;
      }
      while (_foreground && !_disposed) {
        _rerunRequested = false;
        // Read the deadline first so one passing during either query is
        // picked up in the due list or results in an immediate timer.
        final deadline = await _repo.earliestFutureDeadline();
        final batch = await _repo.dueVisits();
        for (final visit in batch) {
          if (!_foreground || _disposed) return;
          final claim = await _repo.claim(visit.id);
          if (claim != null) await _deliver(claim);
        }
        if (batch.isNotEmpty || _rerunRequested) continue;
        if (deadline != null && _foreground && !_disposed) {
          _timer = Timer(deadline.difference(_clock()), wake);
        }
        // No await between this check and releasing ownership in finally.
        if (!_rerunRequested) return;
        _timer?.cancel();
      }
    } finally {
      _active = null;
    }
  }

  Future<void> _deliver(Visit claim) async {
    Delivery response;
    try {
      response = await _backend.send(claim).timeout(timeout);
    } on TimeoutException {
      response = const Delivery(DeliveryResult.timeout);
    } on Exception {
      response = const Delivery(DeliveryResult.serverError);
    }
    if (_disposed) return;
    final error = response.reason ?? response.result.message;
    switch (response.result.action) {
      case DeliveryAction.acknowledge:
        await _repo.markSynced(claim);
      case DeliveryAction.retry:
        final delay = _policy.delay(
          claim.attemptCount,
          retryAfter: response.retryAfter,
        );
        await _repo.markRetry(claim, _clock().add(delay), error);
      case DeliveryAction.fail:
        await _repo.markFailed(claim, error);
    }
  }
}
