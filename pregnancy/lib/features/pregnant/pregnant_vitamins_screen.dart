import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import 'pregnant_daily_plan_data.dart';
import 'pregnant_needs_dates_gate.dart';

abstract final class _VitPeach {
  static const bgTop = Color(0xFFFFF5F7);
  static const bgMid = Color(0xFFF0D5DE);
  static const bgDeep = Color(0xFFF8E4EC);
  static const magenta = Color(0xFFC24D7F);
  static const coral = Color(0xFFD4783A);
  static const ink = Color(0xFF2C2430);
  static const inkSoft = Color(0xFF8A7A84);
  static const cream = Colors.white;
  static const white = Colors.white;
  static const teal = Color(0xFF2F8F8A);
}

enum _Priority { essential, helpful, askDoctor }

class _Nutrient {
  const _Nutrient({
    required this.id,
    required this.name,
    required this.emoji,
    required this.dailyAmount,
    required this.benefit,
    required this.foodSources,
    required this.tip,
    required this.priority,
    required this.trimesters,
    this.whyNow = '',
  });

  final String id;
  final String name;
  final String emoji;
  final String dailyAmount;
  final String benefit;
  final String foodSources;
  final String tip;
  final _Priority priority;
  final Set<int> trimesters; // 0,1,2
  final String whyNow;
}

class _TrimesterGuide {
  const _TrimesterGuide({
    required this.label,
    required this.weekRange,
    required this.focusTitle,
    required this.focusBody,
    required this.doctorNotes,
  });

  final String label;
  final String weekRange;
  final String focusTitle;
  final String focusBody;
  final List<String> doctorNotes;
}

