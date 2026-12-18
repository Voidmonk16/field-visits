import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/log_visit_controller.dart';
import '../../state/providers.dart';
import '../widgets/outcome_chips.dart';
import '../widgets/shop_field.dart';

class LogVisitScreen extends ConsumerStatefulWidget {
  const LogVisitScreen({super.key, this.onDraftClosed});
  final VoidCallback? onDraftClosed;

  @override
  ConsumerState<LogVisitScreen> createState() => _LogVisitScreenState();
}

class _LogVisitScreenState extends ConsumerState<LogVisitScreen> {
  final _shop = TextEditingController();
  final _note = TextEditingController();
  LogVisitController? _form;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final repo = ref.read(repositoryProvider);
    try {
      final draft = await repo.loadDraft();
      if (!mounted) return;
      final form = LogVisitController(
        repo,
        ref.read(syncProvider),
        draft: draft,
      );
      _shop.text = form.shop;
      _note.text = form.note;
      setState(() => _form = form);
    } catch (_) {
      if (mounted) setState(() => _loadFailed = true);
    }
  }

  @override
  void dispose() {
    _shop.dispose();
    _note.dispose();
    _form?.dispose();
    super.dispose();
  }

  Future<void> _save(LogVisitController form) async {
    FocusScope.of(context).unfocus();
    if (await form.save() && mounted) Navigator.pop(context, form.id);
  }

  @override
  Widget build(BuildContext context) {
    final form = _form;
    if (form == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Log visit')),
        body: Center(
          child: _loadFailed
              ? TextButton(
                  onPressed: () {
                    setState(() => _loadFailed = false);
                    _restore();
                  },
                  child: const Text('Could not load draft. Try again'),
                )
              : const CircularProgressIndicator(),
        ),
      );
    }
    return ListenableBuilder(
      listenable: form,
      builder: (context, _) => PopScope<String>(
        canPop: !form.saving,
        onPopInvokedWithResult: (bool popped, String? id) async {
          if (!popped || id != null) return;
          final callback = widget.onDraftClosed;
          await form.draftSettled;
          callback?.call();
        },
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Log visit'),
            automaticallyImplyLeading: !form.saving,
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [
                      Text(
                        'Shop',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      ShopField(
                        controller: _shop,
                        onChanged: form.saving ? null : form.editShop,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Outcome',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      OutcomeChips(
                        value: form.outcome,
                        onChanged: form.saving ? null : form.select,
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Note (optional)',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _note,
                        enabled: !form.saving,
                        minLines: 3,
                        maxLines: 6,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText: 'Add details about this visit',
                          alignLabelWithHint: true,
                        ),
                        onChanged: form.editNote,
                      ),
                    ],
                  ),
                ),
                if (form.error ?? form.draftError case final message?)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      message,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: form.saving ? null : () => _save(form),
                      child: Text(form.saving ? 'Saving…' : 'Save visit'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
