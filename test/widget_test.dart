import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fv/data/models.dart';
import 'package:fv/data/visit_repository.dart';
import 'package:fv/main.dart';
import 'package:fv/state/providers.dart';
import 'package:fv/state/today_controller.dart';
import 'package:fv/ui/widgets/sync_chip.dart';

import 'test_support.dart';

class _DraftRepository extends VisitRepository {
  _DraftRepository() : super(memoryDatabase());
  VisitDraft? draft;
  String? submittedId;

  @override
  Future<VisitDraft?> loadDraft() async => draft;
  @override
  Future<void> saveDraft(VisitDraft draft) async => this.draft = draft;
  @override
  Future<void> saveVisit({
    required String id,
    required String shopName,
    required Outcome outcome,
    String? note,
    int? tzOffsetMinutes,
  }) async {
    submittedId = id;
    draft = null;
  }
}

Visit _visit(int index, SyncStatus status, Outcome outcome) => Visit(
  id: '$index',
  shopName: 'Market $index',
  outcome: outcome,
  note: null,
  capturedAtUtc: DateTime.utc(2026, 1, 1, 10, index),
  tzOffsetMinutes: 330,
  syncStatus: status,
  attemptCount: 1,
  lastAttemptAt: null,
  nextAttemptAt: null,
  lastError: null,
  syncedAt: null,
);

void main() {
  final rows = [
    _visit(4, SyncStatus.synced, Outcome.orderPlaced),
    _visit(3, SyncStatus.pending, Outcome.followUp),
    _visit(2, SyncStatus.synced, Outcome.orderPlaced),
    _visit(1, SyncStatus.failed, Outcome.shopClosed),
  ];

  testWidgets('closing a form offers Continue draft and submitting clears it', (
    tester,
  ) async {
    final store = _DraftRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          repositoryProvider.overrideWithValue(store),
          recentShopsProvider.overrideWith(
            (ref) => Stream.value(['North Cafe']),
          ),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            ref.read(syncProvider).pause();
            return FieldVisitsApp(draft: ref.watch(draftProvider).value);
          },
        ),
      ),
    );
    await tester.tap(find.text('Log visit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('North Cafe'));
    await tester.tap(find.text('Follow-up'));
    await tester.pumpAndSettle();
    final id = store.draft!.formId;
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue draft'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller!.text,
      'North Cafe',
    );
    await tester.tap(find.text('Save visit'));
    await tester.pumpAndSettle();
    expect(store.submittedId, id);
    expect(find.text('Saved on device'), findsOneWidget);
    expect(find.text('Continue draft'), findsNothing);
  });

  testWidgets('FV opens on Home with a clear empty state', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: FieldVisitsApp()));
    expect(find.widgetWithText(AppBar, 'Field Visits'), findsOneWidget);
    expect(find.text('No visits yet today.'), findsOneWidget);
    expect(find.text('All visits synced'), findsNothing);
    expect(find.text('Continue draft'), findsNothing);
    expect(find.text('Log visit'), findsOneWidget);
  });

  testWidgets('Home summarizes all visits and View all opens the full list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 960);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(child: FieldVisitsApp(visits: AsyncData(rows))),
    );
    expect(find.text('2 Orders'), findsOneWidget);
    expect(find.text('1 Follow-up'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.textContaining('1 visit needs attention'), findsOneWidget);
    expect(find.byType(SyncChip), findsNWidgets(3));
    expect(find.text('Market 1'), findsNothing);
    await tester.tap(find.text('View all'));
    await tester.pump();
    expect(find.text('Market 1'), findsOneWidget);
    expect(find.text('Retry all failed'), findsOneWidget);
    await tester.tap(find.text('Home'));
    await tester.pump();
    expect(find.text('Recent visits'), findsOneWidget);
    await tester.tap(find.widgetWithText(InkWell, 'Visits').last);
    await tester.pump();
    expect(find.text('Today’s visits'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'small screens with larger text keep navigation and draft accessible',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        ProviderScope(
          child: FieldVisitsApp(
            visits: AsyncData(rows),
            draft: const VisitDraft(formId: 'draft', shopName: 'Bay Foods'),
          ),
        ),
      );
      await tester.ensureVisible(find.text('Continue draft'));
      await tester.pump();
      expect(find.text('Bay Foods'), findsOneWidget);
      expect(find.text('Log visit').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
