import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

/// Bridal skincare tool — skin type, goals, and daily AM/PM checklist.
class BrideSkincareGuideScreen extends StatefulWidget {
  const BrideSkincareGuideScreen({
    super.key,
    this.journeyId,
  });

  final String? journeyId;

  @override
  State<BrideSkincareGuideScreen> createState() =>
      _BrideSkincareGuideScreenState();
}

class _BrideSkincareGuideScreenState extends State<BrideSkincareGuideScreen> {
  static const _bg = Color(0xFFFFF5F7);

  static const _skinTypes = <_SkinTypeOption>[
    _SkinTypeOption(id: 'normal', label: 'Normal'),
    _SkinTypeOption(id: 'dry', label: 'Dry'),
    _SkinTypeOption(id: 'oily', label: 'Oily'),
    _SkinTypeOption(id: 'combination', label: 'Combo'),
    _SkinTypeOption(id: 'sensitive', label: 'Sensitive'),
  ];

  static const _goals = <_GoalGuide>[
    _GoalGuide(
      id: 'hydrated',
      icon: Icons.water_drop_rounded,
      iconColor: Color(0xFF5BA8D8),
      label: 'Hydrated',
      why:
          'Hydrated skin looks plump and soft in photos — and feels calmer during busy wedding weeks.',
      tips: [
        'Drink water through the day (aim for 6–8 glasses).',
        'Use a light moisturizer morning and night.',
        'Avoid very hot showers that dry the skin.',
      ],
    ),
    _GoalGuide(
      id: 'glowing',
      icon: Icons.wb_sunny_rounded,
      iconColor: Color(0xFFE8A84A),
      label: 'Glowing',
      why:
          'A natural bridal glow comes from gentle care, sleep, and sunscreen — not harsh products.',
      tips: [
        'Wear SPF every day, even indoors near windows.',
        'Eat iron-rich meals and colorful fruits.',
        'Sleep 7–8 hours to let skin repair overnight.',
      ],
    ),
    _GoalGuide(
      id: 'smooth',
      icon: Icons.spa_rounded,
      iconColor: Color(0xFF6BC4A0),
      label: 'Smooth',
      why:
          'Smooth skin feels comfortable under makeup and bridal jewelry — keep the routine simple.',
      tips: [
        'Exfoliate gently 1–2 times a week (never harsh scrubs daily).',
        'Moisturize while skin is still slightly damp.',
        'Patch-test new products before wedding week.',
      ],
    ),
    _GoalGuide(
      id: 'healthy',
      icon: Icons.favorite_rounded,
      iconColor: AppColors.magenta,
      label: 'Healthy',
      why:
          'Healthy skin supports confidence now and a gentler path toward future motherhood prep.',
      tips: [
        'Cleanse twice daily with a mild face wash.',
        'Don’t pick at spots — it can leave marks.',
        'Manage stress with short walks or breathing.',
      ],
    ),
  ];

  static const _amSteps = <_RoutineStep>[
    _RoutineStep(
      id: 'am_cleanse',
      icon: Icons.water_drop_outlined,
      iconColor: Color(0xFF5BA8D8),
      title: 'Cleanse',
      subtitle: 'Mild face wash, lukewarm water',
      detail:
          'Use lukewarm water and a mild cleanser. Massage softly for 30–40 seconds, then pat dry — never rub hard.',
    ),
    _RoutineStep(
      id: 'am_moisturize',
      icon: Icons.opacity_rounded,
      iconColor: Color(0xFF6BC4A0),
      title: 'Moisturize',
      subtitle: 'Light day cream or gel',
      detail:
          'Apply moisturizer after cleansing while skin is slightly damp. Choose a light cream or gel for daytime comfort under makeup.',
    ),
    _RoutineStep(
      id: 'am_sunscreen',
      icon: Icons.wb_sunny_outlined,
      iconColor: Color(0xFFE8A84A),
      title: 'Sunscreen',
      subtitle: 'SPF 30+ as last step',
      detail:
          'Use SPF 30+ every morning as the last step. Reapply if you’re outdoors for events, mehndi, or fittings.',
    ),
  ];

