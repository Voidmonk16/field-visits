import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/clock.dart';
import '../data/models.dart';
import '../data/visit_repository.dart';
import '../sync/sync_engine.dart';

class LogVisitController extends ChangeNotifier {
  LogVisitController(
    this._repo,
    this._sync, {
    VisitDraft? draft,
    VisitIdGenerator generateId = newVisitId,
  }) : id = draft?.formId ?? generateId(),
       shop = draft?.shopName ?? '',
       note = draft?.note ?? '',
       outcome = draft?.outcome;

  final VisitRepository _repo;
  final SyncEngine _sync;
  final String id;
  String shop;
  String note;
  Outcome? outcome;
  bool saving = false;
  String? error;
  String? draftError;

  Future<void> _writes = Future.value();
  Future<void> get draftSettled => _writes;
  int _revision = 0;
  bool _disposed = false;

  void editShop(String text) {
    shop = text;
    _edited();
  }

  void editNote(String text) {
    note = text;
    _edited();
  }

  void select(Outcome? value) {
    outcome = value;
    _edited();
  }

  void _edited() {
    if (saving) return;
    error = null;
    _queueDraft();
    notifyListeners();
  }

  void _queueDraft() {
    // Serialize writes and skip obsolete snapshots waiting behind a slow write.
    final revision = ++_revision;
    _writes = _writes.then((_) async {
      if (revision != _revision) return;
      try {
        if (shop.trim().isEmpty && outcome == null && note.trim().isEmpty) {
          await _repo.clearDraft(id);
        } else {
          await _repo.saveDraft(
            VisitDraft(
              formId: id,
              shopName: shop,
              outcome: outcome,
              note: note,
            ),
          );
        }
        if (draftError == null) return;
        draftError = null;
      } catch (_) {
        draftError =
            'Draft could not be saved. Keep this form open and try Save.';
      }
      if (!_disposed && !saving) notifyListeners();
    });
  }

  Future<bool> save() async {
    if (saving) return false;
    final selected = outcome;
    if (shop.trim().isEmpty || selected == null) {
      error = 'Enter a shop name and choose an outcome.';
      notifyListeners();
      return false;
    }
    saving = true;
    error = null;
    // Cancel queued writes, then settle the active write before atomic save.
    _revision++;
    notifyListeners();
    await _writes;
    try {
      await _repo.saveVisit(
        id: id,
        shopName: shop,
        outcome: selected,
        note: note.trim().isEmpty ? null : note.trim(),
      );
    } catch (_) {
      saving = false;
      error =
          'Could not save on this device. Check available storage and try again.';
      _queueDraft();
      if (!_disposed) notifyListeners();
      return false;
    }
    unawaited(_sync.wake());
    return true;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