/// Educational nutrient guide — confirm doses with your clinician.
const _nutrients = <_Nutrient>[
  _Nutrient(
    id: 'prenatal',
    name: 'Prenatal multivitamin',
    emoji: '💊',
    dailyAmount: 'As prescribed',
    benefit:
        'Covers many pregnancy needs in one daily tablet when food alone is hard.',
    foodSources: 'Your clinician-approved prenatal brand',
    tip:
        'Take with food if it upsets your stomach. Iron-containing prenatals are often easier at night.',
    priority: _Priority.essential,
    trimesters: {0, 1, 2},
    whyNow: 'Daily anchor for the whole pregnancy.',
  ),
  _Nutrient(
    id: 'folate',
    name: 'Folic acid / Folate',
    emoji: '🌿',
    dailyAmount: '400–600 mcg*',
    benefit:
        'Supports early neural tube development (brain and spine). Critical before and in early pregnancy.',
    foodSources: 'Leafy greens, lentils, chickpeas, fortified cereals, oranges',
    tip:
        'Many prenatals include folic acid. If you had a prior NTD pregnancy, ask about a higher prescribed dose.',
    priority: _Priority.essential,
    trimesters: {0, 1, 2},
    whyNow: 'Highest priority in the 1st trimester.',
  ),
  _Nutrient(
    id: 'iron',
    name: 'Iron',
    emoji: '🩸',
    dailyAmount: '~27 mg*',
    benefit:
        'Builds extra blood volume and helps prevent pregnancy anemia and fatigue.',
    foodSources: 'Lean meat, beans, spinach, fortified cereals, dried fruit',
    tip:
        'Pair plant iron with vitamin C foods. Tea/coffee with meals can reduce absorption. Do not self-start high-dose iron.',
    priority: _Priority.essential,
    trimesters: {0, 1, 2},
    whyNow: 'Needs often rise in the 2nd and 3rd trimesters.',
  ),
  _Nutrient(
    id: 'calcium',
    name: 'Calcium',
    emoji: '🦴',
    dailyAmount: '~1,000 mg*',
    benefit:
        'Supports baby’s bones and teeth while protecting your bone stores.',
    foodSources:
        'Milk, yogurt, cheese, tofu, ragi, sesame, fortified plant milks',
    tip:
        'If your prenatal has little calcium, food or a separate dose (as advised) may help — space from iron if recommended.',
    priority: _Priority.helpful,
    trimesters: {0, 1, 2},
    whyNow: 'Especially useful as baby’s skeleton mineralizes later.',
  ),
  _Nutrient(
    id: 'vitamin_d',
    name: 'Vitamin D',
    emoji: '☀️',
    dailyAmount: '600 IU+*',
    benefit: 'Helps calcium absorption and supports immune and bone health.',
    foodSources: 'Sunlight, fortified milk, eggs, fatty fish (low-mercury)',
    tip:
        'Many women are low in vitamin D — ask if your bloodwork suggests a prescribed dose.',
    priority: _Priority.essential,
    trimesters: {0, 1, 2},
  ),
  _Nutrient(
    id: 'dha',
    name: 'Omega-3 (DHA)',
    emoji: '🐟',
    dailyAmount: '200–300 mg DHA*',
    benefit: 'Supports baby’s brain and eye development.',
    foodSources:
        'Low-mercury fish (e.g. salmon), walnuts, chia, pregnancy-safe algae DHA',
    tip:
        'Choose pregnancy-safe fish oil / algae DHA — avoid high-mercury fish.',
    priority: _Priority.helpful,
    trimesters: {0, 1, 2},
    whyNow: 'Often emphasized from mid-pregnancy onward.',
  ),
  _Nutrient(
    id: 'iodine',
    name: 'Iodine',
    emoji: '🧂',
    dailyAmount: '~220 mcg*',
    benefit: 'Supports thyroid function and baby’s brain development.',
    foodSources: 'Iodized salt, dairy, eggs, seafood (safe choices)',
    tip: 'Many prenatals include iodine — check the label before adding more.',
    priority: _Priority.helpful,
    trimesters: {0, 1, 2},
  ),
  _Nutrient(
    id: 'choline',
    name: 'Choline',
    emoji: '🥚',
    dailyAmount: '~450 mg*',
    benefit: 'Supports brain and spinal cord development.',
    foodSources: 'Eggs, lean meat, beans, quinoa',
    tip:
        'Often under-covered by prenatals — food first, supplement only if your clinician suggests.',
    priority: _Priority.helpful,
    trimesters: {0, 1, 2},
  ),
  _Nutrient(
    id: 'b6',
    name: 'Vitamin B6',
    emoji: '🍃',
    dailyAmount: 'Only if prescribed',
    benefit:
        'Sometimes used (with clinician guidance) to ease pregnancy nausea.',
    foodSources: 'Chickpeas, potatoes, bananas, fortified cereals',
    tip:
        'Do not exceed labeled doses. Ask before combining with other nausea medicines.',
    priority: _Priority.askDoctor,
    trimesters: {0},
    whyNow: 'Most relevant when morning sickness is strong.',
  ),
  _Nutrient(
    id: 'vitamin_c',
    name: 'Vitamin C',
    emoji: '🍊',
    dailyAmount: '~85 mg*',
    benefit: 'Supports immunity and helps your body absorb plant-based iron.',
    foodSources: 'Oranges, amla, strawberries, tomatoes, peppers, guava',
    tip: 'Food sources are usually enough — megadoses are not needed.',
    priority: _Priority.helpful,
    trimesters: {0, 1, 2},
  ),
];

