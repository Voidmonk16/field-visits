import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import 'providers.dart';

final todayProvider = StreamProvider<List<Visit>>((ref) {
  final now = DateTime.now();
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  final rollover = Timer(tomorrow.difference(now), () => ref.invalidateSelf());
  ref.onDispose(rollover.cancel);
  return ref.watch(repositoryProvider).watchToday();
});

final summaryProvider = Provider(
  (ref) => ref.watch(todayProvider).whenData(VisitSummary.new),
);

final recentShopsProvider = StreamProvider(
  (ref) => ref.watch(repositoryProvider).watchRecentShops(),
);

final draftProvider = FutureProvider(
  (ref) => ref.watch(repositoryProvider).loadDraft(),
);
