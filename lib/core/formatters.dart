import 'package:intl/intl.dart';

import '../data/models.dart';

final _time = DateFormat('HH:mm');

String visitTime(Visit visit) => _time.format(visit.captureTime);

String waitingAge(Duration elapsed) {
  if (elapsed.inMinutes < 1) return 'under 1 min';
  if (elapsed.inHours < 1) return '${elapsed.inMinutes} min';
  final minutes = elapsed.inMinutes.remainder(60);
  return minutes == 0
      ? '${elapsed.inHours} h'
      : '${elapsed.inHours} h $minutes min';
}
