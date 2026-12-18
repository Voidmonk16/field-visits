import '../core/constants.dart';
import '../data/models.dart';
import 'visit_backend.dart';

class FakeBackend implements VisitBackend {
  SignalMode mode = SignalMode.online;
  final _stored = <String, Visit>{};

  Map<String, Visit> get stored => Map.unmodifiable(_stored);

  @override
  Future<Delivery> send(Visit visit) async {
    final signal = mode;
    switch (signal) {
      case SignalMode.offline:
        return const Delivery(DeliveryResult.offline);
      case SignalMode.slow:
        await Future<void>.delayed(requestTimeout + const Duration(seconds: 1));
        return const Delivery(DeliveryResult.timeout);
      case SignalMode.serverError:
        return const Delivery(DeliveryResult.serverError);
      case SignalMode.rejecting:
        return const Delivery(
          DeliveryResult.rejected,
          reason: 'The server rejected this visit.',
        );
      case SignalMode.online:
      case SignalMode.commitThenDropResponse:
        if (_stored.containsKey(visit.id)) {
          return const Delivery(DeliveryResult.alreadyExists);
        }
        _stored[visit.id] = visit;
        return Delivery(
          signal == SignalMode.online
              ? DeliveryResult.accepted
              : DeliveryResult.timeout,
        );
    }
  }
}
