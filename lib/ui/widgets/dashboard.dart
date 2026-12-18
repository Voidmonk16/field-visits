import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/theme.dart';
import '../../data/models.dart';
import 'activity_card.dart';

class Dashboard extends StatelessWidget {
  const Dashboard({
    super.key,
    required this.rows,
    required this.summary,
    required this.draft,
    required this.onLog,
    required this.onViewAll,
  });
  final List<Visit> rows;
  final VisitSummary summary;
  final VisitDraft? draft;
  final VoidCallback onLog;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final greeting = now.hour < 12
        ? 'Good morning'
        : now.hour < 17
        ? 'Good afternoon'
        : 'Good evening';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          greeting,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            letterSpacing: -.85,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          DateFormat('EEEE, d MMMM').format(now),
          style: const TextStyle(fontSize: 15, color: muted),
        ),
        const SizedBox(height: 18),
        ActivityCard(rows, summary),
        if (summary.total > 0)
          Padding(padding: const EdgeInsets.only(top: 14), child: _health()),
        if (draft case final unfinished?)
          Padding(
            padding: const EdgeInsets.only(top: 18),
            child: Material(
              color: const Color(0xffe1f3ee),
              borderRadius: BorderRadius.circular(16),
              child: ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                leading: const Icon(Icons.edit_note_rounded, color: teal),
                title: const Text(
                  'Continue draft',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  unfinished.shopName.trim().isEmpty
                      ? 'Unfinished visit'
                      : unfinished.shopName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: onLog,
              ),
            ),
          ),
        const SizedBox(height: 16),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Recent visits',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -.4,
                ),
              ),
            ),
            if (rows.isNotEmpty)
              TextButton(onPressed: onViewAll, child: const Text('View all')),
          ],
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _health() {
    final failed = summary.count(SyncStatus.failed);
    final syncing = summary.count(SyncStatus.syncing);
    final waiting = summary.count(SyncStatus.pending);
    final messages = [
      if (failed > 0)
        '$failed ${failed == 1 ? 'visit needs' : 'visits need'} attention',
      if (syncing > 0) '$syncing syncing',
      if (waiting > 0) '$waiting saved on device, waiting to sync',
    ];
    final color = failed > 0
        ? SyncColors.failed
        : summary.waiting > 0
        ? SyncColors.pending
        : SyncColors.synced;
    return Row(
      children: [
        Icon(
          failed > 0
              ? Icons.error_outline
              : summary.waiting > 0
              ? Icons.schedule
              : Icons.cloud_done_outlined,
          color: color,
          size: 20,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            messages.isEmpty ? 'All visits synced' : messages.join(' · '),
            style: TextStyle(fontWeight: FontWeight.w600, color: color),
          ),
        ),
      ],
    );
  }
}
