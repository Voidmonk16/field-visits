import '../data/models.dart';

enum SignalMode {
  online('Online'),
  offline('Offline'),
  slow('Slow'),
  serverError('Server error'),
  rejecting('Rejecting'),
  commitThenDropResponse('Commit then drop response');

  const SignalMode(this.label);
  final String label;
}

enum DeliveryResult {
  accepted,
  alreadyExists,
  offline,
  timeout,
  serverError,
  rateLimited,
  rejected,
  unauthorized,
}

class Delivery {
  const Delivery(this.result, {this.retryAfter, this.reason});

  final DeliveryResult result;
  final Duration? retryAfter;
  final String? reason;
}

abstract interface class VisitBackend {
  Future<Delivery> send(Visit visit);
}
