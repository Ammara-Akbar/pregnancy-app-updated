import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../bride/bride_cycle_ovulation_screen.dart';
import '../bride/bride_sleep_tracker_screen.dart';
import '../pregnant/pregnant_water_tracker_screen.dart';
import 'miscarriage_checkup_screen.dart';
import 'miscarriage_daily_plan_data.dart';
import 'miscarriage_emotional_support_screen.dart';
import 'miscarriage_medical_guidance_screen.dart';
import 'miscarriage_nutrition_guide_screen.dart';
import 'miscarriage_recovery_workout_screen.dart';

/// Actionable prevention / preconception care — daily habits + prep checklist.
class MiscarriagePreventionScreen extends StatefulWidget {
  const MiscarriagePreventionScreen({super.key});

  @override
  State<MiscarriagePreventionScreen> createState() =>
      _MiscarriagePreventionScreenState();
}

class _MiscarriagePreventionScreenState
    extends State<MiscarriagePreventionScreen> {
  static const _journeyId = 'miscarriage_support';
  static const _toolType = 'miscarriage_prevention';

  static const _habits = <_PreventionHabit>[
    _PreventionHabit(
      id: 'folate',
      title: 'Take folic acid / prenatal vitamin',
      subtitle: 'If your clinician recommends it while preparing.',
      category: 'nutrition',
      icon: Icons.medication_rounded,
      color: Color(0xFFE07A4A),
      bg: Color(0xFFFFF0E6),
    ),
    _PreventionHabit(
      id: 'hydrate',
      title: 'Hydrate well today',
      subtitle: 'Steady water intake supports energy and recovery.',
      category: 'nutrition',
      icon: Icons.water_drop_outlined,
      color: Color(0xFF5BA8D9),
      bg: Color(0xFFE0F2FE),
      quickOpen: _QuickOpen.water,
    ),
    _PreventionHabit(
      id: 'meal',
      title: 'Eat a nutrient-rich meal',
      subtitle: 'Iron, protein, calcium, and colorful produce.',
      category: 'nutrition',
      icon: Icons.restaurant_rounded,
      color: Color(0xFF4C9A72),
      bg: Color(0xFFE4F5EC),
      quickOpen: _QuickOpen.nutrition,
    ),
    _PreventionHabit(
      id: 'avoid',
      title: 'Avoid alcohol, smoking & risky meds',
      subtitle: 'Skip substances that raise risk; ask before new meds.',
      category: 'lifestyle',
      icon: Icons.smoke_free_rounded,
      color: Color(0xFFD45A5A),
      bg: Color(0xFFFCE8E8),
    ),
    _PreventionHabit(
      id: 'move',
      title: 'Gentle movement or short walk',
      subtitle: 'Only what feels safe for your recovery stage.',
      category: 'lifestyle',
      icon: Icons.directions_walk_rounded,
      color: Color(0xFF5BA88A),
      bg: Color(0xFFE4F5EC),
      quickOpen: _QuickOpen.workout,
    ),
    _PreventionHabit(
      id: 'stress',
      title: 'Do a stress reset',
      subtitle: 'Breathing, journaling, or a quiet pause.',
      category: 'stress',
      icon: Icons.self_improvement_rounded,
      color: Color(0xFF8B6BA8),
      bg: Color(0xFFEDE6F8),
      quickOpen: _QuickOpen.emotional,
    ),
    _PreventionHabit(
      id: 'sleep',
      title: 'Protect tonight’s sleep',
      subtitle: 'Aim for a calmer wind-down and consistent bedtime.',
      category: 'lifestyle',
      icon: Icons.bedtime_outlined,
      color: Color(0xFF5B6BA8),
      bg: Color(0xFFE8EAF6),
      quickOpen: _QuickOpen.sleep,
    ),
  ];

  static const _prep = <_PreventionHabit>[
    _PreventionHabit(
      id: 'checkup',
      title: 'Book a preconception / follow-up checkup',
      subtitle: 'Ask about timing, labs, and when trying again is safe.',
      category: 'checkups',
      icon: Icons.medical_services_outlined,
      color: Color(0xFF4A7FB5),
      bg: Color(0xFFE0EEF8),
      quickOpen: _QuickOpen.checkup,
    ),
    _PreventionHabit(
      id: 'meds_review',
      title: 'Review medicines with your clinician',
      subtitle: 'Include vitamins, herbals, and leftover prescriptions.',
      category: 'checkups',
      icon: Icons.fact_check_outlined,
      color: Color(0xFFC24D7F),
      bg: Color(0xFFFCE7F0),
      quickOpen: _QuickOpen.medical,
    ),
    _PreventionHabit(
      id: 'chronic',
      title: 'Discuss chronic conditions',
      subtitle: 'Thyroid, diabetes, clotting, PCOS, infections — get a plan.',
      category: 'checkups',
      icon: Icons.monitor_heart_outlined,
      color: Color(0xFFE45A7A),
      bg: Color(0xFFFCE8EF),
      quickOpen: _QuickOpen.medical,
    ),
    _PreventionHabit(
      id: 'cycle',
      title: 'Track your cycle when ready',
      subtitle: 'Helps you and your clinician understand return of fertility.',
      category: 'lifestyle',
      icon: Icons.egg_outlined,
      color: Color(0xFFD45A8C),
      bg: Color(0xFFFDEAF1),
      quickOpen: _QuickOpen.cycle,
    ),
  ];

  static const _guides = <_GuideTopic>[
    _GuideTopic(
      id: 'lifestyle',
      title: 'Healthy lifestyle',
      body:
          'Steady weight, sleep, and avoiding tobacco/alcohol support a healthier '
          'pregnancy when you are ready. Extreme dieting or over-exercising is not helpful.',
      points: [
        'Aim for balanced meals most days — not perfection.',
        'Limit caffeine if your clinician advises it.',
        'Skip smoking, vaping, recreational drugs, and alcohol.',
        'Ask before using any new medication or herbal product.',
      ],
      icon: Icons.favorite_border_rounded,
      color: Color(0xFFE45A7A),
      bg: Color(0xFFFCE8EF),
    ),
    _GuideTopic(
      id: 'nutrition',
      title: 'Balanced nutrition',
      body:
          'Folic acid, iron, protein, and overall nutrition matter before and after '
          'conception. Food is support — not a guarantee.',
      points: [
        'Ask about folic acid / prenatal vitamins.',
        'Include iron-rich foods if bleeding was heavy.',
        'Prioritize protein, produce, dairy or fortified alternatives, and healthy fats.',
        'Stay hydrated through the day.',
      ],
      icon: Icons.eco_outlined,
      color: Color(0xFF4C9A72),
      bg: Color(0xFFE4F5EC),
    ),
    _GuideTopic(
      id: 'stress',
      title: 'Stress management',
      body:
          'Everyday stress does not cause miscarriage. Still, gentle stress care '
          'helps sleep, mood, and daily coping while you heal.',
      points: [
        'Try short breathing or grounding breaks.',
        'Protect rest on heavy grief days.',
        'Talk with someone you trust or a counselor.',
        'Use the mental wellbeing tools when waves hit.',
      ],
      icon: Icons.self_improvement_rounded,
      color: Color(0xFF8B6BA8),
      bg: Color(0xFFEDE6F8),
    ),
    _GuideTopic(
      id: 'checkups',
      title: 'Regular check-ups',
      body:
          'Follow-up and preconception visits help catch treatable issues and '
          'clarify when trying again may be safer for you.',
      points: [
        'Keep scheduled recovery checkups.',
        'Ask about labs (hCG, thyroid, infection, etc.) that fit your history.',
        'Review medications and supplements together.',
        'Discuss timing for trying again — there is no universal deadline.',
      ],
      icon: Icons.medical_services_outlined,
      color: Color(0xFF4A7FB5),
      bg: Color(0xFFE0EEF8),
    ),
  ];

  final _scrollController = ScrollController();
  final _habitsKey = GlobalKey();
  final _prepKey = GlobalKey();
  final _guidesKey = GlobalKey();

  bool _loading = true;
  bool _saving = false;
  final Set<String> _doneHabits = {};
  final Set<String> _donePrep = {};
  String? _focusCategory;

  String get _dateKey => UserRepository.dailyTaskDateKey();

  int get _habitDone => _habits.where((h) => _doneHabits.contains(h.id)).length;
  int get _prepDone => _prep.where((h) => _donePrep.contains(h.id)).length;
  double get _habitProgress =>
      _habits.isEmpty ? 0 : _habitDone / _habits.length;

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final items = await UserRepository.instance.getProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
      );
      final habits = <String>{};
      final prep = <String>{};
      for (final item in items) {
        final note = (item['note'] ?? '').toString();
        if (note.isEmpty || item['done'] != true) continue;
        final kind = item['kind']?.toString();
        if (kind == 'prep') {
          prep.add(note);
        } else if (kind == 'habit' &&
            item['dateKey']?.toString() == _dateKey) {
          habits.add(note);
        }
      }
      if (!mounted) return;
      setState(() {
        _doneHabits
          ..clear()
          ..addAll(habits);
        _donePrep
          ..clear()
          ..addAll(prep);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<List<Map<String, dynamic>>> _baseItems() async {
    final existing = await UserRepository.instance.getProfileToolItems(
      journeyId: _journeyId,
      toolType: _toolType,
    );
    return [
      for (final e in existing)
        if (!(e['kind']?.toString() == 'habit' &&
                e['dateKey']?.toString() == _dateKey) &&
            e['kind']?.toString() != 'prep')
          Map<String, dynamic>.from(e),
    ];
  }

  Future<void> _persist() async {
    final keep = await _baseItems();
    final now = DateTime.now().millisecondsSinceEpoch;

    for (final id in _doneHabits) {
      final match = _habits.where((h) => h.id == id);
      if (match.isEmpty) continue;
      final h = match.first;
      keep.add({
        'id': 'habit_${h.id}_$_dateKey',
        'title': h.title,
        'kind': 'habit',
        'note': h.id,
        'category': h.category,
        'dateKey': _dateKey,
        'dateMs': now,
        'done': true,
        'updatedAtMs': now,
      });
    }

    for (final id in _donePrep) {
      final match = _prep.where((h) => h.id == id);
      if (match.isEmpty) continue;
      final h = match.first;
      keep.add({
        'id': 'prep_${h.id}',
        'title': h.title,
        'kind': 'prep',
        'note': h.id,
        'category': h.category,
        'dateMs': now,
        'done': true,
        'updatedAtMs': now,
      });
    }

    await UserRepository.instance.saveProfileToolItems(
      journeyId: _journeyId,
      toolType: _toolType,
      items: keep,
    );
  }

  Future<void> _toggleHabit(_PreventionHabit habit) async {
    if (_saving) return;
    HapticFeedback.selectionClick();
    setState(() {
      if (_doneHabits.contains(habit.id)) {
        _doneHabits.remove(habit.id);
      } else {
        _doneHabits.add(habit.id);
      }
    });
    setState(() => _saving = true);
    try {
      await _persist();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _togglePrep(_PreventionHabit item) async {
    if (_saving) return;
    HapticFeedback.selectionClick();
    setState(() {
      if (_donePrep.contains(item.id)) {
        _donePrep.remove(item.id);
      } else {
        _donePrep.add(item.id);
      }
    });
    setState(() => _saving = true);
    try {
      await _persist();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openQuick(_QuickOpen? target) async {
    if (target == null) return;
    Widget page;
    switch (target) {
      case _QuickOpen.water:
        page = const PregnantWaterTrackerScreen(journeyId: _journeyId);
      case _QuickOpen.nutrition:
        page = const MiscarriageNutritionGuideScreen();
      case _QuickOpen.workout:
        page = const MiscarriageRecoveryWorkoutScreen();
      case _QuickOpen.emotional:
        page = const MiscarriageEmotionalSupportScreen();
      case _QuickOpen.sleep:
        page = const BrideSleepTrackerScreen(journeyId: _journeyId);
      case _QuickOpen.checkup:
        final days = await MiscarriageDailyPlanData.resolveDaysSinceLoss(
          fallback: 18,
        );
        if (!mounted) return;
        page = MiscarriageCheckupScreen(daysSinceLoss: days);
      case _QuickOpen.medical:
        page = const MiscarriageMedicalGuidanceScreen();
      case _QuickOpen.cycle:
        page = const BrideCycleOvulationScreen();
    }
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    if (mounted) await _load();
  }

  void _focusPillar(String category) {
    setState(() => _focusCategory = category);
    final key = category == 'checkups' ? _prepKey : _habitsKey;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = key.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          alignment: 0.08,
        );
      }
    });
  }

  List<_PreventionHabit> get _visibleHabits {
    final focus = _focusCategory;
    if (focus == null || focus == 'checkups') return _habits;
    return _habits.where((h) => h.category == focus).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      appBar: AppBar(
        backgroundColor: AppColors.softPink,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        centerTitle: true,
        title: const Column(
          children: [
            Text(
              'Miscarriage Prevention',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 4),
            Text(
              'Supportive habits for a healthier tomorrow.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.magenta,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : RefreshIndicator(
                color: AppColors.magenta,
                onRefresh: _load,
                child: ListView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  children: [
                    _HeroPillars(onSelect: _focusPillar),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF6E8),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFFE0B2)),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: Color(0xFFB7791F),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Many miscarriages cannot be prevented. These steps '
                              'support overall health and preconception care — they '
                              'are not a promise or medical diagnosis.',
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.4,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _ProgressCard(
                      done: _habitDone,
                      total: _habits.length,
                      progress: _habitProgress,
                      prepDone: _prepDone,
                      prepTotal: _prep.length,
                    ),
                    const SizedBox(height: 18),
                    KeyedSubtree(
                      key: _habitsKey,
                      child: _SectionHeader(
                        title: "Today's care habits",
                        trailing: _focusCategory != null &&
                                _focusCategory != 'checkups'
                            ? TextButton(
                                onPressed: () =>
                                    setState(() => _focusCategory = null),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.magenta,
                                  padding: EdgeInsets.zero,
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Text(
                                  'Show all',
                                  style: TextStyle(fontWeight: FontWeight.w700),
                                ),
                              )
                            : Text(
                                '$_habitDone / ${_habits.length}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textMuted,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Tap a habit to mark it done. Use the arrow to open a related tool.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final habit in _visibleHabits) ...[
                      _HabitTile(
                        habit: habit,
                        done: _doneHabits.contains(habit.id),
                        onToggle: () => _toggleHabit(habit),
                        onOpen: habit.quickOpen == null
                            ? null
                            : () => _openQuick(habit.quickOpen),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 10),
                    KeyedSubtree(
                      key: _prepKey,
                      child: _SectionHeader(
                        title: 'Prep checklist',
                        trailing: Text(
                          '$_prepDone / ${_prep.length}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Longer-term steps that stay checked until you clear them.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final item in _prep) ...[
                      _HabitTile(
                        habit: item,
                        done: _donePrep.contains(item.id),
                        onToggle: () => _togglePrep(item),
                        onOpen: item.quickOpen == null
                            ? null
                            : () => _openQuick(item.quickOpen),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 12),
                    const Text(
                      'Quick tools',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _QuickChip(
                          label: 'Nutrition',
                          icon: Icons.restaurant_rounded,
                          onTap: () => _openQuick(_QuickOpen.nutrition),
                        ),
                        _QuickChip(
                          label: 'Movement',
                          icon: Icons.directions_walk_rounded,
                          onTap: () => _openQuick(_QuickOpen.workout),
                        ),
                        _QuickChip(
                          label: 'Checkups',
                          icon: Icons.event_available_outlined,
                          onTap: () => _openQuick(_QuickOpen.checkup),
                        ),
                        _QuickChip(
                          label: 'Cycle',
                          icon: Icons.egg_outlined,
                          onTap: () => _openQuick(_QuickOpen.cycle),
                        ),
                        _QuickChip(
                          label: 'Mental wellbeing',
                          icon: Icons.favorite_outline_rounded,
                          onTap: () => _openQuick(_QuickOpen.emotional),
                        ),
                        _QuickChip(
                          label: 'Guidance',
                          icon: Icons.menu_book_outlined,
                          onTap: () => _openQuick(_QuickOpen.medical),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    KeyedSubtree(
                      key: _guidesKey,
                      child: const Text(
                        'Why these steps help',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final guide in _guides) ...[
                      _GuideCard(topic: guide),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                      decoration: BoxDecoration(
                        color: AppColors.blush,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Tip',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.magenta,
                                  ),
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'Preconception care and early prenatal care can make a real difference when you are ready — go at your own pace.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.4,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Image.asset(
                            'assets/images/miscarriage_prevention_tip_heart.png',
                            width: 86,
                            height: 86,
                            fit: BoxFit.contain,
                            errorBuilder: (_, error, stack) => const Icon(
                              Icons.favorite_rounded,
                              size: 56,
                              color: AppColors.magenta,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

enum _QuickOpen {
  water,
  nutrition,
  workout,
  emotional,
  sleep,
  checkup,
  medical,
  cycle,
}

class _PreventionHabit {
  const _PreventionHabit({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.icon,
    required this.color,
    required this.bg,
    this.quickOpen,
  });

  final String id;
  final String title;
  final String subtitle;
  final String category;
  final IconData icon;
  final Color color;
  final Color bg;
  final _QuickOpen? quickOpen;
}

class _GuideTopic {
  const _GuideTopic({
    required this.id,
    required this.title,
    required this.body,
    required this.points,
    required this.icon,
    required this.color,
    required this.bg,
  });

  final String id;
  final String title;
  final String body;
  final List<String> points;
  final IconData icon;
  final Color color;
  final Color bg;
}

class _HeroPillars extends StatelessWidget {
  const _HeroPillars({required this.onSelect});

  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 280,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            'assets/images/miscarriage_prevention_hero.png',
            width: 170,
            height: 200,
            fit: BoxFit.contain,
            errorBuilder: (_, error, stack) => const Icon(
              Icons.favorite_rounded,
              size: 90,
              color: AppColors.magenta,
            ),
          ),
          Positioned(
            left: 0,
            top: 18,
            child: _PillarBubble(
              icon: Icons.favorite_border_rounded,
              label: 'Healthy\nLifestyle',
              color: const Color(0xFFE45A7A),
              glow: const Color(0xFFF3C2D2),
              onTap: () => onSelect('lifestyle'),
            ),
          ),
          Positioned(
            right: 0,
            top: 18,
            child: _PillarBubble(
              icon: Icons.self_improvement_rounded,
              label: 'Stress\nManagement',
              color: const Color(0xFF8B6BA8),
              glow: const Color(0xFFD8CBEA),
              onTap: () => onSelect('stress'),
            ),
          ),
          Positioned(
            left: 0,
            bottom: 8,
            child: _PillarBubble(
              icon: Icons.eco_outlined,
              label: 'Balanced\nNutrition',
              color: const Color(0xFF4C9A72),
              glow: const Color(0xFFC5E4D2),
              onTap: () => onSelect('nutrition'),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 8,
            child: _PillarBubble(
              icon: Icons.medical_services_outlined,
              label: 'Regular\nCheck-ups',
              color: const Color(0xFF4A7FB5),
              glow: const Color(0xFFC5D8EA),
              onTap: () => onSelect('checkups'),
            ),
          ),
        ],
      ),
    );
  }
}

class _PillarBubble extends StatelessWidget {
  const _PillarBubble({
    required this.icon,
    required this.label,
    required this.color,
    required this.glow,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color glow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 96,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Column(
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: glow,
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.10),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.2,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1A1C3D),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({
    required this.done,
    required this.total,
    required this.progress,
    required this.prepDone,
    required this.prepTotal,
  });

  final int done;
  final int total;
  final double progress;
  final int prepDone;
  final int prepTotal;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.mistPink.withValues(alpha: 0.75)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 58,
            height: 58,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  strokeWidth: 6,
                  backgroundColor: AppColors.mistPink,
                  color: AppColors.magenta,
                ),
                Center(
                  child: Text(
                    '${(progress * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  done == total && total > 0
                      ? 'Today’s habits complete'
                      : 'Today’s care progress',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$done of $total habits · Prep $prepDone / $prepTotal',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.trailing});

  final String title;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
        ),
        trailing,
      ],
    );
  }
}

class _HabitTile extends StatelessWidget {
  const _HabitTile({
    required this.habit,
    required this.done,
    required this.onToggle,
    this.onOpen,
  });

  final _PreventionHabit habit;
  final bool done;
  final VoidCallback onToggle;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: done
                  ? AppColors.magenta.withValues(alpha: 0.35)
                  : AppColors.mistPink.withValues(alpha: 0.75),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: habit.bg,
                  shape: BoxShape.circle,
                ),
                child: Icon(habit.icon, color: habit.color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.title,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                        decoration: done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      habit.subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (onOpen != null)
                IconButton(
                  tooltip: 'Open related tool',
                  onPressed: onOpen,
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    Icons.north_east_rounded,
                    size: 18,
                    color: habit.color,
                  ),
                ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 24,
                height: 24,
                margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(
                  color: done ? AppColors.iconHealth : Colors.transparent,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: done ? AppColors.iconHealth : AppColors.skipGrey,
                    width: 1.6,
                  ),
                ),
                child: done
                    ? const Icon(Icons.check, size: 14, color: Colors.white)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: AppColors.mistPink.withValues(alpha: 0.8),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: AppColors.magenta),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideCard extends StatelessWidget {
  const _GuideCard({required this.topic});

  final _GuideTopic topic;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.mistPink.withValues(alpha: 0.75)),
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: topic.bg, shape: BoxShape.circle),
            child: Icon(topic.icon, color: topic.color, size: 20),
          ),
          title: Text(
            topic.title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          children: [
            Text(
              topic.body,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.4,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 10),
            for (final point in topic.points) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Icon(
                      Icons.circle,
                      size: 6,
                      color: topic.color,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      point,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],
          ],
        ),
      ),
    );
  }
}
