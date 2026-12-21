import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

/// Feeding Insights — Day / Week / Month summary from logged feeds.
class NewMotherFeedingInsightsScreen extends StatefulWidget {
  const NewMotherFeedingInsightsScreen({super.key, this.babyName = 'Baby'});

  final String babyName;

  @override
  State<NewMotherFeedingInsightsScreen> createState() =>
      _NewMotherFeedingInsightsScreenState();
}

enum _Range { day, week, month }

class _NewMotherFeedingInsightsScreenState
    extends State<NewMotherFeedingInsightsScreen> {
  static const _journeyId = 'new_mother';

  bool _loading = true;
  _Range _range = _Range.day;
  List<Map<String, dynamic>> _entries = const [];

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await UserRepository.instance.getFeedingLogs(
        journeyId: _journeyId,
      );
      final list = ((data['entries'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (!mounted) return;
      setState(() {
        _entries = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  DateTime get _now => DateTime.now();

  DateTime get _rangeStart {
    final n = _now;
    final today = DateTime(n.year, n.month, n.day);
    return switch (_range) {
      _Range.day => today,
      _Range.week => today.subtract(const Duration(days: 6)),
      _Range.month => today.subtract(const Duration(days: 29)),
    };
  }

  List<Map<String, dynamic>> get _filtered {
    final startMs = _rangeStart.millisecondsSinceEpoch;
    final end = DateTime(
      _now.year,
      _now.month,
      _now.day,
    ).add(const Duration(days: 1));
    final endMs = end.millisecondsSinceEpoch;
    return [
      for (final e in _entries)
        if (((e['dateMs'] as num?)?.toInt() ?? 0) >= startMs &&
            ((e['dateMs'] as num?)?.toInt() ?? 0) < endMs)
          e,
    ];
  }

  int _feedMinutes(Map<String, dynamic> e) {
    final left = (e['leftMin'] as num?)?.toInt() ?? 0;
    final right = (e['rightMin'] as num?)?.toInt() ?? 0;
    final mins = (e['durationMin'] as num?)?.toInt() ?? 0;
    if (left > 0 || right > 0) return left + right;
    return mins;
  }

  int _amountMl(Map<String, dynamic> e) =>
      (e['amountMl'] as num?)?.toInt() ?? 0;

  String get _dateLabel {
    final n = _now;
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
    final day = '${n.day} ${months[n.month - 1]}';
    return switch (_range) {
      _Range.day => 'Today, $day',
      _Range.week => 'Last 7 days',
      _Range.month => 'Last 30 days',
    };
  }

  String get _patternText {
    final list = [..._filtered]
      ..sort((a, b) {
        final aMs = (a['dateMs'] as num?)?.toInt() ?? 0;
        final bMs = (b['dateMs'] as num?)?.toInt() ?? 0;
        return aMs.compareTo(bMs);
      });
    if (list.length < 2) {
      return 'Log a few more feeds to see ${widget.babyName}’s usual pattern.';
    }
    final gaps = <double>[];
    for (var i = 1; i < list.length; i++) {
      final prev = (list[i - 1]['dateMs'] as num?)?.toInt() ?? 0;
      final cur = (list[i]['dateMs'] as num?)?.toInt() ?? 0;
      if (cur > prev) {
        gaps.add((cur - prev) / (1000 * 60 * 60));
      }
    }
    if (gaps.isEmpty) {
      return 'Your baby usually feeds every 2–3 hours.';
    }
    gaps.sort();
    final mid = gaps[gaps.length ~/ 2];
    if (mid < 1.5) {
      return 'Your baby often feeds about every 1–2 hours.';
    }
    if (mid < 2.5) {
      return 'Your baby usually feeds every 2–3 hours.';
    }
    if (mid < 4) {
      return 'Your baby usually feeds every 3–4 hours.';
    }
    return 'Feeds look more spaced out — often every ${mid.round()} hours.';
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    var breastCount = 0;
    var formulaCount = 0;
    var breastMin = 0;
    var formulaMl = 0;
    var totalMin = 0;

    for (final e in list) {
      final type = e['type']?.toString() ?? 'breast';
      final mins = _feedMinutes(e);
      final ml = _amountMl(e);
      totalMin += mins;
      if (type == 'breast') {
        breastCount++;
        breastMin += mins;
      } else if (type == 'formula' || type == 'expressed') {
        formulaCount++;
        formulaMl += ml;
      } else if (type == 'solid' || type == 'other') {
        // count toward total feeds only
      }
    }

    final totalFeeds = list.length;
    final breastShare = totalFeeds <= 0
        ? 0.0
        : (breastCount / totalFeeds).clamp(0.0, 1.0);
    final formulaShare = totalFeeds <= 0
        ? 0.0
        : (formulaCount / totalFeeds).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
              child: SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Text(
                      'Feeding Insights',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.magenta,
                      ),
                    )
                  : RefreshIndicator(
                      color: AppColors.magenta,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          _RangeToggle(
                            selected: _range,
                            onChanged: (r) => setState(() => _range = r),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            _dateLabel,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _StatCard(
                                  value: '$totalFeeds',
                                  label: 'Feeds',
                                  valueColor: AppColors.magenta,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _StatCard(
                                  value: '$totalMin min',
                                  label: 'Total Time',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _StatCard(
                                  value: '$formulaMl ml',
                                  label: 'Formula',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppColors.ringPink),
                            ),
                            child: Column(
                              children: [
                                _ProgressRow(
                                  title: 'Breastmilk',
                                  detail: '$breastCount feeds ($breastMin min)',
                                  progress: breastShare,
                                ),
                                const SizedBox(height: 16),
                                _ProgressRow(
                                  title: 'Formula',
                                  detail: '$formulaCount feeds ($formulaMl ml)',
                                  progress: formulaShare,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppColors.ringPink),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Feeding Pattern',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: AppColors.blush,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.schedule_rounded,
                                        color: AppColors.magenta,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        _patternText,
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
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RangeToggle extends StatelessWidget {
  const _RangeToggle({required this.selected, required this.onChanged});

  final _Range selected;
  final ValueChanged<_Range> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget chip(_Range range, String label) {
      final on = selected == range;
      return Expanded(
        child: Material(
          color: on ? AppColors.magenta : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            onTap: () => onChanged(range),
            borderRadius: BorderRadius.circular(22),
            child: Container(
              height: 40,
              alignment: Alignment.center,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: on ? Colors.white : AppColors.textDark,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.ringPink),
      ),
      child: Row(
        children: [
          chip(_Range.day, 'Day'),
          chip(_Range.week, 'Week'),
          chip(_Range.month, 'Month'),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
    this.valueColor = AppColors.textDark,
  });

  final String value;
  final String label;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.ringPink),
      ),
      child: Column(
        children: [
          Text(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({
    required this.title,
    required this.detail,
    required this.progress,
  });

  final String title;
  final String detail;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const Spacer(),
            Text(
              detail,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress <= 0 ? 0.04 : progress,
            minHeight: 10,
            backgroundColor: AppColors.mistPink,
            color: AppColors.magenta,
          ),
        ),
      ],
    );
  }
}
