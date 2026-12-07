import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

/// Bridal haircare tool — hair type, goals, and daily / wash-day checklist.
class BrideHaircareTipsScreen extends StatefulWidget {
  const BrideHaircareTipsScreen({
    super.key,
    this.journeyId,
  });

  final String? journeyId;

  @override
  State<BrideHaircareTipsScreen> createState() =>
      _BrideHaircareTipsScreenState();
}

class _BrideHaircareTipsScreenState extends State<BrideHaircareTipsScreen> {
  static const _bg = Color(0xFFFFF5F7);

  static const _hairTypes = <_HairTypeOption>[
    _HairTypeOption(id: 'normal', label: 'Normal'),
    _HairTypeOption(id: 'dry', label: 'Dry'),
    _HairTypeOption(id: 'oily', label: 'Oily'),
    _HairTypeOption(id: 'damaged', label: 'Damaged'),
    _HairTypeOption(id: 'curly', label: 'Curly'),
  ];

  static const _goals = <_GoalGuide>[
    _GoalGuide(
      id: 'shiny',
      icon: Icons.auto_awesome,
      iconColor: Color(0xFFE8A84A),
      label: 'Shiny',
      why:
          'Shine comes from a healthy scalp and smooth cuticles — perfect for bridal photos and jewelry looks.',
      tips: [
        'Rinse with cool water at the end of your wash.',
        'Use a light serum or oil only on mid-lengths and ends.',
        'Avoid washing hair every day if it feels dry.',
      ],
    ),
    _GoalGuide(
      id: 'soft',
      icon: Icons.spa_rounded,
      iconColor: Color(0xFF6BC4A0),
      label: 'Soft',
      why:
          'Soft hair feels nicer for styling and sits beautifully under dupattas, flowers, and bridal accessories.',
      tips: [
        'Condition after every wash — focus on ends.',
        'Detangle gently with a wide-tooth comb.',
        'Sleep on a soft pillowcase to reduce friction.',
      ],
    ),
    _GoalGuide(
      id: 'strong',
      icon: Icons.favorite_rounded,
      iconColor: AppColors.magenta,
      label: 'Strong',
      why:
          'Stronger strands mean less breakage during heat styling and long wedding prep days.',
      tips: [
        'Do a weekly oil massage for scalp circulation.',
        'Eat protein-rich meals (eggs, daal, yogurt, nuts).',
        'Trim split ends every 6–8 weeks.',
      ],
    ),
    _GoalGuide(
      id: 'healthy',
      icon: Icons.opacity_rounded,
      iconColor: Color(0xFF5BA8D8),
      label: 'Healthy',
      why:
          'Healthy hair starts with a calm scalp and gentle habits — not harsh daily treatments.',
      tips: [
        'Use mild shampoo 2–3 times a week.',
        'Always use heat protectant before styling.',
        'Stay hydrated and manage stress gently.',
      ],
    ),
  ];

  static const _dailySteps = <_RoutineStep>[
    _RoutineStep(
      id: 'daily_brush',
      icon: Icons.brush_outlined,
      iconColor: Color(0xFF5BA8D8),
      title: 'Gentle detangle',
      subtitle: 'Wide-tooth comb, start from ends',
      detail:
          'Detangle gently with a wide-tooth comb, starting from the ends and working up. Never yank through knots — especially before bridal trials.',
    ),
    _RoutineStep(
      id: 'daily_ends',
      icon: Icons.opacity_rounded,
      iconColor: Color(0xFF6BC4A0),
      title: 'Protect ends',
      subtitle: 'Light oil or serum on mid-lengths',
      detail:
          'Apply a drop of light oil or serum only on mid-lengths and ends. Keep product off the scalp if your roots get oily quickly.',
    ),
    _RoutineStep(
      id: 'daily_protect',
      icon: Icons.air_rounded,
      iconColor: Color(0xFFE8A84A),
      title: 'Heat protect / soft day',
      subtitle: 'Protectant if styling, or air-dry',
      detail:
          'If you use heat tools, apply heat protectant first on medium heat. On rest days, leave hair loose or in a soft braid instead.',
    ),
  ];

  static const _washSteps = <_RoutineStep>[
    _RoutineStep(
      id: 'wash_shampoo',
      icon: Icons.water_drop_outlined,
      iconColor: Color(0xFF5BA8D8),
      title: 'Gentle wash',
      subtitle: 'Mild shampoo on scalp only',
      detail:
          'Massage shampoo into the scalp, not the lengths. Over-washing can strip oils and make hair look dull before events.',
    ),
    _RoutineStep(
      id: 'wash_condition',
      icon: Icons.opacity_rounded,
      iconColor: Color(0xFF6BC4A0),
      title: 'Deep condition',
      subtitle: 'Conditioner mid-length to ends',
      detail:
          'Apply conditioner from mid-length to ends, leave 2–3 minutes, then rinse. This keeps bridal styles soft and manageable.',
    ),
    _RoutineStep(
      id: 'wash_oil',
      icon: Icons.spa_outlined,
      iconColor: AppColors.iconFamily,
      title: 'Oil massage',
      subtitle: 'Weekly scalp care',
      detail:
          'Warm a little oil, massage for 5–8 minutes, leave 1–2 hours (or overnight), then wash gently. Helps roots feel nourished.',
    ),
    _RoutineStep(
      id: 'wash_trim_note',
      icon: Icons.content_cut_rounded,
      iconColor: AppColors.magenta,
      title: 'Trim reminder',
      subtitle: 'Check if ends need a tidy',
      detail:
          'Small trims every 6–8 weeks remove split ends so hair looks fuller in wedding hairstyles — you don’t need a big cut.',
    ),
  ];

