import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class _TimelinePeriod {
  const _TimelinePeriod({
    required this.tabLabel,
    required this.periodLabel,
    required this.title,
    required this.items,
    required this.tip,
  });

  final String tabLabel;
  final String periodLabel;
  final String title;
  final List<_TimelineItem> items;
  final String tip;
}

class _TimelineItem {
  const _TimelineItem({
    required this.label,
    required this.icon,
    required this.bg,
    required this.fg,
  });

  final String label;
  final IconData icon;
  final Color bg;
  final Color fg;
}

/// Recovery timeline detail — what to expect by period.
class MiscarriageRecoveryTimelineScreen extends StatefulWidget {
  const MiscarriageRecoveryTimelineScreen({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MiscarriageRecoveryTimelineScreen> createState() =>
      _MiscarriageRecoveryTimelineScreenState();
}

class _MiscarriageRecoveryTimelineScreenState
    extends State<MiscarriageRecoveryTimelineScreen> {
  late int _index;

  static const _periods = [
    _TimelinePeriod(
      tabLabel: 'Week 1-2',
      periodLabel: 'Week 1 - 2',
      title: 'Rest & Care',
      tip: "It's okay to take time. Your body is healing.",
      items: [
        _TimelineItem(
          label: 'Rest as much as possible',
          icon: Icons.fitness_center_rounded,
          bg: Color(0xFFE8DFF0),
          fg: AppColors.iconFamily,
        ),
        _TimelineItem(
          label: 'Manage bleeding & cramps',
          icon: Icons.favorite_rounded,
          bg: Color(0xFFEDE4F5),
          fg: AppColors.iconBaby,
        ),
        _TimelineItem(
          label: 'Take prescribed medicines',
          icon: Icons.medication_rounded,
          bg: Color(0xFFF8E4D8),
          fg: AppColors.iconMedicine,
        ),
        _TimelineItem(
          label: 'Eat nutritious & easy meals',
          icon: Icons.restaurant_rounded,
          bg: Color(0xFFDCEFE6),
          fg: AppColors.iconHealth,
        ),
        _TimelineItem(
          label: 'Stay hydrated',
          icon: Icons.local_drink_rounded,
          bg: Color(0xFFDCEAF5),
          fg: Color(0xFF5B8FB8),
        ),
        _TimelineItem(
          label: 'Avoid heavy lifting & exercise',
          icon: Icons.do_not_disturb_on_rounded,
          bg: Color(0xFFFCE4EC),
          fg: AppColors.magenta,
        ),
      ],
    ),
    _TimelinePeriod(
      tabLabel: 'Week 3-4',
      periodLabel: 'Week 3 - 4',
      title: 'Physical Healing',
      tip: 'Gentle movement and good food help your body recover.',
      items: [
        _TimelineItem(
          label: 'Start light daily walks',
          icon: Icons.directions_walk_rounded,
          bg: Color(0xFFDCEFE6),
          fg: AppColors.iconHealth,
        ),
        _TimelineItem(
          label: 'Eat protein-rich meals',
          icon: Icons.restaurant_rounded,
          bg: Color(0xFFF8E4D8),
          fg: AppColors.iconMedicine,
        ),
        _TimelineItem(
          label: 'Keep drinking plenty of water',
          icon: Icons.local_drink_rounded,
          bg: Color(0xFFDCEAF5),
          fg: Color(0xFF5B8FB8),
        ),
        _TimelineItem(
          label: 'Track bleeding changes',
          icon: Icons.favorite_rounded,
          bg: Color(0xFFFCE4EC),
          fg: AppColors.magenta,
        ),
        _TimelineItem(
          label: 'Prioritize quality sleep',
          icon: Icons.bedtime_rounded,
          bg: Color(0xFFE8DFF0),
          fg: AppColors.iconFamily,
        ),
        _TimelineItem(
          label: 'Avoid intense workouts still',
          icon: Icons.do_not_disturb_on_rounded,
          bg: Color(0xFFEDE4F5),
          fg: AppColors.iconBaby,
        ),
      ],
    ),
    _TimelinePeriod(
      tabLabel: 'Month 2-3',
      periodLabel: 'Month 2 - 3',
      title: 'Emotional Healing',
      tip: 'Your feelings are valid. Healing includes the heart too.',
      items: [
        _TimelineItem(
          label: 'Check in with your emotions daily',
          icon: Icons.favorite_border_rounded,
          bg: Color(0xFFFCE4EC),
          fg: AppColors.magenta,
        ),
        _TimelineItem(
          label: 'Talk to someone you trust',
          icon: Icons.chat_bubble_outline_rounded,
          bg: Color(0xFFE8DFF0),
          fg: AppColors.iconFamily,
        ),
        _TimelineItem(
          label: 'Try gentle breathing or journaling',
          icon: Icons.spa_rounded,
          bg: Color(0xFFDCEFE6),
          fg: AppColors.iconHealth,
        ),
        _TimelineItem(
          label: 'Rest when grief feels heavy',
          icon: Icons.bedtime_rounded,
          bg: Color(0xFFEDE4F5),
          fg: AppColors.iconBaby,
        ),
        _TimelineItem(
          label: 'Join a supportive community',
          icon: Icons.groups_rounded,
          bg: Color(0xFFDCEAF5),
          fg: Color(0xFF5B8FB8),
        ),
        _TimelineItem(
          label: 'Seek counseling if you need it',
          icon: Icons.psychology_rounded,
          bg: Color(0xFFF8E4D8),
          fg: AppColors.iconMedicine,
        ),
      ],
    ),
    _TimelinePeriod(
      tabLabel: 'Month 4-6',
      periodLabel: 'Month 4 - 6',
      title: 'Strength & Growth',
      tip: 'Rebuild at your pace. Confidence returns with care.',
      items: [
        _TimelineItem(
          label: 'Rebuild strength gradually',
          icon: Icons.fitness_center_rounded,
          bg: Color(0xFFE8DFF0),
          fg: AppColors.iconFamily,
        ),
        _TimelineItem(
          label: 'Focus on balanced nutrition',
          icon: Icons.restaurant_rounded,
          bg: Color(0xFFDCEFE6),
          fg: AppColors.iconHealth,
        ),
        _TimelineItem(
          label: 'Celebrate small progress',
          icon: Icons.emoji_events_rounded,
          bg: Color(0xFFF8E4D8),
          fg: AppColors.iconMedicine,
        ),
        _TimelineItem(
          label: 'Keep emotional check-ins',
          icon: Icons.favorite_rounded,
          bg: Color(0xFFFCE4EC),
          fg: AppColors.magenta,
        ),
        _TimelineItem(
          label: 'Resume light exercise if cleared',
          icon: Icons.directions_walk_rounded,
          bg: Color(0xFFEDE4F5),
          fg: AppColors.iconBaby,
        ),
        _TimelineItem(
          label: 'Talk with your doctor as needed',
          icon: Icons.medical_services_rounded,
          bg: Color(0xFFDCEAF5),
          fg: Color(0xFF5B8FB8),
        ),
      ],
    ),
    _TimelinePeriod(
      tabLabel: 'Future',
      periodLabel: "When You're Ready",
      title: 'Future Planning',
      tip: 'There is no rush. Your future unfolds when you feel ready.',
      items: [
        _TimelineItem(
          label: 'Discuss timing with your doctor',
          icon: Icons.medical_services_rounded,
          bg: Color(0xFFDCEAF5),
          fg: Color(0xFF5B8FB8),
        ),
        _TimelineItem(
          label: 'Start prenatal vitamins if advised',
          icon: Icons.medication_rounded,
          bg: Color(0xFFF8E4D8),
          fg: AppColors.iconMedicine,
        ),
        _TimelineItem(
          label: 'Track your cycle gently',
          icon: Icons.calendar_month_rounded,
          bg: Color(0xFFE8DFF0),
          fg: AppColors.iconFamily,
        ),
        _TimelineItem(
          label: 'Focus on overall wellness',
          icon: Icons.spa_rounded,
          bg: Color(0xFFDCEFE6),
          fg: AppColors.iconHealth,
        ),
        _TimelineItem(
          label: 'Talk openly with your partner',
          icon: Icons.favorite_rounded,
          bg: Color(0xFFFCE4EC),
          fg: AppColors.magenta,
        ),
        _TimelineItem(
          label: 'Plan only when you feel ready',
          icon: Icons.child_care_rounded,
          bg: Color(0xFFEDE4F5),
          fg: AppColors.iconBaby,
        ),
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, _periods.length - 1);
  }

  @override
  Widget build(BuildContext context) {
    final period = _periods[_index];

    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                    color: AppColors.textDark,
                  ),
                  const Expanded(
                    child: Column(
                      children: [
                        Text(
                          'Recovery Timeline',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Know what to expect',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _periods.length,
                separatorBuilder: (_, index) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final selected = i == _index;
                  return GestureDetector(
                    onTap: () => setState(() => _index = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? AppColors.magenta : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _periods[i].tabLabel,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: selected ? AppColors.white : AppColors.textDark,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.magenta.withValues(alpha: 0.06),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppColors.blush,
                                AppColors.softPink,
                              ],
                            ),
                          ),
                          child: Stack(
                            children: [
                              Positioned(
                                right: -4,
                                top: -6,
                                child: Icon(
                                  Icons.eco_rounded,
                                  size: 64,
                                  color: AppColors.magenta.withValues(alpha: 0.12),
                                ),
                              ),
                              Positioned(
                                right: 28,
                                bottom: -8,
                                child: Icon(
                                  Icons.local_florist_rounded,
                                  size: 36,
                                  color: AppColors.magenta.withValues(alpha: 0.1),
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    period.periodLabel,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    period.title,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                          child: Column(
                            children: [
                              for (var i = 0; i < period.items.length; i++) ...[
                                if (i > 0) const SizedBox(height: 12),
                                _CareRow(item: period.items[i]),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  _TipCard(tip: period.tip),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CareRow extends StatelessWidget {
  const _CareRow({required this.item});

  final _TimelineItem item;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: item.bg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(item.icon, color: item.fg, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            item.label,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ),
      ],
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.tip});

  final String tip;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 14, 8, 14),
      decoration: BoxDecoration(
        color: AppColors.blush,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tip',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.burgundy,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  tip,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: AppColors.burgundyDeep,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Image.asset(
            'assets/images/miscarriage_timeline_tip.png',
            width: 92,
            height: 88,
            fit: BoxFit.contain,
            errorBuilder: (_, error, stack) => SizedBox(
              width: 72,
              height: 72,
              child: Icon(
                Icons.self_improvement_rounded,
                color: AppColors.magenta.withValues(alpha: 0.7),
                size: 40,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