const _guides = [
  _TrimesterGuide(
    label: '1st Trimester',
    weekRange: 'Weeks 1–13',
    focusTitle: 'Build the foundation',
    focusBody:
        'Folic acid, a prenatal vitamin, and hydration matter most while organs form. Nausea is common — take vitamins with food or at night if advised.',
    doctorNotes: [
      'Start (or continue) a prenatal with folic acid as soon as pregnancy is known.',
      'Tell your clinician about any herbal or over-the-counter supplements.',
      'Severe vomiting, dehydration, or inability to keep vitamins down needs medical advice.',
    ],
  ),
  _TrimesterGuide(
    label: '2nd Trimester',
    weekRange: 'Weeks 14–27',
    focusTitle: 'Grow steadily',
    focusBody:
        'Iron, calcium, vitamin D, and DHA support blood volume, bones, and brain growth as appetite often improves.',
    doctorNotes: [
      'Ask about anemia screening — iron may be adjusted based on labs.',
      'Keep taking your prenatal even when you feel better.',
      'Choose low-mercury fish or pregnancy-safe DHA if recommended.',
    ],
  ),
  _TrimesterGuide(
    label: '3rd Trimester',
    weekRange: 'Weeks 28–40',
    focusTitle: 'Finish strong',
    focusBody:
        'Iron and calcium needs stay important. Baby stores nutrients for birth — consistency beats perfection.',
    doctorNotes: [
      'Do not stop iron unless your clinician says so.',
      'Review your birth hospital bag and current prescriptions together.',
      'Report unusual bruising, severe fatigue, or swelling with your care team.',
    ],
  ),
];

const _avoidItems = [
  'High-dose vitamin A (retinol) / mega “beauty” vitamin packs',
  'Unprescribed herbal blends marketed for “detox” or weight loss',
  'Extra thyroid, steroid, or hormone supplements without orders',
  'High-mercury fish oils or fish (shark, swordfish, king mackerel, tilefish)',
];

class PregnantVitaminsScreen extends StatefulWidget {
  const PregnantVitaminsScreen({
    super.key,
    this.weeksPregnant,
    this.journeyId = 'pregnant',
  });

  final int? weeksPregnant;
  final String journeyId;

  @override
  State<PregnantVitaminsScreen> createState() => _PregnantVitaminsScreenState();
}

class _PregnantVitaminsScreenState extends State<PregnantVitaminsScreen> {
  bool _loading = true;
  late int _trimesterIndex;
  final Set<String> _inPlan = {};
  final Set<String> _takenToday = {};
  String? _expandedId;

  int get _weeks =>
      (widget.weeksPregnant ?? UserPreferences.instance.currentPregnancyWeek)
          .clamp(1, 42);

  int get _currentTrimesterIndex {
    if (_weeks <= 13) return 0;
    if (_weeks <= 27) return 1;
    return 2;
  }

  _TrimesterGuide get _guide => _guides[_trimesterIndex.clamp(0, 2)];

  List<_Nutrient> get _visibleNutrients {
    final list = _nutrients
        .where((n) => n.trimesters.contains(_trimesterIndex))
        .toList();
    int rank(_Priority p) => switch (p) {
      _Priority.essential => 0,
      _Priority.helpful => 1,
      _Priority.askDoctor => 2,
    };
    list.sort((a, b) => rank(a.priority).compareTo(rank(b.priority)));
    return list;
  }

  List<_Nutrient> get _todayChecklist {
    final selected = _nutrients.where((n) => _inPlan.contains(n.id)).toList();
    if (selected.isNotEmpty) return selected;
    // Sensible defaults so home rings + checklist work immediately.
    return _nutrients
        .where((n) => n.id == 'prenatal' || n.id == 'folate' || n.id == 'iron')
        .toList();
  }

  int get _takenCount =>
      _todayChecklist.where((n) => _takenToday.contains(n.id)).length;

  @override
  void initState() {
    super.initState();
    _trimesterIndex = _currentTrimesterIndex;
    _load();
  }

