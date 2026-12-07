import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// My Progress — week/month overview for postpartum workouts.
class NewMotherPpProgressScreen extends StatefulWidget {
  const NewMotherPpProgressScreen({super.key});

  @override
  State<NewMotherPpProgressScreen> createState() =>
      _NewMotherPpProgressScreenState();
}

class _NewMotherPpProgressScreenState extends State<NewMotherPpProgressScreen> {
  int _range = 0; // 0 Week, 1 Month, 2 All Time

  static const _skills = [
    ('Mobility', 0.80, AppColors.iconHealth),
    ('Strength', 0.65, AppColors.magenta),
    ('Endurance', 0.70, AppColors.iconBaby),
    ('Flexibility', 0.75, AppColors.iconMedicine),
  ];

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _dates = [12, 13, 14, 15, 16, 17, 18];
  // 0 done, 1 today, 2 upcoming
  static const _dayStates = [0, 0, 0, 0, 1, 2, 2];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                    color: AppColors.textDark,
                  ),
                  const Expanded(
                    child: Text(
                      'My Progress',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.calendar_month_outlined),
                    color: AppColors.textDark,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.blush,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Row(
                      children: [
                        for (var i = 0; i < 3; i++)
                          Expanded(
                            child: Material(
                              color: _range == i
                                  ? AppColors.magenta
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(24),
                              child: InkWell(
                                onTap: () => setState(() => _range = i),
                                borderRadius: BorderRadius.circular(24),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 11,
                                  ),
                                  child: Text(
                                    const ['Week', 'Month', 'All Time'][i],
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: _range == i
                                          ? AppColors.white
                                          : AppColors.textDark,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.chevron_left_rounded, color: AppColors.skipGrey),
                      SizedBox(width: 8),
                      Text(
                        'May 12 – May 18, 2024',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.skipGrey,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
                    decoration: BoxDecoration(
                      color: AppColors.magenta,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.magenta.withValues(alpha: 0.28),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Workout Progress',
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.white,
                                    ),
                                  ),
                                  SizedBox(height: 10),
                                  Text(
                                    '4 / 6',
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.white,
                                      height: 1,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Workouts Completed',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFFEDC8D8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(
                              width: 78,
                              height: 78,
                              child: CustomPaint(
                                painter: const _ProgressRingPainter(
                                  0.67,
                                  trackColor: Color(0x55FFFFFF),
                                  progressColor: AppColors.white,
                                ),
                                child: const Center(
                                  child: Text(
                                    '67%',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Divider(
                          height: 1,
                          color: AppColors.white.withValues(alpha: 0.22),
                        ),
                        const SizedBox(height: 14),
                        const Row(
                          children: [
                            Expanded(
                              child: _MiniMetric(
                                label: 'Total Time',
                                value: '1h 15m',
                                onDark: true,
                              ),
                            ),
                            _MetricDivider(onDark: true),
                            Expanded(
                              child: _MiniMetric(
                                label: 'Calories Burned',
                                value: '320 kcal',
                                onDark: true,
                              ),
                            ),
                            _MetricDivider(onDark: true),
                            Expanded(
                              child: _MiniMetric(
                                label: 'Current Streak 🔥',
                                value: '4 Days',
                                onDark: true,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Weekly Calendar',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (var i = 0; i < 7; i++)
                        _DayDot(
                          label: _days[i],
                          date: _dates[i],
                          state: _dayStates[i],
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Your Progress',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final s in _skills) ...[
                    _SkillBar(
                      label: s.$1,
                      progress: s.$2,
                      color: s.$3,
                    ),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
                    decoration: BoxDecoration(
                      color: AppColors.blush,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.mistPink),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.settings_suggest_outlined,
                                    color: AppColors.magenta,
                                    size: 18,
                                  ),
                                  SizedBox(width: 6),
                                  Text(
                                    'Keep going',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.magenta,
                                    ),
                                  ),
                                ],
                              ),
                              SizedBox(height: 6),
                              Text(
                                "Consistency is the key! Keep going, you're doing amazing.",
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.35,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Image.asset(
                          'assets/images/new_mother_pp_winged_heart.png',
                          width: 64,
                          height: 64,
                          fit: BoxFit.contain,
                          errorBuilder: (_, error, stack) => const Icon(
                            Icons.favorite_rounded,
                            color: AppColors.magenta,
                            size: 40,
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
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({
    required this.label,
    required this.value,
    this.onDark = false,
  });

  final String label;
  final String value;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: onDark
                ? const Color(0xFFEDC8D8)
                : AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: onDark ? AppColors.white : AppColors.textDark,
          ),
        ),
      ],
    );
  }
}

class _MetricDivider extends StatelessWidget {
  const _MetricDivider({this.onDark = false});

  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 36,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: onDark
          ? AppColors.white.withValues(alpha: 0.22)
          : AppColors.mistPink.withValues(alpha: 0.95),
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.label,
    required this.date,
    required this.state,
  });

  final String label;
  final int date;
  final int state; // 0 done, 1 today, 2 upcoming

  @override
  Widget build(BuildContext context) {
    late final Color border;
    late final Color fill;
    Widget? child;
    if (state == 0) {
      fill = AppColors.iconHealth;
      border = AppColors.iconHealth;
      child = const Icon(Icons.check_rounded, size: 14, color: AppColors.white);
    } else if (state == 1) {
      fill = Colors.transparent;
      border = AppColors.magenta;
    } else {
      fill = Colors.transparent;
      border = AppColors.mistPink;
    }

    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '$date',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: Border.all(color: border, width: 2),
          ),
          child: child,
        ),
      ],
    );
  }
}

class _SkillBar extends StatelessWidget {
  const _SkillBar({
    required this.label,
    required this.progress,
    required this.color,
  });

  final String label;
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pct = (progress * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ),
            Text(
              '$pct%',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: AppColors.mistPink.withValues(alpha: 0.55),
            color: color,
          ),
        ),
      ],
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  const _ProgressRingPainter(
    this.progress, {
    this.trackColor = AppColors.ringPink,
    this.progressColor = AppColors.magenta,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 7.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawArc(
      rect,
      0,
      6.283185307179586,
      false,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      rect,
      -1.5707963267948966,
      6.283185307179586 * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..color = progressColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}