  static const _pmSteps = <_RoutineStep>[
    _RoutineStep(
      id: 'pm_cleanse',
      icon: Icons.water_drop_outlined,
      iconColor: Color(0xFF5BA8D8),
      title: 'Cleanse',
      subtitle: 'Remove makeup fully',
      detail:
          'Remove makeup first if needed, then cleanse gently. Double-cleanse only if you wore heavy makeup or sunscreen.',
    ),
    _RoutineStep(
      id: 'pm_moisturize',
      icon: Icons.opacity_rounded,
      iconColor: Color(0xFF6BC4A0),
      title: 'Moisturize',
      subtitle: 'Lock in overnight hydration',
      detail:
          'Apply moisturizer after cleansing. Choose a slightly richer cream at night if your skin feels dry.',
    ),
    _RoutineStep(
      id: 'pm_night',
      icon: Icons.bedtime_outlined,
      iconColor: AppColors.iconFamily,
      title: 'Night repair',
      subtitle: 'Simple night cream',
      detail:
          'Apply a simple night cream last. Avoid new actives in the final wedding weeks unless your dermatologist already approved them.',
    ),
  ];

  bool _loading = true;
  bool _saving = false;
  bool _isAm = true;
  String _skinType = 'normal';
  final Set<String> _selectedGoals = {};
  final Map<String, bool> _done = {};

  String get _journeyId =>
      widget.journeyId ??
      UserPreferences.instance.journeyId ??
      'bride';

  List<_RoutineStep> get _activeSteps => _isAm ? _amSteps : _pmSteps;

  int get _doneCount =>
      [..._amSteps, ..._pmSteps].where((s) => _done[s.id] == true).length;

  int get _totalSteps => _amSteps.length + _pmSteps.length;

  String get _glowTip {
    switch (_skinType) {
      case 'dry':
        return 'Layer a hydrating cream morning and night, and sip water through the day.';
      case 'oily':
        return 'Keep products light and non-comedogenic — never skip moisturizer or SPF.';
      case 'combination':
        return 'Use a gel moisturizer on oily zones and a cream on dry cheeks.';
      case 'sensitive':
        return 'Stick to fragrance-free basics and patch-test anything new.';
      default:
        return 'Drink water regularly and wear SPF daily for a natural bridal glow.';
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final settings = await UserRepository.instance.getSkincareSettings(
        journeyId: _journeyId,
      );
      final done = await UserRepository.instance.getSkincareRoutineDone(
        journeyId: _journeyId,
      );
      if (!mounted) return;
      setState(() {
        _skinType = settings['skinType']?.toString() ?? 'normal';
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
      await UserRepository.instance.saveSkincareSettings(
        journeyId: _journeyId,
        settings: {
          'skinType': _skinType,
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

  Future<void> _setSkinType(String id) async {
    setState(() => _skinType = id);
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
      await UserRepository.instance.setSkincareStepDone(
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
        subtitle: 'Skin goal for your bridal glow',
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
          'Skincare Guide',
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
                  'Your skin type',
                          style: TextStyle(
                    fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                const SizedBox(height: 4),
                const Text(
                  'Helps tailor tips for your bridal routine',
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
                    for (final type in _skinTypes)
                      _ChipButton(
                        label: type.label,
                        selected: _skinType == type.id,
                        onTap: () => _setSkinType(type.id),
                ),
              ],
            ),
                const SizedBox(height: 24),
          const Text(
                  'Skin goals',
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
                        'Today’s routine',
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
                  'Check steps as you go · tap info for how-to',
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
                          label: 'Morning',
                          selected: _isAm,
                          onTap: () => setState(() => _isAm = true),
                        ),
                      ),
                      Expanded(
                        child: _PeriodTab(
                          label: 'Night',
                          selected: !_isAm,
                          onTap: () => setState(() => _isAm = false),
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
            padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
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
                              'Glow tip',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                          color: AppColors.textDark,
                        ),
                      ),
                            const SizedBox(height: 6),
                      Text(
                              _glowTip,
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
                Image.asset(
                  'assets/images/bride_skincare_tip.png',
                  width: 72,
                  height: 72,
                  fit: BoxFit.contain,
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
                    'Healthy skin,\nhappy you!',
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
                        ? 'Start today’s simple routine'
                        : doneCount >= totalSteps
                            ? 'Routine complete — glow on'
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
            'assets/images/bride_skincare_hero.png',
            width: 96,
            height: 108,
            fit: BoxFit.contain,
          ),
        ],
      ),
    );
  }
}

class _SkinTypeOption {
  const _SkinTypeOption({required this.id, required this.label});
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
            color: done ? AppColors.magenta.withValues(alpha: 0.35) : AppColors.mistPink,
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
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Try this',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark.withValues(alpha: 0.9),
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