  bool _loading = true;
  bool _saving = false;
  bool _isDaily = true;
  String _hairType = 'normal';
  final Set<String> _selectedGoals = {};
  final Map<String, bool> _done = {};

  String get _journeyId =>
      widget.journeyId ??
      UserPreferences.instance.journeyId ??
      'bride';

  List<_RoutineStep> get _activeSteps => _isDaily ? _dailySteps : _washSteps;

  int get _doneCount =>
      [..._dailySteps, ..._washSteps].where((s) => _done[s.id] == true).length;

  int get _totalSteps => _dailySteps.length + _washSteps.length;

  String get _careTip {
    switch (_hairType) {
      case 'dry':
        return 'Condition every wash and use a light oil on ends — skip daily shampoo.';
      case 'oily':
        return 'Wash the scalp thoroughly, keep oils on ends only, and avoid heavy products at roots.';
      case 'damaged':
        return 'Prioritize conditioner, heat protectant, and fewer hot tools before the wedding.';
      case 'curly':
        return 'Detangle wet with conditioner in, and refresh with leave-in instead of daily washing.';
      default:
        return 'Wash 2–3 times a week, protect ends daily, and plan an oil day each week.';
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final settings = await UserRepository.instance.getHaircareSettings(
        journeyId: _journeyId,
      );
      final done = await UserRepository.instance.getHaircareRoutineDone(
        journeyId: _journeyId,
      );
      if (!mounted) return;
      setState(() {
        _hairType = settings['hairType']?.toString() ?? 'normal';
        _selectedGoals
          ..clear()
          ..addAll(
            ((settings['goals'] as List?) ?? const [])
                .map((e) => e.toString()),
          );
        _done
          ..clear()
          ..addAll(done);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _persistSettings() async {
    if (_saving) return;
    _saving = true;
    try {
      await UserRepository.instance.saveHaircareSettings(
        journeyId: _journeyId,
        settings: {
          'hairType': _hairType,
          'goals': _selectedGoals.toList(),
        },
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Couldn’t save: $e')),
      );
    } finally {
      _saving = false;
    }
  }

  Future<void> _setHairType(String id) async {
    setState(() => _hairType = id);
    await _persistSettings();
  }

  Future<void> _toggleGoal(String id) async {
    setState(() {
      if (_selectedGoals.contains(id)) {
        _selectedGoals.remove(id);
      } else {
        _selectedGoals.add(id);
      }
    });
    await _persistSettings();
  }

  Future<void> _toggleStep(String stepId) async {
    final next = !(_done[stepId] == true);
    setState(() => _done[stepId] = next);
    try {
      await UserRepository.instance.setHaircareStepDone(
        journeyId: _journeyId,
        stepId: stepId,
        done: next,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _done[stepId] = !next);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Couldn’t update step: $e')),
      );
    }
  }

  void _showGoal(BuildContext context, _GoalGuide goal) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _GuideSheet(
        icon: goal.icon,
        iconColor: goal.iconColor,
        title: goal.label,
        subtitle: 'Hair goal for your bridal look',
        body: goal.why,
        tips: goal.tips,
        actionLabel: _selectedGoals.contains(goal.id)
            ? 'Remove from my goals'
            : 'Add to my goals',
        onAction: () {
          Navigator.pop(ctx);
          _toggleGoal(goal.id);
        },
      ),
    );
  }

  void _showStep(BuildContext context, _RoutineStep step) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _GuideSheet(
        icon: step.icon,
        iconColor: step.iconColor,
        title: step.title,
        subtitle: step.subtitle,
        body: step.detail,
        tips: const [],
        actionLabel: _done[step.id] == true ? 'Mark as not done' : 'Mark as done',
        onAction: () {
          Navigator.pop(ctx);
          _toggleStep(step.id);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.textDark,
        title: const Text(
          'Haircare Tips',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.magenta),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              children: [
                _HeroCard(doneCount: _doneCount, totalSteps: _totalSteps),
                const SizedBox(height: 22),
                const Text(
                  'Your hair type',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Helps tailor tips for bridal hair prep',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final type in _hairTypes)
                      _ChipButton(
                        label: type.label,
                        selected: _hairType == type.id,
                        onTap: () => _setHairType(type.id),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  'Hair goals',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tap to select · hold for tips',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    for (final goal in _goals)
                      Expanded(
                        child: _GoalItem(
                          icon: goal.icon,
                          iconColor: goal.iconColor,
                          label: goal.label,
                          selected: _selectedGoals.contains(goal.id),
                          onTap: () => _toggleGoal(goal.id),
                          onLongPress: () => _showGoal(context, goal),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Today’s haircare',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    Text(
                      '$_doneCount/$_totalSteps',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.magenta,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Daily habits + wash-day steps · tap info for how-to',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.softPink,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.mistPink),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _PeriodTab(
                          label: 'Daily',
                          selected: _isDaily,
                          onTap: () => setState(() => _isDaily = true),
                        ),
                      ),
                      Expanded(
                        child: _PeriodTab(
                          label: 'Wash day',
                          selected: !_isDaily,
                          onTap: () => setState(() => _isDaily = false),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                for (final step in _activeSteps) ...[
                  _StepTile(
                    icon: step.icon,
                    iconColor: step.iconColor,
                    title: step.title,
                    subtitle: step.subtitle,
                    done: _done[step.id] == true,
                    onToggle: () => _toggleStep(step.id),
                    onInfo: () => _showStep(context, step),
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                  decoration: BoxDecoration(
                    color: AppColors.softPink,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.mistPink),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Care tip',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: AppColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _careTip,
                              style: const TextStyle(
                                fontSize: 12.5,
                                height: 1.35,
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.auto_awesome,
                        color: AppColors.magenta.withValues(alpha: 0.7),
                        size: 36,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.doneCount,
    required this.totalSteps,
  });

  final int doneCount;
  final int totalSteps;

  @override
  Widget build(BuildContext context) {
    final progress = totalSteps == 0 ? 0.0 : doneCount / totalSteps;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
      decoration: BoxDecoration(
        color: AppColors.softPink,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.mistPink),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Strong hair,\nbeautiful you!',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    doneCount == 0
                        ? 'Start today’s gentle haircare'
                        : doneCount >= totalSteps
                            ? 'Haircare complete for today'
                            : '$doneCount of $totalSteps steps done today',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      backgroundColor: AppColors.white,
                      color: AppColors.magenta,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Image.asset(
            'assets/images/bride_haircare_hero.png',
            width: 96,
            height: 108,
            fit: BoxFit.contain,
          ),
        ],
      ),
    );
  }
}

class _HairTypeOption {
  const _HairTypeOption({required this.id, required this.label});
  final String id;
  final String label;
}

class _GoalGuide {
  const _GoalGuide({
    required this.id,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.why,
    required this.tips,
  });

  final String id;
  final IconData icon;
  final Color iconColor;
  final String label;
  final String why;
  final List<String> tips;
}

class _RoutineStep {
  const _RoutineStep({
    required this.id,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.detail,
  });

  final String id;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String detail;
}

class _ChipButton extends StatelessWidget {
  const _ChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.magenta : AppColors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppColors.magenta : AppColors.mistPink,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.white : AppColors.textDark,
            ),
          ),
        ),
      ),
    );
  }
}

