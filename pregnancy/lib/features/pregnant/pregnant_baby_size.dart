/// Maps pregnancy week → fruit / veg comparison used across pregnant screens.
class PregnantBabySize {
  const PregnantBabySize({
    required this.fruitName,
    required this.sizeLabel,
    required this.imageAsset,
    required this.blurb,
    this.hasSize = true,
  });

  final String fruitName;
  final String sizeLabel;
  final String imageAsset;
  final String blurb;

  /// False for weeks 1–2 when there is no meaningful size comparison yet.
  final bool hasSize;

  static const int minWeek = 1;
  static const int maxWeek = 41;

  static const _img = 'assets/images';

  static PregnantBabySize forWeek(int weeks) {
    final w = weeks.clamp(minWeek, maxWeek);
    return _byWeek[w] ?? _byWeek[maxWeek]!;
  }

  static String fruitAssetForWeek(int weeks) => forWeek(weeks).imageAsset;

  /// Soft fetus illustration for the progress card by gestational week.
  static String fetusAssetForWeek(int weeks) {
    final w = weeks.clamp(1, 42);
    if (w <= 1) return '$_img/fetus_stage_w01.png';
    if (w <= 2) return '$_img/fetus_stage_w02.png';
    if (w <= 3) return '$_img/fetus_stage_w03.png';
    if (w == 4) return '$_img/fetus_stage_w04b.png';
    if (w <= 5) return '$_img/fetus_stage_w05.png';
    if (w <= 6) return '$_img/fetus_stage_w06.png';
    if (w <= 7) return '$_img/fetus_stage_w07.png';
    if (w <= 9) return '$_img/fetus_stage_w08.png';
    if (w <= 11) return '$_img/fetus_stage_w10.png';
    if (w <= 14) return '$_img/fetus_stage_w12.png';
    if (w <= 18) return '$_img/fetus_stage_w16.png';
    if (w <= 22) return '$_img/fetus_stage_w20.png';
    if (w <= 26) return '$_img/fetus_stage_w24.png';
    if (w <= 30) return '$_img/fetus_stage_w28.png';
    if (w <= 34) return '$_img/fetus_stage_w32.png';
    if (w <= 38) return '$_img/fetus_stage_w36.png';
    return '$_img/fetus_stage_w40.png';
  }

  static PregnantBabySize _entry({
    required String name,
    required String asset,
    required String sizeLabel,
    required String blurb,
    bool hasSize = true,
  }) {
    return PregnantBabySize(
      fruitName: name,
      sizeLabel: sizeLabel,
      imageAsset: '$_img/$asset',
      hasSize: hasSize,
      blurb: blurb,
    );
  }

