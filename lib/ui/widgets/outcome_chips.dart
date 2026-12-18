import 'package:flutter/material.dart';

import '../../data/models.dart';

class OutcomeChips extends StatelessWidget {
  const OutcomeChips({super.key, required this.value, required this.onChanged});

  final Outcome? value;
  final ValueChanged<Outcome?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, box) {
        final twoColumns =
            box.maxWidth >= MediaQuery.textScalerOf(context).scale(294);
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final outcome in Outcome.values)
              SizedBox(
                width: twoColumns && outcome != Outcome.values.last
                    ? (box.maxWidth - 10) / 2
                    : box.maxWidth,
                child: Semantics(
                  selected: value == outcome,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 52),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 12,
                      ),
                      foregroundColor: value == outcome
                          ? scheme.onPrimary
                          : scheme.onSurface,
                      backgroundColor: value == outcome
                          ? scheme.primary
                          : Colors.white,
                      side: BorderSide(
                        color: value == outcome
                            ? scheme.primary
                            : const Color(0xffc8d9d5),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: onChanged == null
                        ? null
                        : () {
                            FocusScope.of(context).unfocus();
                            onChanged!(value == outcome ? null : outcome);
                          },
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (value == outcome) ...[
                          const Icon(Icons.check_rounded, size: 18),
                          const SizedBox(width: 5),
                        ],
                        Flexible(
                          child: Text(
                            outcome.label,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
