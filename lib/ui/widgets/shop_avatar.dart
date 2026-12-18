import 'package:flutter/material.dart';

class ShopAvatar extends StatelessWidget {
  const ShopAvatar(this.name, {super.key});
  final String name;

  static const _palettes = [
    (Color(0xffd8f2eb), Color(0xff006053)),
    (Color(0xffe9e6fc), Color(0xff57479a)),
    (Color(0xfffcebd6), Color(0xff864907)),
    (Color(0xffdfeefb), Color(0xff265d8e)),
    (Color(0xfff9e3e7), Color(0xff8a384e)),
  ];

  @override
  Widget build(BuildContext context) {
    final words = name.trim().split(RegExp(r'\s+'));
    final initials = words
        .where((w) => w.isNotEmpty)
        .take(2)
        .map((w) => w.characters.first)
        .join()
        .toUpperCase();
    final index = name.toLowerCase().runes.fold<int>(
      0,
      (sum, code) => sum * 31 + code,
    );
    final (background, foreground) = _palettes[index % _palettes.length];
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: 21,
        backgroundColor: background,
        child: Padding(
          padding: const EdgeInsets.all(5),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              initials,
              style: TextStyle(
                color: foreground,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
