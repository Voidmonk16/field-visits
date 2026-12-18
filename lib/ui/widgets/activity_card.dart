import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../data/models.dart';

class ActivityCard extends StatelessWidget {
  const ActivityCard(this.rows, this.summary, {super.key});
  final List<Visit> rows;
  final VisitSummary summary;

  @override
  Widget build(BuildContext context) {
    final total = summary.total;
    final synced = summary.count(SyncStatus.synced);
    final ratio = total == 0 ? 0.0 : synced / total;
    final orders = rows.where((v) => v.outcome == Outcome.orderPlaced).length;
    final followUps = rows.where((v) => v.outcome == Outcome.followUp).length;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        color: teal,
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: const _Contours(),
        child: DefaultTextStyle(
          style: const TextStyle(color: Colors.white, fontSize: 14),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Today’s visits',
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '$total',
                              style: const TextStyle(
                                fontSize: 54,
                                height: 1.06,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox.square(
                      dimension: 94,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Positioned.fill(
                            child: CircularProgressIndicator(
                              value: ratio,
                              strokeCap: StrokeCap.round,
                              strokeWidth: 7,
                              backgroundColor: Colors.white24,
                              color: const Color(0xffa2f4c7),
                              semanticsLabel: '$synced of $total visits synced',
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    total == 0
                                        ? '—'
                                        : '${(ratio * 100).floor()}%',
                                    style: const TextStyle(
                                      fontSize: 21,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const Text(
                                    'Synced',
                                    style: TextStyle(fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Divider(color: Colors.white24),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _metric(
                      Icons.shopping_bag_outlined,
                      orders,
                      orders == 1 ? 'Order' : 'Orders',
                    ),
                    _metric(
                      Icons.event_repeat_rounded,
                      followUps,
                      followUps == 1 ? 'Follow-up' : 'Follow-ups',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _metric(IconData icon, int count, String label) => Expanded(
    child: Row(
      children: [
        Icon(icon, size: 20, color: const Color(0xffa2f4c7)),
        const SizedBox(width: 7),
        Flexible(
          child: Text(
            '$count $label',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _Contours extends CustomPainter {
  const _Contours();
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = const Color(0x13ffffff)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < 11; i++) {
      final x = size.width * .3 + i * 10;
      canvas.drawPath(
        Path()
          ..moveTo(x, -2)
          ..cubicTo(x - 40, 100, x + 125, 60, x + 80, size.height + 30),
        stroke,
      );
    }
  }

  @override
  bool shouldRepaint(_Contours oldDelegate) => false;
}
