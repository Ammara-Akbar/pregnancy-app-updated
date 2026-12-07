import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import 'pregnant_weekly_task_insight.dart';

abstract final class _InsightPeach {
  static const bgTop = Color(0xFFFFE8DC);
  static const bgMid = Color(0xFFFFD2C2);
  static const bgDeep = Color(0xFFF5B8A8);
  static const magenta = Color(0xFFC24D7F);
  static const coral = Color(0xFFE06A45);
  static const ink = Color(0xFF4A2A24);
  static const inkSoft = Color(0xFF6B3A2E);
  static const cream = Color(0xFFFFF9F5);
  static const white = Colors.white;
  static const teal = Color(0xFF2F8F8A);
  static const softBar = Color(0xFFE8A090);
}

/// Friendly weekly task insight — opened from Today's Plan app bar.
class PregnantWeeklyTaskInsightScreen extends StatefulWidget {
  const PregnantWeeklyTaskInsightScreen({
    super.key,
    required this.weeksPregnant,
    this.totalTasks = 6,
    this.initialDays = const [],
  });

  final int weeksPregnant;
  final int totalTasks;
  final List<PregnantTaskDayInsight> initialDays;

  @override
  State<PregnantWeeklyTaskInsightScreen> createState() =>
      _PregnantWeeklyTaskInsightScreenState();
}

