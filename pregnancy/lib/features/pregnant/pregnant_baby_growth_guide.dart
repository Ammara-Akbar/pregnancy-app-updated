import 'pregnant_baby_size.dart';
import 'pregnant_fetus_stages.dart';

/// Week-by-week baby growth facts used by the Baby Growth tool.
class BabyGrowthWeek {
  const BabyGrowthWeek({
    required this.week,
    required this.lengthCm,
    required this.weightG,
    required this.highlights,
    required this.development,
    required this.momTip,
  });

  final int week;
  final double lengthCm;
  final int weightG;
  final List<String> highlights;
  final String development;
  final String momTip;

  PregnantBabySize get sizeCompare => PregnantBabySize.forWeek(week);

  String get fruitAsset => sizeCompare.imageAsset;
  String get fruitName => sizeCompare.fruitName;
  String get fetusAsset => PregnantFetusStages.assetForWeek(week);

  String get trimesterLabel {
    if (week <= 13) return '1st trimester';
    if (week <= 27) return '2nd trimester';
    return '3rd trimester';
  }

  String get monthLabel {
    final months = ((week / 4.345).round()).clamp(1, 9);
    return 'Month $months';
  }

  String get lengthLabel {
    if (lengthCm < 1) return '< 1 cm';
    if (lengthCm < 10) return '${lengthCm.toStringAsFixed(1)} cm';
    return '${lengthCm.toStringAsFixed(1)} cm';
  }

  String get weightLabel {
    if (weightG < 1) return '< 1 g';
    if (weightG < 1000) return '$weightG g';
    return '${(weightG / 1000).toStringAsFixed(2)} kg';
  }

  /// Imperial length for size-guide UI (e.g. 10.10in).
  String get lengthInchesLabel {
    if (lengthCm < 0.3) return '< 0.1in';
    final inches = lengthCm / 2.54;
    return '${inches.toStringAsFixed(2)}in';
  }

  /// Imperial weight for size-guide UI (e.g. 11.70oz or 1.20lb).
  String get weightImperialLabel {
    if (weightG < 1) return '< 0.1oz';
    final oz = weightG / 28.3495;
    if (oz >= 16) {
      return '${(oz / 16).toStringAsFixed(2)}lb';
    }
    return '${oz.toStringAsFixed(2)}oz';
  }

  String get lengthMeasureHint =>
      week < 20 ? 'Length (crown to rump)' : 'Length (crown to heel)';
}

abstract final class PregnantBabyGrowthGuide {
  static const int minWeek = 1;
  static const int maxWeek = 41;

  static BabyGrowthWeek forWeek(int week) {
    final w = week.clamp(minWeek, maxWeek);
    return _weeks[w] ?? _fallback(w);
  }

  static List<BabyGrowthWeek> get allWeeks => [
        for (var w = minWeek; w <= maxWeek; w++) forWeek(w),
      ];

  /// Fruit milestone weeks shown in the size timeline.
  static const List<int> fruitMilestones = [
    4,
    8,
    12,
    16,
    20,
    24,
    28,
    32,
    36,
    40,
  ];

  static BabyGrowthWeek _fallback(int w) {
    final length = _lengthFor(w);
    final weight = _weightFor(w);
    return BabyGrowthWeek(
      week: w,
      lengthCm: length,
      weightG: weight,
      highlights: _highlightsFor(w),
      development: _developmentFor(w),
      momTip: _momTipFor(w),
    );
  }

  static double _lengthFor(int w) {
    // Approximate crown–rump early, then crown–heel later.
    const anchors = <int, double>{
      1: 0.1,
      2: 0.2,
      3: 0.15,
      4: 0.2,
      5: 0.3,
      6: 0.6,
      7: 1.0,
      8: 1.6,
      9: 2.3,
      10: 3.1,
      11: 4.1,
      12: 5.4,
      13: 7.4,
      14: 8.7,
      15: 10.1,
      16: 11.6,
      17: 13.0,
      18: 14.2,
      19: 15.3,
      20: 25.6,
      21: 26.7,
      22: 27.8,
      23: 28.9,
      24: 30.0,
      25: 34.6,
      26: 35.6,
      27: 36.6,
      28: 37.6,
      29: 38.6,
      30: 39.9,
      31: 41.1,
      32: 42.4,
      33: 43.7,
      34: 45.0,
      35: 46.2,
      36: 47.4,
      37: 48.6,
      38: 49.8,
      39: 50.7,
      40: 51.2,
      41: 51.5,
    };
    return anchors[w] ?? 20.0;
  }

