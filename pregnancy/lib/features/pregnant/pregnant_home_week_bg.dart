import 'package:flutter/material.dart';

/// Soft home / womb background that shifts each pregnancy week.
///
/// Pastel journey: early blush → classic peach → warm apricot → soft rose →
/// dusk plum near term. Only background tones — accents stay brand magenta.
@immutable
class PregnantHomeWeekBg {
  const PregnantHomeWeekBg({
    required this.top,
    required this.mid,
    required this.deep,
  });

  final Color top;
  final Color mid;
  final Color deep;

  /// Default peach (matches the original home look).
  static const peach = PregnantHomeWeekBg(
    top: Color(0xFFFFE8DC),
    mid: Color(0xFFFFD2C2),
    deep: Color(0xFFF5B8A8),
  );

  static PregnantHomeWeekBg forWeek(int week) {
    final w = week.clamp(1, 42);

    // Keyframes: (week, top, mid, deep)
    const stops = <(int, Color, Color, Color)>[
      (1, Color(0xFFFFF5F2), Color(0xFFFFE6DE), Color(0xFFFFD2C6)),
      (5, Color(0xFFFFEDE4), Color(0xFFFFD9C8), Color(0xFFF8C4B0)),
      (9, Color(0xFFFFE8DC), Color(0xFFFFD2C2), Color(0xFFF5B8A8)), // classic
      (14, Color(0xFFFFE4D4), Color(0xFFFFCDB4), Color(0xFFF0B09A)),
      (18, Color(0xFFFFE0D8), Color(0xFFFFC8BC), Color(0xFFF0B0A4)),
      (22, Color(0xFFFFDED8), Color(0xFFF8C4C0), Color(0xFFE8A8B0)),
      (26, Color(0xFFFCE4E8), Color(0xFFF0C8D0), Color(0xFFE0A8B8)),
      (30, Color(0xFFF8E0E8), Color(0xFFE8C0D0), Color(0xFFD8A8BC)),
      (34, Color(0xFFF4DCE8), Color(0xFFE0BCD0), Color(0xFFC8A0BC)),
      (38, Color(0xFFF0DCE8), Color(0xFFD8B8D4), Color(0xFFC0A0C4)),
      (42, Color(0xFFEDE0F0), Color(0xFFD4B8DC), Color(0xFFB898C8)),
    ];

    if (w <= stops.first.$1) {
      return PregnantHomeWeekBg(
        top: stops.first.$2,
        mid: stops.first.$3,
        deep: stops.first.$4,
      );
    }
    if (w >= stops.last.$1) {
      return PregnantHomeWeekBg(
        top: stops.last.$2,
        mid: stops.last.$3,
        deep: stops.last.$4,
      );
    }

    for (var i = 0; i < stops.length - 1; i++) {
      final a = stops[i];
      final b = stops[i + 1];
      if (w >= a.$1 && w <= b.$1) {
        final t = (w - a.$1) / (b.$1 - a.$1);
        return PregnantHomeWeekBg(
          top: Color.lerp(a.$2, b.$2, t)!,
          mid: Color.lerp(a.$3, b.$3, t)!,
          deep: Color.lerp(a.$4, b.$4, t)!,
        );
      }
    }

    return peach;
  }
}
