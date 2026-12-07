import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

class PregnantHydrationInsightsScreen extends StatefulWidget {
  const PregnantHydrationInsightsScreen({
    super.key,
    this.journeyId,
  });

  final String? journeyId;

  @override
  State<PregnantHydrationInsightsScreen> createState() =>
      _PregnantHydrationInsightsScreenState();
}

class _PregnantHydrationInsightsScreenState
    extends State<PregnantHydrationInsightsScreen> {
  static const _tabs = ['Day', 'Week', 'Month'];
  static const _dayShort = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _dayFull = {
    'Mon': 'Monday',
    'Tue': 'Tuesday',
    'Wed': 'Wednesday',
    'Thu': 'Thursday',
    'Fri': 'Friday',
    'Sat': 'Saturday',
    'Sun': 'Sunday',
  };
  static const _months = [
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

  bool _loading = true;
  int _range = 1; // 0 Day, 1 Week, 2 Month
  int _offset = 0; // 0 = current period; negative = past

  int _goalGlasses = 8;
  int _remindersPerDay = 0;
  Map<String, int> _glassesByDate = {};

  String get _journeyId =>
      widget.journeyId ??
      UserPreferences.instance.journeyId ??
      'bride';

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  /// Inclusive start/end for the selected period.
  (DateTime, DateTime) get _periodBounds {
    final today = _today;
    if (_range == 0) {
      final day = today.add(Duration(days: _offset));
      return (day, day);
    }
    if (_range == 1) {
      final anchor = today.add(Duration(days: _offset * 7));
      final monday = anchor.subtract(Duration(days: anchor.weekday - 1));
      final sunday = monday.add(const Duration(days: 6));
      return (monday, sunday);
    }
    final monthAnchor = DateTime(today.year, today.month + _offset, 1);
    final start = monthAnchor;
    final end = DateTime(monthAnchor.year, monthAnchor.month + 1, 0);
    return (start, end);
  }

  List<_DayBar> get _bars {
    final (start, end) = _periodBounds;
    final goal = _goalGlasses;
    final bars = <_DayBar>[];
    for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1))) {
      final key = UserRepository.dailyTaskDateKey(d);
      final label = _range == 2
          ? '${d.day}'
          : _dayShort[d.weekday - 1];
      bars.add(
        _DayBar(
          dateKey: key,
          label: label,
          fullLabel: _dayFull[_dayShort[d.weekday - 1]] ?? label,
          drunk: _glassesByDate[key] ?? 0,
          goal: goal,
          date: d,
        ),
      );
    }
    return bars;
  }

  int get _totalDrunk => _bars.fold(0, (sum, day) => sum + day.drunk);

  int get _totalGoal => _bars.fold(0, (sum, day) => sum + day.goal);

  double get _pct =>
      _totalGoal == 0 ? 0 : (_totalDrunk / _totalGoal).clamp(0.0, 1.0);

  int get _daysLogged => _bars.where((b) => b.drunk > 0).length;

  int get _daysMetGoal =>
      _bars.where((b) => b.drunk >= b.goal && b.goal > 0).length;

  String get _rangeLabel {
    final (start, end) = _periodBounds;
    if (_range == 0) {
      return '${_months[start.month - 1]} ${start.day}, ${start.year}';
    }
    if (start.year == end.year && start.month == end.month) {
      return '${start.day} - ${end.day} ${_months[start.month - 1]} ${start.year}';
    }
    if (start.year == end.year) {
      return '${start.day} ${_months[start.month - 1]} - ${end.day} ${_months[end.month - 1]} ${start.year}';
    }
    return '${start.day} ${_months[start.month - 1]} ${start.year} - ${end.day} ${_months[end.month - 1]} ${end.year}';
  }

  String get _summaryTitle {
    return switch (_range) {
      0 => 'Daily Summary',
      2 => 'Monthly Summary',
      _ => 'Weekly Summary',
    };
  }

  String get _summaryBody {
    if (_totalDrunk == 0) {
      return 'No water logged in this period yet. Open Water Tracker to start.';
    }
    final pct = (_pct * 100).round();
    if (_range == 0) {
      if (_totalDrunk >= _goalGlasses) {
        return 'Goal met today — nice work staying hydrated.';
      }
      return 'You logged $_totalDrunk of $_goalGlasses glasses ($pct% of goal).';
    }
    if (_daysMetGoal > 0) {
      return 'You met your goal on $_daysMetGoal day${_daysMetGoal == 1 ? '' : 's'} and hit $pct% of total glasses.';
    }
    return 'You logged $_totalDrunk of $_totalGoal glasses ($pct%). Keep building the habit.';
  }

  String get _tipBody {
    if (_totalDrunk == 0) {
      return 'Log a glass after each meal — consistency beats catching up at night.';
    }
    if (_pct >= 0.9) {
      return 'Excellent consistency! Keep your reminder window and glass size as they are.';
    }
    if (_daysLogged > 0 && _pct < 0.5) {
      return 'Try pairing water with existing habits — morning vitamins, lunch, and afternoon walk.';
    }
    return 'Consistency is the key! Keep hydrating and stay healthy.';
  }

  _DayBar? get _bestDay {
    final logged = _bars.where((b) => b.drunk > 0).toList();
    if (logged.isEmpty) return null;
    return logged.reduce((a, b) => a.drunk >= b.drunk ? a : b);
  }

  bool get _canGoForward => _offset < 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final settings = await UserRepository.instance.getWaterSettings(
        journeyId: _journeyId,
      );
      final goal = (settings['goalGlasses'] as num?)?.toInt() ?? 8;
      final reminders = _remindersFromSettings(settings);

      // Load enough history for month navigation (current + past months).
      final history = await UserRepository.instance.getWaterIntakeHistory(
        journeyId: _journeyId,
        days: 120,
      );

      if (!mounted) return;
      setState(() {
        _goalGlasses = goal;
        _remindersPerDay = reminders;
        _glassesByDate = {
          for (final row in history)
            row['date'].toString():
                (row['glasses'] as num?)?.toInt() ?? 0,
        };
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  int _remindersFromSettings(Map<String, dynamic> settings) {
    if (settings['remindersEnabled'] == false) return 0;
    final startH = (settings['startHour'] as num?)?.toInt() ?? 8;
    final startM = (settings['startMinute'] as num?)?.toInt() ?? 0;
    final endH = (settings['endHour'] as num?)?.toInt() ?? 22;
    final endM = (settings['endMinute'] as num?)?.toInt() ?? 0;
    final frequency = settings['frequency']?.toString() ?? '1 Hour';
    final interval = switch (frequency) {
      '30 Minutes' => 30,
      '2 Hours' => 120,
      '3 Hours' => 180,
      _ => 60,
    };
    final start = startH * 60 + startM;
    var end = endH * 60 + endM;
    if (end <= start) end += 24 * 60;
    if (interval <= 0) return 0;
    return ((end - start) ~/ interval) + 1;
  }

  Future<void> _pickDate() async {
    final (start, _) = _periodBounds;
    final picked = await showDatePicker(
      context: context,
      initialDate: start.isAfter(_today) ? _today : start,
      firstDate: _today.subtract(const Duration(days: 365)),
      lastDate: _today,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.magenta,
              onPrimary: AppColors.white,
              surface: AppColors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;

    final day = DateTime(picked.year, picked.month, picked.day);
    setState(() {
      if (_range == 0) {
        _offset = day.difference(_today).inDays;
      } else if (_range == 1) {
        final thisMonday = _today.subtract(Duration(days: _today.weekday - 1));
        final pickedMonday = day.subtract(Duration(days: day.weekday - 1));
        _offset = pickedMonday.difference(thisMonday).inDays ~/ 7;
      } else {
        _offset = (day.year - _today.year) * 12 + (day.month - _today.month);
      }
      if (_offset > 0) _offset = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bars = _bars;
    final best = _bestDay;
    final maxBar = bars.isEmpty
        ? 1
        : bars.map((b) => b.goal > 0 ? b.goal : 1).reduce((a, b) => a > b ? a : b);
    final chartBars = _range == 2 && bars.length > 16
        ? bars.where((b) => b.date.day % 2 == 1 || b.date.day == bars.last.date.day).toList()
        : bars;

    return Scaffold(
      backgroundColor: AppColors.softPink,
      appBar: AppBar(
        backgroundColor: AppColors.softPink,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        centerTitle: true,
        title: const Text(
          'Hydration Insights',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: _loading ? null : _pickDate,
            icon: const Icon(Icons.calendar_today_outlined, size: 20),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.magenta),
            )
          : SafeArea(
              top: false,
              child: RefreshIndicator(
                color: AppColors.magenta,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: AppColors.mistPink),
                      ),
                      child: Row(
                        children: [
                          for (var i = 0; i < _tabs.length; i++)
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(() {
                                  _range = i;
                                  _offset = 0;
                                }),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 11),
                                  decoration: BoxDecoration(
                                    color: _range == i
                                        ? AppColors.magenta
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                  child: Text(
                                    _tabs[i],
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: _range == i
                                          ? AppColors.white
                                          : AppColors.textMuted,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          onPressed: () => setState(() => _offset -= 1),
                          icon: const Icon(
                            Icons.chevron_left_rounded,
                            color: AppColors.textDark,
                          ),
                        ),
                        Flexible(
                          child: Text(
                            _rangeLabel,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _canGoForward
                              ? () => setState(() => _offset += 1)
                              : null,
                          icon: Icon(
                            Icons.chevron_right_rounded,
                            color: _canGoForward
                                ? AppColors.textDark
                                : AppColors.skipGrey,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 18, 14, 18),
                      decoration: BoxDecoration(
                        color: AppColors.blush,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.mistPink.withValues(alpha: 0.8),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _summaryTitle,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.water_drop_rounded,
                                      color: AppColors.magenta,
                                      size: 22,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '$_totalDrunk',
                                            style: const TextStyle(
                                              fontSize: 34,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.textDark,
                                              height: 1,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            'of $_totalGoal Glasses',
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textDark,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _summaryBody,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    height: 1.4,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 92,
                            height: 92,
                            child: CustomPaint(
                              painter: _InsightRingPainter(progress: _pct),
                              child: Center(
                                child: Text(
                                  '${(_pct * 100).round()}%',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'Daily Breakdown',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    if (_range == 0) ...[
                      const SizedBox(height: 6),
                      const Text(
                        'Glasses logged for this day from Water Tracker.',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColors.mistPink.withValues(alpha: 0.7),
                        ),
                      ),
                      child: bars.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Text(
                                'No data for this period.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: AppColors.textMuted),
                              ),
                            )
                          : SizedBox(
                              height: 150,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  for (final day in chartBars)
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 2,
                                        ),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.end,
                                          children: [
                                            Text(
                                              '${day.drunk}',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textMuted,
                                              ),
                                            ),
                                            const SizedBox(height: 6),
                                            Container(
                                              height: 90 *
                                                  (day.drunk <= 0
                                                          ? 0.12
                                                          : (day.drunk /
                                                                  maxBar)
                                                              .clamp(0.15, 1.0)),
                                              decoration: BoxDecoration(
                                                color: day.drunk >= day.goal &&
                                                        day.drunk > 0
                                                    ? AppColors.magenta
                                                    : day.drunk > 0
                                                        ? const Color(
                                                            0xFFC9B6F0)
                                                        : AppColors.mistPink,
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              day.label,
                                              style: const TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textDark,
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
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _StatCard(
                            icon: Icons.emoji_events_rounded,
                            iconColor: const Color(0xFFE0A800),
                            iconBg: const Color(0xFFFFF0D6),
                            title: 'Best Day',
                            value: best == null
                                ? '—'
                                : (_range == 2
                                    ? '${_months[best.date.month - 1]} ${best.date.day}'
                                    : best.fullLabel),
                            subtitle: best == null
                                ? 'No logs yet'
                                : '${best.drunk} glasses',
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatCard(
                            icon: Icons.notifications_none_rounded,
                            iconColor: AppColors.iconFamily,
                            iconBg: const Color(0xFFEDE6F8),
                            title: 'Reminders',
                            value: _remindersPerDay == 0
                                ? 'Off'
                                : '$_remindersPerDay / day',
                            subtitle: _remindersPerDay == 0
                                ? 'Turn on in settings'
                                : 'from your schedule',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
                      decoration: BoxDecoration(
                        color: AppColors.blush,
                        borderRadius: BorderRadius.circular(18),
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
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _tipBody,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    height: 1.4,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Image.asset(
                            'assets/images/water_tracker_woman.png',
                            width: 88,
                            height: 88,
                            fit: BoxFit.contain,
                            errorBuilder: (_, error, stack) => const Icon(
                              Icons.local_drink_rounded,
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

class _DayBar {
  const _DayBar({
    required this.dateKey,
    required this.label,
    required this.fullLabel,
    required this.drunk,
    required this.goal,
    required this.date,
  });

  final String dateKey;
  final String label;
  final String fullLabel;
  final int drunk;
  final int goal;
  final DateTime date;
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.value,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.mistPink.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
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

class _InsightRingPainter extends CustomPainter {
  const _InsightRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 10.0;
    final rect = Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);

    final track = Paint()
      ..color = AppColors.mistPink
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 6.283185307179586, false, track);

    final sweep = 6.283185307179586 * progress.clamp(0.0, 1.0);
    final shader = SweepGradient(
      startAngle: -1.5707963267948966,
      endAngle: -1.5707963267948966 + sweep,
      colors: const [AppColors.magentaBright, AppColors.magenta],
    ).createShader(rect);

    final fill = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, -1.5707963267948966, sweep, false, fill);
  }

  @override
  bool shouldRepaint(covariant _InsightRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
