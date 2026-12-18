import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_database.dart';
import '../data/visit_repository.dart';
import '../sync/fake_backend.dart';
import '../sync/sync_engine.dart';
import '../sync/visit_backend.dart';

final databaseProvider = Provider((ref) {
  final database = AppDatabase();
  ref.onDispose(() => unawaited(database.close()));
  return database;
});

final repositoryProvider = Provider(
  (ref) => VisitRepository(ref.watch(databaseProvider)),
);
final backendProvider = Provider((ref) => FakeBackend());

final syncProvider = Provider((ref) {
  final engine = SyncEngine(
    ref.watch(repositoryProvider),
    ref.watch(backendProvider),
  );
  ref.onDispose(engine.dispose);
  return engine;
});

final signalProvider = NotifierProvider<SignalController, SignalMode>(
  SignalController.new,
);

class SignalController extends Notifier<SignalMode> {
  @override
  SignalMode build() => ref.watch(backendProvider).mode;

  void select(SignalMode mode) {
    if (state == mode) return;
    ref.read(backendProvider).mode = mode;
    state = mode;
    if (mode == SignalMode.online) {
      unawaited(ref.read(syncProvider).connectionRestored());
    }
  }
}