  Future<void> _load() async {
    try {
      final plan = await UserRepository.instance.getVitaminPlan(
        journeyId: widget.journeyId,
      );
      final taken = await UserRepository.instance.getVitaminsTaken(
        journeyId: widget.journeyId,
      );
      if (!mounted) return;

      final selected = plan.entries
          .where((e) => e.value)
          .map((e) => e.key)
          .toSet();
      // Seed a starter plan once so tracking is useful out of the box.
      if (selected.isEmpty) {
        for (final id in ['prenatal', 'folate', 'iron']) {
          try {
            await UserRepository.instance.setVitaminInPlan(
              journeyId: widget.journeyId,
              supplementId: id,
              selected: true,
            );
            selected.add(id);
          } catch (_) {}
        }
      }

      setState(() {
        _inPlan
          ..clear()
          ..addAll(selected);
        _takenToday
          ..clear()
          ..addAll(taken.entries.where((e) => e.value).map((e) => e.key));
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _toggleInPlan(_Nutrient n) async {
    HapticFeedback.selectionClick();
    final next = !_inPlan.contains(n.id);
    setState(() {
      if (next) {
        _inPlan.add(n.id);
      } else {
        _inPlan.remove(n.id);
        _takenToday.remove(n.id);
      }
    });
    try {
      await UserRepository.instance.setVitaminInPlan(
        journeyId: widget.journeyId,
        supplementId: n.id,
        selected: next,
      );
      if (!next) {
        await UserRepository.instance.setVitaminTaken(
          journeyId: widget.journeyId,
          supplementId: n.id,
          taken: false,
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (next) {
          _inPlan.remove(n.id);
        } else {
          _inPlan.add(n.id);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _toggleTaken(_Nutrient n) async {
    HapticFeedback.lightImpact();
    final next = !_takenToday.contains(n.id);
    final needsPlan = next && !_inPlan.contains(n.id);
    setState(() {
      if (next) {
        _takenToday.add(n.id);
        _inPlan.add(n.id);
      } else {
        _takenToday.remove(n.id);
      }
    });
    try {
      if (needsPlan) {
        await UserRepository.instance.setVitaminInPlan(
          journeyId: widget.journeyId,
          supplementId: n.id,
          selected: true,
        );
      }
      await UserRepository.instance.setVitaminTaken(
        journeyId: widget.journeyId,
        supplementId: n.id,
        taken: next,
      );
      // Keep today's vitamin checklist task in sync for this week/trimester.
      try {
        await PregnantDailyPlanData.loadAndSyncToday(
          journeyId: widget.journeyId,
          weeks: _weeks,
        );
      } catch (_) {}
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (next) {
          _takenToday.remove(n.id);
          if (needsPlan) _inPlan.remove(n.id);
        } else {
          _takenToday.add(n.id);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Color _priorityColor(_Priority p) => switch (p) {
    _Priority.essential => _VitPeach.magenta,
    _Priority.helpful => _VitPeach.teal,
    _Priority.askDoctor => _VitPeach.coral,
  };

  String _priorityLabel(_Priority p) => switch (p) {
    _Priority.essential => 'Usually essential',
    _Priority.helpful => 'Often helpful',
    _Priority.askDoctor => 'Ask your doctor',
  };

  @override
  Widget build(BuildContext context) {
    final guide = _guide;
    final nutrients = _visibleNutrients;
    final checklist = _todayChecklist;

    return Scaffold(
      backgroundColor: _VitPeach.bgTop,
      appBar: AppBar(
        backgroundColor: _VitPeach.bgTop,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _VitPeach.ink,
          ),
        ),
        title: const Text(
          'Vitamins & Nutrients',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: _VitPeach.ink,
          ),
        ),
        centerTitle: true,
      ),
      body: PregnantDatesGate(
        message:
            'Trimester vitamin guidance is based on your pregnancy week. Add your date to unlock it.',
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: _VitPeach.magenta),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 36),
                children: [
                  _HeroCard(
                    weeks: _weeks,
                    trimesterLabel: _guides[_currentTrimesterIndex].label,
                    taken: _takenCount,
                    total: checklist.length,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      for (var i = 0; i < _guides.length; i++) ...[
                        Expanded(
                          child: GestureDetector(
                            onTap: () => setState(() => _trimesterIndex = i),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _trimesterIndex == i
                                    ? _VitPeach.magenta
                                    : _VitPeach.white.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: _trimesterIndex == i
                                      ? _VitPeach.magenta
                                      : _VitPeach.bgMid,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    _guides[i].label.replaceAll(
                                      ' Trimester',
                                      '',
                                    ),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: _trimesterIndex == i
                                          ? _VitPeach.white
                                          : _VitPeach.ink,
                                    ),
                                  ),
                                  Text(
                                    _guides[i].weekRange.replaceAll(
                                      'Weeks ',
                                      'W ',
                                    ),
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: _trimesterIndex == i
                                          ? _VitPeach.white.withValues(
                                              alpha: 0.9,
                                            )
                                          : _VitPeach.inkSoft,
                                    ),
                                  ),
                                  if (i == _currentTrimesterIndex) ...[
                                    const SizedBox(height: 4),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _trimesterIndex == i
                                            ? _VitPeach.white.withValues(
                                                alpha: 0.22,
                                              )
                                            : const Color(0xFFFFF0F5),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'Yours',
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                          color: _trimesterIndex == i
                                              ? _VitPeach.white
                                              : _VitPeach.magenta,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (i < _guides.length - 1) const SizedBox(width: 8),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  _FocusCard(guide: guide),
                  const SizedBox(height: 14),
                  _SectionTitle(
                    title: 'Today’s checklist',
                    subtitle:
                        'Tap to mark taken. Add nutrients below to customize.',
                  ),
                  const SizedBox(height: 8),
                  for (final n in checklist)
                    _ChecklistTile(
                      nutrient: n,
                      taken: _takenToday.contains(n.id),
                      onToggle: () => _toggleTaken(n),
                    ),
                  const SizedBox(height: 16),
                  _SectionTitle(
                    title: 'Doctor-guided nutrients',
                    subtitle:
                        'Typical pregnancy recommendations for ${guide.label.toLowerCase()}. Doses marked * are common targets — confirm yours.',
                  ),
                  const SizedBox(height: 8),
                  for (final n in nutrients)
                    _NutrientCard(
                      nutrient: n,
                      expanded: _expandedId == n.id,
                      inPlan: _inPlan.contains(n.id),
                      priorityColor: _priorityColor(n.priority),
                      priorityLabel: _priorityLabel(n.priority),
                      onExpand: () => setState(() {
                        _expandedId = _expandedId == n.id ? null : n.id;
                      }),
                      onTogglePlan: () => _toggleInPlan(n),
                    ),
                  const SizedBox(height: 12),
                  _SafetyCard(
                    doctorNotes: guide.doctorNotes,
                    avoidItems: _avoidItems,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Educational guide only — not a prescription. Always follow your obstetrician / midwife for personal doses, labs, and brand choices.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: _VitPeach.inkSoft.withValues(alpha: 0.95),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.weeks,
    required this.trimesterLabel,
    required this.taken,
    required this.total,
  });

  final int weeks;
  final String trimesterLabel;
  final int taken;
  final int total;

  @override
  Widget build(BuildContext context) {
    final progress = total == 0 ? 0.0 : (taken / total).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _VitPeach.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _VitPeach.bgMid),
        boxShadow: [
          BoxShadow(
            color: _VitPeach.magenta.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Safe daily nourishment',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: _VitPeach.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Week $weeks · $trimesterLabel',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _VitPeach.inkSoft,
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: _VitPeach.bgDeep,
                    color: _VitPeach.magenta,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  total == 0
                      ? 'Add nutrients to start today’s checklist'
                      : '$taken of $total taken today',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: _VitPeach.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Image.asset(
            'assets/images/vitamins_hero.png',
            width: 88,
            height: 88,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: _VitPeach.bgDeep,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Center(
                child: Text('💊', style: TextStyle(fontSize: 32)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FocusCard extends StatelessWidget {
  const _FocusCard({required this.guide});

  final _TrimesterGuide guide;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _VitPeach.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _VitPeach.bgMid),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _VitPeach.magenta.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.spa_rounded,
                  color: _VitPeach.magenta,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      guide.focusTitle,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: _VitPeach.ink,
                      ),
                    ),
                    Text(
                      guide.weekRange,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _VitPeach.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            guide.focusBody,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: _VitPeach.inkSoft,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: _VitPeach.ink,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 12.5,
            height: 1.35,
            color: _VitPeach.inkSoft,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _ChecklistTile extends StatelessWidget {
  const _ChecklistTile({
    required this.nutrient,
    required this.taken,
    required this.onToggle,
  });

  final _Nutrient nutrient;
  final bool taken;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: _VitPeach.cream,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onToggle,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: taken
                    ? _VitPeach.magenta.withValues(alpha: 0.35)
                    : _VitPeach.bgMid,
              ),
            ),
            child: Row(
              children: [
                Text(nutrient.emoji, style: const TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nutrient.name,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: _VitPeach.ink,
                          decoration: taken ? TextDecoration.lineThrough : null,
                        ),
                      ),
                      Text(
                        nutrient.dailyAmount,
                        style: const TextStyle(
                          fontSize: 12,
                          color: _VitPeach.inkSoft,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  taken ? Icons.check_circle_rounded : Icons.circle_outlined,
                  color: taken ? _VitPeach.magenta : _VitPeach.inkSoft,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NutrientCard extends StatelessWidget {
  const _NutrientCard({
    required this.nutrient,
    required this.expanded,
    required this.inPlan,
    required this.priorityColor,
    required this.priorityLabel,
    required this.onExpand,
    required this.onTogglePlan,
  });

  final _Nutrient nutrient;
  final bool expanded;
  final bool inPlan;
  final Color priorityColor;
  final String priorityLabel;
  final VoidCallback onExpand;
  final VoidCallback onTogglePlan;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _VitPeach.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: expanded
              ? priorityColor.withValues(alpha: 0.45)
              : _VitPeach.bgMid,
        ),
      ),
      child: InkWell(
        onTap: onExpand,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: priorityColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Text(
                      nutrient.emoji,
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nutrient.name,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: _VitPeach.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${nutrient.dailyAmount} · $priorityLabel',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: priorityColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: _VitPeach.inkSoft,
                  ),
                ],
              ),
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 200),
                crossFadeState: expanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                firstChild: const SizedBox(width: double.infinity),
                secondChild: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        nutrient.benefit,
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.4,
                          color: _VitPeach.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (nutrient.whyNow.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Why now: ${nutrient.whyNow}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.35,
                            color: _VitPeach.inkSoft,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: _VitPeach.white.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Food sources: ${nutrient.foodSources}\n\nTip: ${nutrient.tip}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            color: _VitPeach.inkSoft,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: onTogglePlan,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: inPlan
                                ? _VitPeach.magenta
                                : _VitPeach.ink,
                            side: BorderSide(
                              color: inPlan
                                  ? _VitPeach.magenta
                                  : _VitPeach.bgDeep,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            inPlan
                                ? 'In today’s plan · tap to remove'
                                : 'Add to today’s plan',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SafetyCard extends StatelessWidget {
  const _SafetyCard({required this.doctorNotes, required this.avoidItems});

  final List<String> doctorNotes;
  final List<String> avoidItems;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _VitPeach.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _VitPeach.bgMid),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.health_and_safety_rounded, color: _VitPeach.coral),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Safety with your doctor',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: _VitPeach.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final note in doctorNotes) ...[
            _SafeLine(
              icon: Icons.check_circle_outline,
              text: note,
              color: _VitPeach.teal,
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 4),
          const Text(
            'Usually avoid unless prescribed',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: _VitPeach.coral,
            ),
          ),
          const SizedBox(height: 8),
          for (final item in avoidItems) ...[
            _SafeLine(
              icon: Icons.priority_high_rounded,
              text: item,
              color: _VitPeach.coral,
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _SafeLine extends StatelessWidget {
  const _SafeLine({
    required this.icon,
    required this.text,
    required this.color,
  });

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              height: 1.35,
              color: _VitPeach.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
