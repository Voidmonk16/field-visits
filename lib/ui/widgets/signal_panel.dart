import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/providers.dart';
import '../../sync/visit_backend.dart';

class SignalPanel extends ConsumerWidget {
  const SignalPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(signalProvider);
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
        children: [
          const ListTile(
            title: Text(
              'Signal simulator',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            subtitle: Text('Choose how the test server responds.'),
          ),
          for (final mode in SignalMode.values)
            ListTile(
              selected: mode == selected,
              selectedTileColor: Theme.of(context).colorScheme.primaryContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              title: Text(mode.label),
              trailing: mode == selected
                  ? const Icon(Icons.check_circle)
                  : null,
              onTap: () {
                ref.read(signalProvider.notifier).select(mode);
                Navigator.pop(context);
              },
            ),
        ],
      ),
    );
  }
}
