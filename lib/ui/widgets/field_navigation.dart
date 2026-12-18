import 'package:flutter/material.dart';

import '../../core/theme.dart';

class FieldNavigation extends StatelessWidget {
  const FieldNavigation({
    super.key,
    required this.home,
    required this.onTab,
    required this.onLog,
  });
  final bool home;
  final ValueChanged<bool> onTab;
  final VoidCallback onLog;

  Widget _tab(bool isHome, String label, IconData icon, IconData selectedIcon) {
    final selected = isHome == home;
    final color = selected ? teal : muted;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          onTap: () => onTab(isHome),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(selected ? selectedIcon : icon, color: color, size: 25),
                const SizedBox(height: 3),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Divider(),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 16),
            child: Row(
              children: [
                _tab(true, 'Home', Icons.home_outlined, Icons.home_rounded),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * .44,
                  ),
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                    ),
                    onPressed: onLog,
                    icon: const Icon(Icons.add_rounded, size: 23),
                    label: const Text('Log visit', textAlign: TextAlign.center),
                  ),
                ),
                _tab(
                  false,
                  'Visits',
                  Icons.list_alt_outlined,
                  Icons.list_alt_rounded,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
