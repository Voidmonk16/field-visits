import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme.dart';
import 'data/models.dart';
import 'state/providers.dart';
import 'state/today_controller.dart';
import 'ui/screens/today_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  runApp(const ProviderScope(child: _Session()));
}

class _Session extends ConsumerStatefulWidget {
  const _Session();
  @override
  ConsumerState<_Session> createState() => _SessionState();
}

class _SessionState extends ConsumerState<_Session>
    with WidgetsBindingObserver {
  late final StreamSubscription<List<ConnectivityResult>> _connectivity;
  bool? _connected;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final engine = ref.read(syncProvider);
    unawaited(engine.wake());
    _connectivity = Connectivity().onConnectivityChanged.listen(
      (results) {
        final connected = results.any(
          (result) => result != ConnectivityResult.none,
        );
        if (_connected == false && connected) {
          unawaited(engine.connectionRestored());
        }
        _connected = connected;
      },
      onError: (Object error) {
        // Connectivity is only a hint. Persisted timers still drive delivery.
        debugPrint('Connectivity unavailable: $error');
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final engine = ref.read(syncProvider);
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(todayProvider);
      ref.invalidate(draftProvider);
      unawaited(engine.resume());
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      engine.pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_connectivity.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FieldVisitsApp(
    visits: ref.watch(todayProvider),
    draft: ref.watch(draftProvider).value,
  );
}

class FieldVisitsApp extends StatelessWidget {
  const FieldVisitsApp({
    super.key,
    this.visits = const AsyncData([]),
    this.draft,
  });
  final AsyncValue<List<Visit>> visits;
  final VisitDraft? draft;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Field Visits',
      debugShowCheckedModeBanner: false,
      theme: fieldVisitsTheme,
      home: TodayScreen(visits: visits, draft: draft),
    );
  }
}
