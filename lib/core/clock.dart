import 'dart:math';

import 'package:uuid/uuid.dart';

typedef Clock = DateTime Function();
typedef RandomSource = double Function();
typedef VisitIdGenerator = String Function();

DateTime utcNow() => DateTime.now().toUtc();

final RandomSource randomFraction = Random().nextDouble;

String newVisitId() => const Uuid().v4();
