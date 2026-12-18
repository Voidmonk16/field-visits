import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../data/models.dart';
import 'sync_chip.dart';
import 'shop_avatar.dart';
import '../../core/theme.dart';
import 'visit_sheet.dart';

class VisitTile extends StatelessWidget {
  const VisitTile(this.visit, {super.key});
  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final stacked =
        MediaQuery.textScalerOf(context).scale(14) > 17 ||
        MediaQuery.sizeOf(context).width < 375 ||
        visit.syncStatus == SyncStatus.failed;
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (_) => VisitSheet(visit),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
          child: Row(
            children: [
              ShopAvatar(visit.shopName),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      visit.shopName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${visit.outcome.label} · ${visitTime(visit)}',
                      style: const TextStyle(fontSize: 13, color: muted),
                    ),
                    if (stacked)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: SyncChip(visit.syncStatus),
                      ),
                  ],
                ),
              ),
              if (!stacked) ...[
                const SizedBox(width: 6),
                SyncChip(visit.syncStatus),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
