import '../core/constants.dart';

enum Outcome {
  orderPlaced,
  followUp,
  noOrder,
  shopClosed,
  notInterested;

  String get label => outcomeLabels[index];
}

enum SyncStatus {
  pending('Waiting'),
  syncing('Syncing'),
  synced('Synced'),
  failed('Needs attention');

  const SyncStatus(this.label);
  final String label;
}

class Visit {
  const Visit({
    required this.id,
    required this.shopName,
    required this.outcome,
    required this.note,
    required this.capturedAtUtc,
    required this.tzOffsetMinutes,
    required this.syncStatus,
    required this.attemptCount,
    required this.lastAttemptAt,
    required this.nextAttemptAt,
    required this.lastError,
    required this.syncedAt,
  });

  final String id;
  final String shopName;
  final Outcome outcome;
  final String? note;
  final DateTime capturedAtUtc;
  final int tzOffsetMinutes;
  final SyncStatus syncStatus;
  final int attemptCount;
  final DateTime? lastAttemptAt;
  final DateTime? nextAttemptAt;
  final String? lastError;
  final DateTime? syncedAt;

  // Wall-clock fields for display only. Never use this value for scheduling.
  DateTime get captureTime =>
      capturedAtUtc.add(Duration(minutes: tzOffsetMinutes));
}

class VisitDraft {
  const VisitDraft({
    required this.formId,
    required this.shopName,
    this.outcome,
    this.note,
  });

  final String formId;
  final String shopName;
  final Outcome? outcome;
  final String? note;
}

class VisitSummary {
  VisitSummary(List<Visit> visits) {
    for (final visit in visits) {
      final status = visit.syncStatus;
      _counts[status] = count(status) + 1;
      if (status == SyncStatus.pending || status == SyncStatus.syncing) {
        if (oldestWaitingAt == null ||
            visit.capturedAtUtc.isBefore(oldestWaitingAt!)) {
          oldestWaitingAt = visit.capturedAtUtc;
        }
      }
    }
  }

  final _counts = <SyncStatus, int>{};
  DateTime? oldestWaitingAt;
  int count(SyncStatus status) => _counts[status] ?? 0;
  int get waiting => count(SyncStatus.pending) + count(SyncStatus.syncing);
  int get total =>
      waiting + count(SyncStatus.failed) + count(SyncStatus.synced);
}
