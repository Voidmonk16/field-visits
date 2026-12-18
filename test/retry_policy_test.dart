import 'package:flutter_test/flutter_test.dart';
import 'package:fv/core/constants.dart';
import 'package:fv/sync/retry_policy.dart';
import 'package:fv/sync/visit_backend.dart';

import 'test_support.dart';

void main() {
  test('first failure delay is at most 5 s', () {
    for (final fraction in [0.0, 0.5, 1.0]) {
      final policy = RetryPolicy(random: fixedRandom(fraction));
      expect(policy.delay(1), const Duration(seconds: 5) * fraction);
    }
  });

  test('full jitter applies after capping and respects retry-after', () {
    final policy = RetryPolicy(random: fixedRandom(.5));
    expect(policy.delay(2), const Duration(seconds: 5));
    expect(policy.delay(100000), retryCap * .5);
    expect(
      policy.delay(1, retryAfter: const Duration(minutes: 20)),
      const Duration(minutes: 20),
    );
    expect(
      policy.delay(3, retryAfter: Duration.zero),
      const Duration(seconds: 10),
    );
  });

  test('classifies all backend results', () {
    expect(
      {for (final result in DeliveryResult.values) result: result.action},
      {
        DeliveryResult.accepted: DeliveryAction.acknowledge,
        DeliveryResult.alreadyExists: DeliveryAction.acknowledge,
        DeliveryResult.timeout: DeliveryAction.retry,
        DeliveryResult.offline: DeliveryAction.retry,
        DeliveryResult.serverError: DeliveryAction.retry,
        DeliveryResult.rateLimited: DeliveryAction.retry,
        DeliveryResult.rejected: DeliveryAction.fail,
        DeliveryResult.unauthorized: DeliveryAction.fail,
      },
    );
  });
}
