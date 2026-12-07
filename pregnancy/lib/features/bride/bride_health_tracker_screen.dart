import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Bridal wellness tracker — gentle daily habits & guided health overview.
class BrideHealthTrackerScreen extends StatefulWidget {
  const BrideHealthTrackerScreen({super.key});

  @override
  State<BrideHealthTrackerScreen> createState() =>
      _BrideHealthTrackerScreenState();
}

class _BrideHealthTrackerScreenState extends State<BrideHealthTrackerScreen> {
  static const _bg = Color(0xFFFFF5F7);

  int _glasses = 6;
  static const _glassGoal = 8;
  static const _steps = 7842;
  static const _stepGoal = 10000;
  static const _sleepHours = 7.0;

  double get _habitScore {
    final water = (_glasses / _glassGoal).clamp(0.0, 1.0);
    final steps = (_steps / _stepGoal).clamp(0.0, 1.0);
    final sleep = (_sleepHours / 8).clamp(0.0, 1.0);
    return (water + steps + sleep) / 3;
  }

  String get _encouragement {
    final pct = (_habitScore * 100).round();
    if (pct >= 80) return 'You’re glowing with care today';
    if (pct >= 50) return 'Beautiful progress — keep going gently';
    return 'Small steps today build a healthier tomorrow';
  }