class _PregnantWeeklyTaskInsightScreenState
    extends State<PregnantWeeklyTaskInsightScreen> {
  static const _journeyId = 'pregnant';

  bool _loading = true;
  List<PregnantTaskDayInsight> _days = const [];

  @override
  void initState() {
    super.initState();
    if (widget.initialDays.isNotEmpty) {
      _days = widget.initialDays;
      _loading = false;
    }
    _load();
  }

  Future<void> _load() async {
    try {
      final maps = await UserRepository.instance.getDailyTaskWeekHistory(
        journeyId: _journeyId,
        days: 7,
        fallbackTotal: widget.totalTasks,
      );
      if (!mounted) return;
      setState(() {
        _days = maps.map(PregnantTaskDayInsight.fromMap).toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  int get _avgPct {
    if (_days.isEmpty) return 0;
    final avg =
        _days.map((d) => d.percent).fold<double>(0, (a, b) => a + b) /
            _days.length;
    return (avg * 100).round();
  }

  int get _daysActive =>
      _days.where((d) => d.hasData || d.completed > 0).length;

  int get _daysOnTrack => _days.where((d) => d.percent >= 0.7).length;

  int get _totalCompleted =>
      _days.fold<int>(0, (sum, d) => sum + d.completed);

  PregnantTaskDayInsight? get _bestDay {
    final withData = _days.where((d) => d.hasData || d.completed > 0);
    if (withData.isEmpty) return null;
    return withData.reduce((a, b) => a.percent >= b.percent ? a : b);
  }

  PregnantTaskDayInsight? get _gentlestDay {
    final withData = _days.where((d) => d.hasData || d.completed > 0).toList();
    if (withData.length < 2) return null;
    return withData.reduce((a, b) => a.percent <= b.percent ? a : b);
  }

  int get _streak {
    var streak = 0;
    for (final day in _days.reversed) {
      if (day.completed > 0 || (day.hasData && day.percent > 0)) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  String get _trimesterLabel {
    final w = widget.weeksPregnant;
    if (w <= 13) return '1st trimester';
    if (w <= 27) return '2nd trimester';
    return '3rd trimester';
  }

  String get _headline {
    if (_daysActive == 0) return 'Your week starts with one small tick';
    if (_avgPct >= 80) return 'You’re caring for yourself beautifully';
    if (_avgPct >= 50) return 'A steady, gentle rhythm';
    return 'Progress over perfection';
  }

  String get _guide {
    if (_daysActive == 0) {
      return 'This screen shows how your daily plan felt across the last 7 days. '
          'Mark tasks in Today’s Plan when you finish them — vitamins, water, rest, and movement all count.';
    }
    if (_avgPct >= 80) {
      return 'You finished most of your plan this week. That consistency supports energy and baby care. '
          'Keep the same soft pace — rest is part of the plan too.';
    }
    if (_avgPct >= 50) {
      return 'You’re showing up on many days. On busier days, keep water and prenatal vitamins as your anchors — '
          'two wins still make a good pregnancy day.';
    }
    if (_daysActive >= 3) {
      return 'The habit is forming. Choose 2–3 must-dos when you feel tired, and let the rest wait kindly.';
    }
    return 'Tick anything you’ve already done today. The bars grow as you check tasks off — no pressure for a perfect score.';
  }

  List<({String emoji, String title, String body})> get _tips {
    if (_daysActive == 0) {
      return const [
        (
          emoji: '✅',
          title: 'Start with one done thing',
          body: 'Open Today’s Plan and mark a task you already finished — even water counts.',
        ),
        (
          emoji: '🔔',
          title: 'Set a soft reminder',
          body: 'Evening reminders help when mornings feel full of nausea or appointments.',
        ),
        (
          emoji: '📅',
          title: 'Come back tomorrow',
          body: 'This graph updates daily. A few days of marks create a clear, kind picture.',
        ),
      ];
    }
    if (_avgPct >= 70) {
      return const [
        (
          emoji: '💛',
          title: 'Celebrate consistency',
          body: 'You don’t need every bar full. Showing up most days is strong pregnancy care.',
        ),
        (
          emoji: '💧',
          title: 'Keep your anchors',
          body: 'Water and prenatals are easy wins that still matter in every trimester.',
        ),
        (
          emoji: '😴',
          title: 'Protect rest',
          body: 'A lower bar on a rest day can be wise — recovery supports growth too.',
        ),
      ];
    }
    if (widget.weeksPregnant <= 13) {
      return const [
        (
          emoji: '🌿',
          title: 'Be gentle in early weeks',
          body: 'Nausea and fatigue are common. Smaller plans are still real progress.',
        ),
        (
          emoji: '💊',
          title: 'Prioritize prenatals',
          body: 'If you only finish one task some days, make it your prescribed vitamins.',
        ),
        (
          emoji: '🫖',
          title: 'Pair tasks with habits',
          body: 'Mark water with breakfast, or vitamins with your evening routine.',
        ),
      ];
    }
    if (widget.weeksPregnant <= 27) {
      return const [
        (
          emoji: '🚶',
          title: 'Add gentle movement',
          body: 'A short walk or stretch can lift energy — log it when you do it.',
        ),
        (
          emoji: '🥗',
          title: 'Fuel the middle stretch',
          body: 'Pair meals with water and iron-friendly foods when your plan includes them.',
        ),
        (
          emoji: '📝',
          title: 'Notice your pattern',
          body: 'If weekends dip, set one easy weekend task so the streak feels kinder.',
        ),
      ];
    }
    return const [
      (
        emoji: '👜',
        title: 'Third-trimester focus',
        body: 'Choose fewer, clearer tasks — rest, kicks, and appointments matter most now.',
      ),
      (
        emoji: '🦶',
        title: 'Track what your body needs',
        body: 'If movement or swelling changes your day, adjust the plan without guilt.',
      ),
      (
        emoji: '📞',
        title: 'Ask for help',
        body: 'Share this week’s pattern with your partner or clinician if fatigue feels heavy.',
      ),
    ];
  }

  String get _howToRead {
    return 'Each bar is one day. Taller magenta bars mean you finished more of Today’s Plan. '
        'Soft peach bars are partial days. Empty bars mean no tasks were marked yet — not a failure.';
  }

  @override
  Widget build(BuildContext context) {
    final best = _bestDay;
    final gentlest = _gentlestDay;
    final tips = _tips;

    return Scaffold(
      backgroundColor: _InsightPeach.bgTop,
      appBar: AppBar(
        backgroundColor: _InsightPeach.bgTop,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _InsightPeach.ink,
          ),
        ),
        title: const Text(
          'Weekly insight',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 17,
            color: _InsightPeach.ink,
          ),
        ),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: _InsightPeach.magenta),
            )
          : RefreshIndicator(
              color: _InsightPeach.magenta,
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          _InsightPeach.bgMid,
                          _InsightPeach.bgDeep,
                          Color(0xFFE8A090),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: _InsightPeach.coral.withValues(alpha: 0.16),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _InsightPeach.white.withValues(alpha: 0.82),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            'Week ${widget.weeksPregnant} · $_trimesterLabel',
                            style: const TextStyle(
                              color: _InsightPeach.inkSoft,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _headline,
                          style: const TextStyle(
                            color: _InsightPeach.ink,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _guide,
                          style: const TextStyle(
                            color: _InsightPeach.ink,
                            fontSize: 13.5,
                            height: 1.45,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _StatChip(
                          label: 'Week avg',
                          value: '$_avgPct%',
                          icon: Icons.insights_rounded,
                          accent: _InsightPeach.magenta,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StatChip(
                          label: 'Active days',
                          value: '$_daysActive/7',
                          icon: Icons.calendar_today_outlined,
                          accent: _InsightPeach.coral,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _StatChip(
                          label: 'Streak',
                          value: '$_streak',
                          icon: Icons.local_fire_department_outlined,
                          accent: _InsightPeach.teal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _InfoCard(
                    icon: Icons.menu_book_outlined,
                    title: 'How to read this',
                    body: _howToRead,
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                    decoration: BoxDecoration(
                      color: _InsightPeach.cream,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _InsightPeach.bgMid),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Last 7 days',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: _InsightPeach.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _daysOnTrack > 0
                              ? '$_daysOnTrack strong day${_daysOnTrack == 1 ? '' : 's'} (70%+) · $_totalCompleted tasks checked'
                              : 'Bars fill as you finish tasks in Today’s Plan',
                          style: const TextStyle(
                            fontSize: 12.5,
                            height: 1.35,
                            color: _InsightPeach.inkSoft,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 176,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (final day in _days)
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 3.5,
                                    ),
                                    child: _DayBar(day: day),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            _LegendDot(
                              color: _InsightPeach.magenta,
                              label: 'Strong day',
                            ),
                            _LegendDot(
                              color: _InsightPeach.softBar,
                              label: 'Partial',
                            ),
                            _LegendDot(
                              color: _InsightPeach.bgMid,
                              label: 'Not marked',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (best != null) ...[
                    const SizedBox(height: 12),
                    _HighlightCard(
                      emoji: '🏆',
                      title: 'Your strongest day',
                      subtitle:
                          '${best.label} · ${best.completed}/${best.total} tasks · ${(best.percent * 100).round()}%',
                      body:
                          'Use what worked that day — timing, energy, or a simple checklist — on harder days too.',
                      accent: _InsightPeach.magenta,
                    ),
                  ],
                  if (gentlest != null &&
                      best != null &&
                      gentlest.dateKey != best.dateKey) ...[
                    const SizedBox(height: 10),
                    _HighlightCard(
                      emoji: '🤍',
                      title: 'A gentler day',
                      subtitle:
                          '${gentlest.label} · ${gentlest.completed}/${gentlest.total} tasks',
                      body:
                          'Lower bars can mean rest, appointments, or nausea. That still belongs in a healthy week.',
                      accent: _InsightPeach.coral,
                    ),
                  ],
                  const SizedBox(height: 18),
                  const Text(
                    'What helps this week',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: _InsightPeach.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Practical ideas matched to your pregnancy week and this week’s pattern.',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      color: _InsightPeach.inkSoft,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < tips.length; i++) ...[
                    _TipCard(
                      index: i + 1,
                      emoji: tips[i].emoji,
                      title: tips[i].title,
                      body: tips[i].body,
                    ),
                    if (i < tips.length - 1) const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _InsightPeach.cream,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _InsightPeach.bgMid),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.favorite_outline_rounded,
                          size: 18,
                          color: _InsightPeach.magenta,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'This insight is for encouragement, not judgment. Your clinician’s guidance always comes first if symptoms or energy change.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.4,
                              color: _InsightPeach.inkSoft,
                              fontWeight: FontWeight.w500,
                            ),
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

class _DayBar extends StatelessWidget {
  const _DayBar({required this.day});

  final PregnantTaskDayInsight day;

  Color get _barColor {
    if (!day.hasData && day.completed <= 0) return _InsightPeach.bgMid;
    if (day.percent >= 0.7) return _InsightPeach.magenta;
    return _InsightPeach.softBar;
  }

  @override
  Widget build(BuildContext context) {
    final has = day.hasData || day.completed > 0;
    final heightFactor = has ? day.percent.clamp(0.16, 1.0) : 0.1;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(
          has ? '${(day.percent * 100).round()}' : '–',
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: _InsightPeach.inkSoft,
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: FractionallySizedBox(
              heightFactor: heightFactor,
              widthFactor: 1,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                decoration: BoxDecoration(
                  color: _barColor,
                  borderRadius: BorderRadius.circular(11),
                  boxShadow: has
                      ? [
                          BoxShadow(
                            color: _barColor.withValues(alpha: 0.28),
                            blurRadius: 6,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : null,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          day.label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: _InsightPeach.ink,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          has ? '${day.completed}/${day.total}' : '0',
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: _InsightPeach.inkSoft,
          ),
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: _InsightPeach.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _InsightPeach.bgMid),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: _InsightPeach.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: _InsightPeach.inkSoft,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: _InsightPeach.inkSoft,
          ),
        ),
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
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
        color: _InsightPeach.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _InsightPeach.bgMid),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _InsightPeach.magenta.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 18, color: _InsightPeach.magenta),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: _InsightPeach.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: _InsightPeach.inkSoft,
                    fontWeight: FontWeight.w500,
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

class _HighlightCard extends StatelessWidget {
  const _HighlightCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.body,
    required this.accent,
  });

  final String emoji;
  final String title;
  final String subtitle;
  final String body;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _InsightPeach.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: _InsightPeach.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: _InsightPeach.inkSoft,
                    fontWeight: FontWeight.w500,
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

class _TipCard extends StatelessWidget {
  const _TipCard({
    required this.index,
    required this.emoji,
    required this.title,
    required this.body,
  });

  final int index;
  final String emoji;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _InsightPeach.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _InsightPeach.bgMid),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _InsightPeach.magenta.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              '$index',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: _InsightPeach.magenta,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$emoji  $title',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: _InsightPeach.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: _InsightPeach.inkSoft,
                    fontWeight: FontWeight.w500,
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