  static int _weightFor(int w) {
    const anchors = <int, int>{
      1: 0,
      2: 0,
      3: 0,
      4: 0,
      5: 0,
      6: 0,
      7: 0,
      8: 1,
      9: 2,
      10: 4,
      11: 7,
      12: 14,
      13: 23,
      14: 43,
      15: 70,
      16: 100,
      17: 140,
      18: 190,
      19: 240,
      20: 300,
      21: 360,
      22: 430,
      23: 500,
      24: 600,
      25: 660,
      26: 760,
      27: 875,
      28: 1000,
      29: 1150,
      30: 1320,
      31: 1500,
      32: 1700,
      33: 1920,
      34: 2150,
      35: 2380,
      36: 2600,
      37: 2860,
      38: 3080,
      39: 3250,
      40: 3400,
      41: 3550,
    };
    return anchors[w] ?? 300;
  }

  static List<String> _highlightsFor(int w) {
    if (w <= 5) {
      return const [
        'The neural tube is closing.',
        'A tiny heart tube begins to form.',
        'Implantation and early cell layers are underway.',
      ];
    }
    if (w <= 8) {
      return const [
        'Facial features and limb buds appear.',
        'The heart is beating rapidly.',
        'Major organs are starting to form.',
      ];
    }
    if (w <= 12) {
      return const [
        'Fingers and toes separate.',
        'Reflexes begin to develop.',
        'Vocal cords and facial muscles form.',
      ];
    }
    if (w <= 16) {
      return const [
        'Bones are hardening from cartilage.',
        'Baby can make sucking motions.',
        'You may feel first flutters soon.',
      ];
    }
    if (w <= 20) {
      return const [
        'Hearing is developing — muffled sounds reach baby.',
        'Hair, brows, and nails grow.',
        'Movements become stronger and more regular.',
      ];
    }
    if (w <= 24) {
      return const [
        'Lungs are branching and practicing.',
        'Baby can hear your voice more clearly.',
        'Taste buds are forming.',
      ];
    }
    if (w <= 28) {
      return const [
        'Eyes can open and close.',
        'Brain growth is rapid this month.',
        'Baby may respond to light and sound.',
      ];
    }
    if (w <= 32) {
      return const [
        'Fat stores build under the skin.',
        'Breathing practice continues.',
        'Bones are formed but still soft.',
      ];
    }
    if (w <= 36) {
      return const [
        'Most organs are nearly ready.',
        'Baby often settles head-down.',
        'Weight gain picks up quickly.',
      ];
    }
    return const [
      'Lungs are typically mature enough for birth.',
      'Baby is packing on final fat and strength.',
      'Any day can be delivery day — stay ready.',
    ];
  }

  static String _developmentFor(int w) {
    if (w <= 13) {
      return 'Early building phase: organs, brain, and facial structure form. '
          'Length is often measured crown to rump.';
    }
    if (w <= 27) {
      return 'Growth and senses accelerate. Baby practices movement, hearing, '
          'and swallowing. Measurements shift toward crown to heel.';
    }
    return 'Finishing phase: fat, lung maturity, and positioning for birth. '
        'Weekly weight gains matter more than length changes.';
  }

  static String _momTipFor(int w) {
    if (w <= 13) {
      return 'Rest when you need it, take prenatal vitamins as advised, and '
          'call care for heavy bleeding or severe pain.';
    }
    if (w <= 20) {
      return 'Start noticing movement patterns. Stay hydrated and keep scheduled '
          'checkups — your anatomy scan is often around weeks 18–22.';
    }
    if (w <= 28) {
      return 'Track kicks once your clinician recommends it. Side-sleeping and '
          'short walks can ease swelling and back strain.';
    }
    if (w <= 36) {
      return 'Pack a hospital bag draft, review birth preferences, and note any '
          'reduced movement for same-day clinical advice.';
    }
    return 'Know labor signs, keep your care team’s number handy, and trust '
        'your instincts if something feels off.';
  }

  static final Map<int, BabyGrowthWeek> _weeks = {
    for (var w = minWeek; w <= maxWeek; w++)
      w: BabyGrowthWeek(
        week: w,
        lengthCm: _lengthFor(w),
        weightG: _weightFor(w),
        highlights: _highlightsFor(w),
        development: _developmentFor(w),
        momTip: _momTipFor(w),
      ),
  };
}