class _GoalItem extends StatelessWidget {
  const _GoalItem({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: selected
                    ? iconColor.withValues(alpha: 0.22)
                    : iconColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected
                      ? iconColor
                      : iconColor.withValues(alpha: 0.25),
                  width: selected ? 2 : 1,
                ),
              ),
              child: Icon(icon, color: iconColor, size: 26),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.magenta : AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodTab extends StatelessWidget {
  const _PeriodTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.white : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: selected ? AppColors.magenta : AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  const _StepTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.done,
    required this.onToggle,
    required this.onInfo,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool done;
  final VoidCallback onToggle;
  final VoidCallback onInfo;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: done
                ? AppColors.magenta.withValues(alpha: 0.35)
                : AppColors.mistPink,
          ),
        ),
        child: Row(
          children: [
            IconButton(
              onPressed: onToggle,
              icon: Icon(
                done
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked,
                color: done ? AppColors.magenta : AppColors.skipGrey,
              ),
            ),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14.5,
                      color: AppColors.textDark,
                      decoration:
                          done ? TextDecoration.lineThrough : TextDecoration.none,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onInfo,
              icon: const Icon(
                Icons.info_outline,
                size: 20,
                color: AppColors.skipGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideSheet extends StatelessWidget {
  const _GuideSheet({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.body,
    required this.tips,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String body;
  final List<String> tips;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.mistPink,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 18),
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, color: iconColor, size: 28),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.magenta,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              height: 1.45,
              color: AppColors.textMuted,
            ),
          ),
          if (tips.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Try this',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
            ),
            const SizedBox(height: 8),
            for (final tip in tips) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: AppColors.magenta,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tip,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.magenta,
                foregroundColor: AppColors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                actionLabel,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Close',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