  @override
  Widget build(BuildContext context) {
    final scorePct = (_habitScore * 100).round();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        titleSpacing: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bridal Health Tracker',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            Text(
              'Gentle habits for your big day & beyond',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 10, 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                colors: [AppColors.magentaBright, AppColors.magenta],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.magenta.withValues(alpha: 0.22),
                  blurRadius: 18,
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
                        'Today’s Bridal Wellness',
                        style: TextStyle(
                          color: AppColors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _encouragement,
                        style: TextStyle(
                          color: AppColors.white.withValues(alpha: 0.96),
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: _habitScore.clamp(0.08, 1.0),
                          minHeight: 8,
                          backgroundColor:
                              AppColors.white.withValues(alpha: 0.28),
                          color: AppColors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$scorePct% of today’s gentle goals',
                        style: TextStyle(
                          color: AppColors.white.withValues(alpha: 0.92),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Image.asset(
                  'assets/images/bride_health_insights_heart.png',
                  width: 88,
                  height: 88,
                  fit: BoxFit.contain,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Why this matters',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 8),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _FocusChip(
                icon: Icons.spa_outlined,
                label: 'Wedding energy',
              ),
              _FocusChip(
                icon: Icons.favorite_outline,
                label: 'Steady hormones',
              ),
              _FocusChip(
                icon: Icons.child_care_outlined,
                label: 'Future readiness',
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'Today’s Gentle Habits',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tap water to log a glass. No pressure — just caring for you.',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textMuted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          _HabitCard(
            icon: Icons.directions_walk_rounded,
            iconColor: AppColors.iconHealth,
            title: 'Steps for stamina',
            tip: 'Light walking supports posture for long wedding days.',
            valueLabel: '$_steps',
            goalLabel: '/ $_stepGoal',
            progress: (_steps / _stepGoal).clamp(0.0, 1.0),
          ),
          const SizedBox(height: 10),
          _HabitCard(
            icon: Icons.water_drop_rounded,
            iconColor: AppColors.iconBaby,
            title: 'Hydration for glow',
            tip: 'Water softens skin and helps reduce wedding-week fatigue.',
            valueLabel: '$_glasses',
            goalLabel: '/ $_glassGoal glasses',
            progress: (_glasses / _glassGoal).clamp(0.0, 1.0),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _RoundIconButton(
                  icon: Icons.remove,
                  onTap: () {
                    if (_glasses > 0) setState(() => _glasses--);
                  },
                ),
                const SizedBox(width: 6),
                _RoundIconButton(
                  icon: Icons.add,
                  filled: true,
                  onTap: () {
                    if (_glasses < 12) setState(() => _glasses++);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _HabitCard(
            icon: Icons.bedtime_outlined,
            iconColor: AppColors.iconFamily,
            title: 'Rest & recovery',
            tip: 'Aim for 7–8 hours so your body can repair and glow.',
            valueLabel: '${_sleepHours.toStringAsFixed(0)}h',
            goalLabel: '/ 8h sleep',
            progress: (_sleepHours / 8).clamp(0.0, 1.0),
          ),
          const SizedBox(height: 22),
          const Text(
            'Your Body Snapshot',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Tap any row to learn what it means for a bride-to-be.',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textMuted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.mistPink),
            ),
            child: Column(
              children: [
                for (var i = 0; i < _metrics.length; i++) ...[
                  _MetricTile(
                    metric: _metrics[i],
                    onTap: () => _showMetricGuide(_metrics[i]),
                  ),
                  if (i < _metrics.length - 1)
                    const Divider(
                      height: 1,
                      indent: 68,
                      color: AppColors.mistPink,
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),
          const _GuideTip(
            icon: Icons.restaurant_outlined,
            color: AppColors.iconMedicine,
            title: 'Nourish, don’t restrict',
            body:
                'Balanced meals with iron, protein & greens help energy and bridal glow — crash diets can stress your cycle.',
          ),
          const SizedBox(height: 10),
          const _GuideTip(
            icon: Icons.self_improvement_rounded,
            color: AppColors.iconFamily,
            title: 'Stress softens hormones',
            body:
                'Short walks, prayer, or breathing keep cortisol calmer — better for skin, sleep, and cycle regularity.',
          ),
          const SizedBox(height: 10),
          const _GuideTip(
            icon: Icons.health_and_safety_outlined,
            color: AppColors.iconHealth,
            title: 'Prep for future motherhood',
            body:
                'Healthy habits now (folic acid, iron, sleep) gently prepare your body for a smoother path later.',
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.softPink,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.mistPink),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.favorite_rounded,
                    color: AppColors.magenta,
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'A soft reminder',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Numbers are guides, not judgments. Every bride’s body is different — progress is personal and gentle.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.4,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showMetricGuide(_HealthMetric metric) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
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
                  color: metric.iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(metric.icon, color: metric.iconColor, size: 28),
              ),
              const SizedBox(height: 14),
              Text(
                metric.title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                metric.value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.magenta,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: metric.statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  metric.status,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: metric.statusColor,
                    fontSize: 12.5,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                metric.brideTip,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                metric.actionTip,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Got it',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

const _metrics = <_HealthMetric>[
  _HealthMetric(
    icon: Icons.monitor_weight_outlined,
    iconColor: AppColors.iconFamily,
    title: 'Weight',
    value: '52.5 kg',
    status: 'Steady',
    statusColor: AppColors.iconHealth,
    brideTip:
        'A stable weight helps energy for fittings, mehndi, and long wedding days. Focus on feeling strong — not a number.',
    actionTip: 'Eat regular meals and walk lightly; avoid sudden crash diets.',
  ),
  _HealthMetric(
    icon: Icons.accessibility_new_rounded,
    iconColor: AppColors.iconBaby,
    title: 'BMI',
    value: '21.2',
    status: 'Healthy range',
    statusColor: AppColors.iconHealth,
    brideTip:
        'BMI is only one signal. Being in a healthy range supports hormones and future fertility prep.',
    actionTip: 'If you’re unsure, ask your doctor — especially before pregnancy.',
  ),
  _HealthMetric(
    icon: Icons.spa_outlined,
    iconColor: AppColors.iconHealth,
    title: 'Body Fat',
    value: '22%',
    status: 'Balanced',
    statusColor: AppColors.iconHealth,
    brideTip:
        'A healthy body-fat range supports hormones, cycles, and soft bridal glow — too low can disrupt periods.',
    actionTip: 'Strength + protein help tone gently without extremes.',
  ),
  _HealthMetric(
    icon: Icons.favorite_outline,
    iconColor: AppColors.magenta,
    title: 'Heart Rate',
    value: '72 bpm',
    status: 'Calm & good',
    statusColor: AppColors.iconHealth,
    brideTip:
        'A calm resting heart rate often means good recovery and less stress load — helpful before wedding week.',
    actionTip: 'Try 5 minutes of slow breathing when you feel rushed.',
  ),
  _HealthMetric(
    icon: Icons.bloodtype_outlined,
    iconColor: AppColors.iconMedicine,
    title: 'Blood Pressure',
    value: '118/76',
    status: 'Normal',
    statusColor: AppColors.iconHealth,
    brideTip:
        'Healthy blood pressure supports stamina for ceremonies and is an important check before pregnancy.',
    actionTip: 'Limit excess salt, stay hydrated, and rest when you can.',
  ),
];

class _HealthMetric {
  const _HealthMetric({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.status,
    required this.statusColor,
    required this.brideTip,
    required this.actionTip,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;
  final String status;
  final Color statusColor;
  final String brideTip;
  final String actionTip;
}

class _FocusChip extends StatelessWidget {
  const _FocusChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.mistPink),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.magenta),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.tip,
    required this.valueLabel,
    required this.goalLabel,
    required this.progress,
    this.trailing,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String tip;
  final String valueLabel;
  final String goalLabel;
  final double progress;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.mistPink),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                        fontSize: 14.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tip,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.3,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                valueLabel,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                goalLabel,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              const Spacer(),
              Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.magenta,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress.clamp(0.05, 1.0),
              minHeight: 8,
              backgroundColor: AppColors.ringPink,
              color: AppColors.magenta,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    this.filled = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: filled ? AppColors.magenta : AppColors.softPink,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(
            icon,
            size: 18,
            color: filled ? AppColors.white : AppColors.magenta,
          ),
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.metric, required this.onTap});

  final _HealthMetric metric;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: metric.iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(metric.icon, color: metric.iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    metric.title,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    metric.value,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: metric.statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                metric.status,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: metric.statusColor,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.info_outline,
              size: 16,
              color: AppColors.skipGrey,
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideTip extends StatelessWidget {
  const _GuideTip({
    required this.icon,
    required this.color,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.mistPink),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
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
