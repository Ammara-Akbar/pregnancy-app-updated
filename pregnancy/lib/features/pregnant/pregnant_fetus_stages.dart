/// Flo-style daily fetus stage assets mapped from gestational age.
class FetusStage {
  const FetusStage({
    required this.id,
    required this.minDay,
    required this.maxDay,
    required this.asset,
    required this.blurb,
  });

  final String id;
  final int minDay;
  final int maxDay;
  final String asset;
  final String blurb;
}

abstract final class PregnantFetusStages {
  /// Gestational days from LMP (0 = first day of last period).
  static const int minDay = 0;
  static const int maxDay = 280;

  static const List<FetusStage> stages = [
    FetusStage(
      id: 'w01',
      minDay: 0,
      maxDay: 6,
      asset: 'assets/images/fetus_stage_w01.png',
      blurb: 'A tiny cluster of cells is beginning this journey.',
    ),
    FetusStage(
      id: 'w02',
      minDay: 7,
      maxDay: 13,
      asset: 'assets/images/fetus_stage_w02.png',
      blurb: 'The ball of cells is growing and preparing to implant.',
    ),
    FetusStage(
      id: 'w03',
      minDay: 14,
      maxDay: 20,
      asset: 'assets/images/fetus_stage_w03.png',
      blurb: 'Implantation may be underway as cells keep dividing.',
    ),
    FetusStage(
      id: 'w04a',
      minDay: 21,
      maxDay: 24,
      asset: 'assets/images/fetus_stage_w04a.png',
      blurb: 'The embryo begins to take a more layered shape.',
    ),
    FetusStage(
      id: 'w04b',
      minDay: 25,
      maxDay: 27,
      asset: 'assets/images/fetus_stage_w04b.png',
      blurb: 'Early folds appear as the neural tube starts forming.',
    ),
    FetusStage(
      id: 'w05',
      minDay: 28,
      maxDay: 34,
      asset: 'assets/images/fetus_stage_w05.png',
      blurb: 'A tiny C-curve emerges — heart tube is forming.',
    ),
    FetusStage(
      id: 'w06',
      minDay: 35,
      maxDay: 41,
      asset: 'assets/images/fetus_stage_w06.png',
      blurb: 'Limb buds appear and the heartbeat can often be seen on scan.',
    ),
    FetusStage(
      id: 'w07',
      minDay: 42,
      maxDay: 48,
      asset: 'assets/images/fetus_stage_w07.png',
      blurb: 'Face and limb outlines become clearer week by week.',
    ),
    FetusStage(
      id: 'w08',
      minDay: 49,
      maxDay: 62,
      asset: 'assets/images/fetus_stage_w08.png',
      blurb: 'Fingers, toes, and facial features keep taking shape.',
    ),
    FetusStage(
      id: 'w10',
      minDay: 63,
      maxDay: 76,
      asset: 'assets/images/fetus_stage_w10.png',
      blurb: 'Baby looks more like a tiny person — organs keep maturing.',
    ),
    FetusStage(
      id: 'w12',
      minDay: 77,
      maxDay: 97,
      asset: 'assets/images/fetus_stage_w12.png',
      blurb: 'End of the first trimester — reflexes are developing.',
    ),
    FetusStage(
      id: 'w16',
      minDay: 98,
      maxDay: 125,
      asset: 'assets/images/fetus_stage_w16.png',
      blurb: 'Bones harden and you may feel early flutters soon.',
    ),
    FetusStage(
      id: 'w20',
      minDay: 126,
      maxDay: 153,
      asset: 'assets/images/fetus_stage_w20.png',
      blurb: 'Mid-pregnancy — hearing and stronger movements grow.',
    ),
    FetusStage(
      id: 'w24',
      minDay: 154,
      maxDay: 181,
      asset: 'assets/images/fetus_stage_w24.png',
      blurb: 'Lungs practice and baby responds more to your voice.',
    ),
    FetusStage(
      id: 'w28',
      minDay: 182,
      maxDay: 209,
      asset: 'assets/images/fetus_stage_w28.png',
      blurb: 'Eyes open and close; brain growth is rapid now.',
    ),
    FetusStage(
      id: 'w32',
      minDay: 210,
      maxDay: 237,
      asset: 'assets/images/fetus_stage_w32.png',
      blurb: 'Fat stores build as baby practices breathing.',
    ),
    FetusStage(
      id: 'w36',
      minDay: 238,
      maxDay: 265,
      asset: 'assets/images/fetus_stage_w36.png',
      blurb: 'Most systems are nearly ready — baby may settle lower.',
    ),
    FetusStage(
      id: 'w40',
      minDay: 266,
      maxDay: 294,
      asset: 'assets/images/fetus_stage_w40.png',
      blurb: 'Full-term territory — ready to meet you any day.',
    ),
  ];

  static FetusStage forDay(int gestationalDay) {
    final day = gestationalDay.clamp(minDay, maxDay);
    for (final stage in stages) {
      if (day >= stage.minDay && day <= stage.maxDay) return stage;
    }
    return stages.last;
  }

  static FetusStage forWeek(int week) {
    final w = week.clamp(1, 42);
    // Same obstetric week basis as [weekFromDay] / home baby-size card.
    return forDay(w * 7);
  }

  static String assetForDay(int gestationalDay) => forDay(gestationalDay).asset;

  static String assetForWeek(int week) => forWeek(week).asset;

  /// Flo-style label: "12 weeks, 3 days".
  static String ageLabel(int gestationalDay) {
    final day = gestationalDay.clamp(0, maxDay);
    final weeks = day ~/ 7;
    final days = day % 7;
    final weekPart = weeks == 1 ? '1 week' : '$weeks weeks';
    final dayPart = days == 1 ? '1 day' : '$days days';
    return '$weekPart, $dayPart';
  }

  /// Completed gestational weeks (same basis as [UserPreferences.weeksPregnant]).
  /// Day 0–6 → week 1; day 252–258 → week 36.
  static int weekFromDay(int gestationalDay) {
    final weeks = gestationalDay.clamp(0, maxDay) ~/ 7;
    return weeks < 1 ? 1 : weeks;
  }

  static int dayOfWeekFromDay(int gestationalDay) =>
      gestationalDay.clamp(0, maxDay) % 7;
}