  static final Map<int, PregnantBabySize> _byWeek = {
    1: const PregnantBabySize(
      fruitName: 'Too early',
      sizeLabel: '—',
      imageAsset: '$_img/baby_size_too_early.png',
      hasSize: false,
      blurb:
          'In week 1 there is not a measurable baby size yet. Your body is preparing for pregnancy.',
    ),
    2: const PregnantBabySize(
      fruitName: 'Too early',
      sizeLabel: '—',
      imageAsset: '$_img/baby_size_too_early.png',
      hasSize: false,
      blurb:
          'Week 2 is still before a clear embryo size. Focus on rest and prenatal basics.',
    ),
    3: _entry(
      name: 'Strawberry seed',
      asset: 'baby_size_strawberry_seed.png',
      sizeLabel: '~0.1 cm',
      blurb:
          'Your baby is about the size of a strawberry seed — tiny, but growth has begun.',
    ),
    4: _entry(
      name: 'Chia seed',
      asset: 'baby_size_chia_seed.png',
      sizeLabel: '~0.2 cm',
      blurb: 'Your baby is about the size of a chia seed.',
    ),
    5: _entry(
      name: 'Sesame seed',
      asset: 'baby_size_sesame_seed.png',
      sizeLabel: '~0.3 cm',
      blurb: 'Your baby is about the size of a sesame seed.',
    ),
    6: _entry(
      name: 'Pea',
      asset: 'baby_size_pea.png',
      sizeLabel: '~0.6 cm',
      blurb: 'Your baby is about the size of a pea seed.',
    ),
    7: _entry(
      name: 'Blueberry',
      asset: 'baby_size_blueberry.png',
      sizeLabel: '~1.0 cm',
      blurb: 'Your baby is about the size of a blueberry.',
    ),
    8: _entry(
      name: 'Raspberry',
      asset: 'baby_size_raspberry.png',
      sizeLabel: '~1.6 cm',
      blurb:
          'Your baby is about the size of a raspberry. Early organs and facial features are forming.',
    ),
    9: _entry(
      name: 'Cherry',
      asset: 'baby_size_cherry.png',
      sizeLabel: '~2.3 cm',
      blurb: 'Your baby is about the size of a cherry.',
    ),
    10: _entry(
      name: 'Strawberry',
      asset: 'baby_size_strawberry.png',
      sizeLabel: '~3.1 cm',
      blurb: 'Your baby is about the size of a strawberry.',
    ),
    11: _entry(
      name: 'Fig',
      asset: 'baby_size_fig.png',
      sizeLabel: '~4.1 cm',
      blurb: 'Your baby is about the size of a fig.',
    ),
    12: _entry(
      name: 'Plum',
      asset: 'baby_size_plum.png',
      sizeLabel: '~5.4 cm',
      blurb:
          'Your baby is about the size of a plum. Limbs and fingers are developing.',
    ),
    13: _entry(
      name: 'Lemon',
      asset: 'baby_size_lemon.png',
      sizeLabel: '~7.4 cm',
      blurb: 'Your baby is about the size of a lemon.',
    ),
    14: _entry(
      name: 'Peach',
      asset: 'baby_size_peach.png',
      sizeLabel: '~8.7 cm',
      blurb: 'Your baby is about the size of a peach.',
    ),
    15: _entry(
      name: 'Apple',
      asset: 'baby_size_apple.png',
      sizeLabel: '~10.1 cm',
      blurb: 'Your baby is about the size of an apple.',
    ),
    16: _entry(
      name: 'Avocado',
      asset: 'baby_size_avocado.png',
      sizeLabel: '~11.6 cm',
      blurb:
          'Your baby is about the size of an avocado. Muscles and bones are getting stronger.',
    ),
    17: _entry(
      name: 'Pomegranate',
      asset: 'baby_size_pomegranate.png',
      sizeLabel: '~13.0 cm',
      blurb: 'Your baby is about the size of a pomegranate.',
    ),
    18: _entry(
      name: 'Bell pepper',
      asset: 'baby_size_bell_pepper.png',
      sizeLabel: '~14.2 cm',
      blurb: 'Your baby is about the size of a bell pepper.',
    ),
    19: _entry(
      name: 'Mango',
      asset: 'baby_size_mango.png',
      sizeLabel: '~15.3 cm',
      blurb: 'Your baby is about the size of a mango.',
    ),
    20: _entry(
      name: 'Banana',
      asset: 'baby_size_banana.png',
      sizeLabel: '~25.6 cm',
      blurb:
          'Your baby is about the size of a banana. You may start feeling flutters soon.',
    ),
    21: _entry(
      name: 'Baking potato',
      asset: 'baby_size_baking_potato.png',
      sizeLabel: '~26.7 cm',
      blurb: 'Your baby is about the size of a baking potato.',
    ),
    22: _entry(
      name: 'Ear of corn',
      asset: 'baby_size_corn.png',
      sizeLabel: '~27.8 cm',
      blurb:
          'Your baby is about the size of an ear of corn. Hearing and balance are maturing.',
    ),
    23: _entry(
      name: 'Grapefruit',
      asset: 'baby_size_grapefruit.png',
      sizeLabel: '~28.9 cm',
      blurb: 'Your baby is about the size of a grapefruit.',
    ),
    24: _entry(
      name: 'Eggplant',
      asset: 'baby_size_eggplant.png',
      sizeLabel: '~30.0 cm',
      blurb:
          'Your baby is about the size of an eggplant. Eyes can open and movements feel stronger.',
    ),
    25: _entry(
      name: 'Bunch of grapes',
      asset: 'baby_size_grapes.png',
      sizeLabel: '~34.6 cm',
      blurb: 'Your baby is about the size of a bunch of grapes.',
    ),
    26: _entry(
      name: 'Turnip',
      asset: 'baby_size_turnip.png',
      sizeLabel: '~35.6 cm',
      blurb: 'Your baby is about the size of a turnip.',
    ),
    27: _entry(
      name: 'Cauliflower',
      asset: 'baby_size_cauliflower.png',
      sizeLabel: '~36.6 cm',
      blurb: 'Your baby is about the size of a cauliflower.',
    ),
    28: _entry(
      name: 'Coconut',
      asset: 'baby_size_coconut.png',
      sizeLabel: '~37.6 cm',
      blurb:
          'Your baby is about the size of a coconut. Fat stores and brain growth are accelerating.',
    ),
    29: _entry(
      name: 'Butternut squash',
      asset: 'baby_size_butternut_squash.png',
      sizeLabel: '~38.6 cm',
      blurb: 'Your baby is about the size of a butternut squash.',
    ),
    30: _entry(
      name: 'Sweetheart cabbage',
      asset: 'baby_size_sweetheart_cabbage.png',
      sizeLabel: '~39.9 cm',
      blurb: 'Your baby is about the size of a sweetheart cabbage.',
    ),
    31: _entry(
      name: 'Zucchini',
      asset: 'baby_size_zucchini.png',
      sizeLabel: '~41.1 cm',
      blurb: 'Your baby is about the size of a zucchini.',
    ),
    32: _entry(
      name: 'Bunch of celery',
      asset: 'baby_size_celery.png',
      sizeLabel: '~42.4 cm',
      blurb: 'Your baby is about the size of a bunch of celery.',
    ),
    33: _entry(
      name: 'Pineapple',
      asset: 'baby_size_pineapple.png',
      sizeLabel: '~43.7 cm',
      blurb: 'Your baby is about the size of a pineapple.',
    ),
    34: _entry(
      name: 'Cantaloupe melon',
      asset: 'baby_size_cantaloupe.png',
      sizeLabel: '~45.0 cm',
      blurb: 'Your baby is about the size of a cantaloupe melon.',
    ),
    35: _entry(
      name: 'Honeydew melon',
      asset: 'baby_size_honeydew.png',
      sizeLabel: '~46.2 cm',
      blurb: 'Your baby is about the size of a honeydew melon.',
    ),
    36: _entry(
      name: 'Savoy cabbage',
      asset: 'baby_size_savoy_cabbage.png',
      sizeLabel: '~47.4 cm',
      blurb:
          'Your baby is about the size of a savoy cabbage. Lungs and immune system keep maturing.',
    ),
    37: _entry(
      name: 'Leek',
      asset: 'baby_size_leek.png',
      sizeLabel: '~48.6 cm',
      blurb: 'Your baby is about the size of a leek.',
    ),
    38: _entry(
      name: 'Papaya',
      asset: 'baby_size_papaya.png',
      sizeLabel: '~49.8 cm',
      blurb: 'Your baby is about the size of a papaya.',
    ),
    39: _entry(
      name: 'Summer squash',
      asset: 'baby_size_summer_squash.png',
      sizeLabel: '~50.7 cm',
      blurb: 'Your baby is about the size of a summer squash.',
    ),
    40: _entry(
      name: 'Pumpkin',
      asset: 'baby_size_pumpkin.png',
      sizeLabel: '~51.2 cm',
      blurb: 'Your baby is about the size of a pumpkin — almost ready for birth.',
    ),
    41: _entry(
      name: 'Watermelon',
      asset: 'baby_size_watermelon.png',
      sizeLabel: '~51.5 cm',
      blurb:
          'Your baby is about the size of a watermelon. Final weight gain continues if you go past your due date.',
    ),
  };
}
