import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/models.dart';

class SyncChip extends StatelessWidget {
  const SyncChip(this.status, {super.key});
  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (status) {
      SyncStatus.pending => (SyncColors.pending, Icons.schedule_rounded),
      SyncStatus.syncing => (SyncColors.syncing, Icons.sync),
      SyncStatus.synced => (
        SyncColors.synced,
        Icons.check_circle_outline_rounded,
      ),
      SyncStatus.failed => (SyncColors.failed, Icons.error_outline_rounded),
    };
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: Container(
        key: ValueKey(status),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .09),
          borderRadius: BorderRadius.circular(24),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (status == SyncStatus.syncing)
              SizedBox.square(
                dimension: 15,
                child: CircularProgressIndicator(color: color, strokeWidth: 2),
              )
            else
              Icon(icon, size: 16, color: color),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                status.label,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
