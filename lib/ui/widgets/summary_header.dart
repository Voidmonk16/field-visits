import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatters.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../state/providers.dart';

class SummaryHeader extends ConsumerWidget {
  const SummaryHeader(this.summary, {super.key});
  final VisitSummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final failed = summary.count(SyncStatus.failed);
    final oldest = summary.oldestWaitingAt;
    final metrics = [
      ('Visits', summary.total, const Color(0xff102422)),
      ('Synced', summary.count(SyncStatus.synced), SyncColors.synced),
      ('Waiting', summary.waiting, SyncColors.pending),
      ('Failed', failed, SyncColors.failed),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: line),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 14),
        child: Column(
          children: [
            LayoutBuilder(
              builder: (context, box) {
                final columns =
                    box.maxWidth >= MediaQuery.textScalerOf(context).scale(264)
                    ? 4
                    : 2;
                return Wrap(
                  runSpacing: 12,
                  children: [
                    for (final (label, count, color) in metrics)
                      SizedBox(
                        width: box.maxWidth / columns,
                        child: Column(
                          children: [
                            Text(
                              '$count',
                              style: TextStyle(
                                fontSize: 25,
                                height: 1.2,
                                fontWeight: FontWeight.bold,
                                color: color,
                              ),
                            ),
                            Text(
                              label,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
            if (oldest != null || failed > 0) ...[
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  if (oldest != null) _WaitingAge(oldest),
                  if (failed > 0)
                    TextButton.icon(
                      onPressed: () => ref.read(syncProvider).retryFailed(),
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Retry all failed'),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WaitingAge extends StatefulWidget {
  const _WaitingAge(this.since);
  final DateTime since;

  @override
  State<_WaitingAge> createState() => _WaitingAgeState();
}

class _WaitingAgeState extends State<_WaitingAge> {
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 10), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final age = DateTime.now().difference(widget.since);
    return Text('Oldest wait · ${waitingAge(age)}');
  }
}
