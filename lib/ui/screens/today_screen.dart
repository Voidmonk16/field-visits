import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';
import '../../state/today_controller.dart';
import '../../sync/visit_backend.dart';
import '../widgets/dashboard.dart';
import '../widgets/field_navigation.dart';
import '../widgets/signal_panel.dart';
import '../widgets/summary_header.dart';
import '../widgets/visit_tile.dart';
import 'log_visit_screen.dart';

class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({super.key, required this.visits, this.draft});

  final VisitDraft? draft;
  final AsyncValue<List<Visit>> visits;

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  final _scroll = ScrollController();
  String? _inserted;
  bool _home = true;

  void _show(bool home) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() => _home = home);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _log(BuildContext context) async {
    final saved = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => LogVisitScreen(
          onDraftClosed: () {
            if (mounted) ref.invalidate(draftProvider);
          },
        ),
      ),
    );
    if (saved != null && mounted && context.mounted) {
      ref.invalidate(draftProvider);
      if (_scroll.hasClients) _scroll.jumpTo(0);
      setState(() => _inserted = saved);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Row(
              children: [
                Icon(Icons.check_circle_outline, color: Colors.white),
                SizedBox(width: 10),
                Expanded(child: Text('Saved on device')),
              ],
            ),
            duration: Duration(seconds: 2),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(signalProvider);

    return PopScope(
      canPop: _home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_home) _show(true);
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 68,
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: teal,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.storefront_rounded,
                  size: 22,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FittedBox(
                  alignment: Alignment.centerLeft,
                  fit: BoxFit.scaleDown,
                  child: Text(_home ? 'Field Visits' : 'Today’s visits'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: teal,
                backgroundColor: const Color(0xffe2eeea),
                minimumSize: const Size(48, 40),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              icon: const Icon(Icons.tune),
              label: Text(
                mode == SignalMode.commitThenDropResponse
                    ? 'Drop response'
                    : mode.label,
              ),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (_) => const SignalPanel(),
              ),
            ),
            const SizedBox(width: 20),
          ],
        ),
        body: widget.visits.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const Center(
            child: Text('Could not load visits. Reopen the app to retry.'),
          ),
          data: (rows) {
            final summary = VisitSummary(rows);
            final visible = _home ? rows.take(3).toList() : rows;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              controller: _scroll,
              children: [
                if (_home)
                  Dashboard(
                    rows: rows,
                    summary: summary,
                    draft: widget.draft,
                    onLog: () => _log(context),
                    onViewAll: () => _show(false),
                  )
                else ...[
                  SummaryHeader(summary),
                  const SizedBox(height: 18),
                ],
                if (rows.isEmpty)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 24, 12, 24),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: Color(0xffe3f4ef),
                          child: Icon(
                            Icons.storefront_outlined,
                            size: 36,
                            color: Color(0xff00594f),
                          ),
                        ),
                        SizedBox(height: 18),
                        Text(
                          'No visits yet today.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Log your first visit, even without a signal.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                for (final visit in visible) ...[
                  if (_inserted == visit.id)
                    TweenAnimationBuilder<double>(
                      key: ValueKey(visit.id),
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 480),
                      curve: Curves.easeOut,
                      onEnd: () {
                        if (_inserted == visit.id) {
                          setState(() => _inserted = null);
                        }
                      },
                      builder: (_, progress, child) => Opacity(
                        opacity: progress,
                        child: Transform.translate(
                          offset: Offset(0, 12 * (1 - progress)),
                          child: child,
                        ),
                      ),
                      child: VisitTile(visit),
                    )
                  else
                    VisitTile(visit, key: ValueKey(visit.id)),
                  const SizedBox(height: 9),
                ],
              ],
            );
          },
        ),
        bottomNavigationBar: FieldNavigation(
          home: _home,
          onTab: _show,
          onLog: () => _log(context),
        ),
      ),
    );
  }
}
