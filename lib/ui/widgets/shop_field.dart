import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/today_controller.dart';

class ShopField extends ConsumerWidget {
  const ShopField({
    super.key,
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentShopsProvider).value ?? const <String>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: controller,
          enabled: onChanged != null,
          onChanged: onChanged,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Shop name',
            prefixIcon: Icon(Icons.storefront_outlined),
          ),
        ),
        if (recent.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('Recent shops', style: Theme.of(context).textTheme.labelLarge),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final shop in recent)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      backgroundColor: const Color(0xffe1f0ec),
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                      labelStyle: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                      label: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 200),
                        child: Text(shop, overflow: TextOverflow.ellipsis),
                      ),
                      onPressed: onChanged == null
                          ? null
                          : () {
                              FocusScope.of(context).unfocus();
                              controller.value = TextEditingValue(
                                text: shop,
                                selection: TextSelection.collapsed(
                                  offset: shop.length,
                                ),
                              );
                              onChanged!(shop);
                            },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
