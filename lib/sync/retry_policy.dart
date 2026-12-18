import '../core/clock.dart';
import '../core/constants.dart';
import 'visit_backend.dart';

enum DeliveryAction { acknowledge, retry, fail }

extension Classification on DeliveryResult {
  DeliveryAction get action => switch (this) {
    DeliveryResult.accepted ||
    DeliveryResult.alreadyExists => DeliveryAction.acknowledge,
    DeliveryResult.rejected ||
    DeliveryResult.unauthorized => DeliveryAction.fail,
    DeliveryResult.offline ||
    DeliveryResult.timeout ||
    DeliveryResult.serverError ||
    DeliveryResult.rateLimited => DeliveryAction.retry,
  };

  String get message => switch (this) {
    DeliveryResult.offline => 'No connection. Will retry.',
    DeliveryResult.timeout => 'No response. Will retry.',
    DeliveryResult.serverError => 'Server unavailable. Will retry.',
    DeliveryResult.rateLimited => 'Server busy. Will retry.',
    DeliveryResult.rejected => 'The server rejected this visit.',
    DeliveryResult.unauthorized => 'Permission denied.',
    DeliveryResult.accepted || DeliveryResult.alreadyExists => 'Synced',
  };
}

class RetryPolicy {
  RetryPolicy({RandomSource? random}) : _random = random ?? randomFraction;
  final RandomSource _random;

  Duration delay(int attemptCount, {Duration? retryAfter}) {
    assert(attemptCount > 0);
    // Stop doubling at the cap even if a device has been offline for days.
    var ceiling = retryBase;
    for (var i = 1; i < attemptCount && ceiling < retryCap; i++) {
      ceiling *= 2;
    }
    if (ceiling > retryCap) ceiling = retryCap;
    final jitter = ceiling * _random();
    return retryAfter != null && retryAfter > jitter ? retryAfter : jitter;
  }
}
