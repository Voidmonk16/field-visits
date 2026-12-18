import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/models.dart';
import '../../state/providers.dart';
import '../../state/today_controller.dart';
import 'sync_chip.dart';
import 'shop_avatar.dart';
import '../../core/theme.dart';

class VisitSheet extends ConsumerWidget {
  const VisitSheet(this.initial, {super.key});
  final Visit initial;

  Widget _detail(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(label, style: const TextStyle(color: muted)),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider).value;
    final visit =
        today?.where((v) => v.id == initial.id).firstOrNull ?? initial;
    final time = DateFormat('d MMM, HH:mm:ss');
    final canRetry =
        visit.syncStatus == SyncStatus.pending ||
        visit.syncStatus == SyncStatus.failed;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ShopAvatar(visit.shopName),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        visit.shopName,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${visit.outcome.label} · ${time.format(visit.captureTime)}',
                        style: const TextStyle(color: muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (visit.note case final note?)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 18),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: canvas,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(note, style: const TextStyle(fontSize: 16)),
              ),
            const Divider(height: 36),
            SyncChip(visit.syncStatus),
            const SizedBox(height: 8),
            _detail('Attempts', '${visit.attemptCount}'),
            _detail(
              'Last attempt',
              visit.lastAttemptAt == null
                  ? 'None'
                  : time.format(visit.lastAttemptAt!.toLocal()),
            ),
            if (visit.syncedAt case final at?)
              _detail('Acknowledged', time.format(at.toLocal())),
            if (visit.lastError case final error?) _detail('Last error', error),
            if (canRetry)
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => ref.read(syncProvider).retry(visit.id),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
