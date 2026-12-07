import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Historical sleep trends — day / week / month insights.
class BrideSleepInsightsScreen extends StatefulWidget {
  const BrideSleepInsightsScreen({super.key});

  @override
  State<BrideSleepInsightsScreen> createState() =>
      _BrideSleepInsightsScreenState();
}

class _BrideSleepInsightsScreenState extends State<BrideSleepInsightsScreen> {
  static const _bg = Color(0xFFFFF5F7);

  int _tab = 1; // Week
  int _weekOffset = 0;

  static const _tabs = ['Day', 'Week', 'Month'];

  static const _weekHours = [6.5, 7.8, 7.2, 8.1, 6.9, 8.4, 7.5];
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  String get _rangeLabel {
    final now = DateTime.now().add(Duration(days: _weekOffset * 7));
    final start = now.subtract(Duration(days: now.weekday - 1));
    final end = start.add(const Duration(days: 6));
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    if (start.month == end.month) {
      return '${start.day} - ${end.day} ${months[start.month - 1]} ${start.year}';
    }
    return '${start.day} ${months[start.month - 1]} - ${end.day} ${months[end.month - 1]} ${end.year}';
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
          'Sleep Insights',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          Row(
            children: List.generate(_tabs.length, (i) {
              final selected = _tab == i;
              return Expanded(
                child: InkWell(
                  onTap: () => setState(() => _tab = i),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Text(
                          _tabs[i],
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight:
                                selected ? FontWeight.w800 : FontWeight.w500,
                            color: selected
                                ? AppColors.magenta
                                : AppColors.textMuted,
                            fontSize: 14.5,
                          ),
                        ),
                      ),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 3,
                        margin: const EdgeInsets.symmetric(horizontal: 28),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.magenta
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              IconButton(
                onPressed: () => setState(() => _weekOffset--),
                icon: const Icon(Icons.chevron_left_rounded),
                color: AppColors.skipGrey,
              ),
              Expanded(
                child: Text(
                  _rangeLabel,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _weekOffset++),
                icon: const Icon(Icons.chevron_right_rounded),
                color: AppColors.skipGrey,
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Row(
            children: [
              Expanded(
                child: _StatMiniCard(label: 'Avg Sleep', value: '7h 15m'),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _StatMiniCard(label: 'Best Score', value: '88'),
              ),
              SizedBox(width: 10),
              Expanded(
                child: _StatMiniCard(label: 'Avg Bedtime', value: '11:20 PM'),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'Sleep Duration',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.mistPink),
              boxShadow: [
                BoxShadow(
                  color: AppColors.magenta.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                SizedBox(
                  height: 180,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(
                        width: 28,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _AxisLabel('10h'),
                            _AxisLabel('8h'),
                            _AxisLabel('6h'),
                            _AxisLabel('4h'),
                            _AxisLabel('2h'),
                            _AxisLabel('0h'),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: CustomPaint(
                          painter: _DurationChartPainter(
                            hours: _weekHours,
                            maxHours: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const SizedBox(width: 34),
                    for (final d in _days)
                      Expanded(
                        child: Text(
                          d,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Tips for Better Sleep',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          const _TipCard(
            icon: Icons.phonelink_erase_rounded,
            title: 'Avoid screens before bed',
            body: 'Try to avoid phone and TV 1 hour before sleeping.',
          ),
          const SizedBox(height: 10),
          const _TipCard(
            icon: Icons.local_cafe_outlined,
            title: 'Skip late caffeine',
            body: 'Avoid tea or coffee after 4 PM for deeper bridal rest.',
          ),
          const SizedBox(height: 10),
          const _TipCard(
            icon: Icons.nightlight_round,
            title: 'Keep a wind-down ritual',
            body: 'Dim lights, stretch gently, and keep a consistent bedtime.',
          ),
        ],
      ),
    );
  }
}

class _StatMiniCard extends StatelessWidget {
  const _StatMiniCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.mistPink),
        boxShadow: [
          BoxShadow(
            color: AppColors.magenta.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.magenta,
            ),
          ),
        ],
      ),
    );
  }
}

class _AxisLabel extends StatelessWidget {
  const _AxisLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        color: AppColors.skipGrey,
      ),
    );
  }
}

class _DurationChartPainter extends CustomPainter {
  _DurationChartPainter({required this.hours, required this.maxHours});

  final List<double> hours;
  final double maxHours;

  @override
  void paint(Canvas canvas, Size size) {
    // grid lines
    final gridPaint = Paint()
      ..color = AppColors.mistPink.withValues(alpha: 0.7)
      ..strokeWidth = 1;
    for (var i = 0; i <= 5; i++) {
      final y = size.height * i / 5;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final gap = 10.0;
    final barWidth = (size.width - gap * (hours.length - 1)) / hours.length;
    for (var i = 0; i < hours.length; i++) {
      final h = size.height * (hours[i] / maxHours).clamp(0.0, 1.0);
      final x = i * (barWidth + gap);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, size.height - h, barWidth, h),
        const Radius.circular(8),
      );
      final paint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.magentaBright, AppColors.magenta],
        ).createShader(Rect.fromLTWH(x, size.height - h, barWidth, h));
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DurationChartPainter oldDelegate) =>
      oldDelegate.hours != hours;
}

class _TipCard extends StatelessWidget {
  const _TipCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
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
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.magenta.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.magenta, size: 22),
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
                    fontSize: 14,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.skipGrey,
          ),
        ],
      ),
    );
  }
}
