import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/models/app_user_profile.dart';
import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/doctor_share.dart';

/// Baby Sleep Tracker — summary, donut chart, sleep log (Firebase-backed).
class NewMotherBabySleepTrackerScreen extends StatefulWidget {
  const NewMotherBabySleepTrackerScreen({
    super.key,
    this.babyName = 'Baby',
  });

  final String babyName;

  @override
  State<NewMotherBabySleepTrackerScreen> createState() =>
      _NewMotherBabySleepTrackerScreenState();
}

class _NewMotherBabySleepTrackerScreenState
    extends State<NewMotherBabySleepTrackerScreen> {
  static const _journeyId = 'new_mother';
  static const _babyDailyTool = 'baby_daily';

  static const _night = Color(0xFF5B6BC8);
  static const _day = Color(0xFFA8B4F0);
  static const _awake = Color(0xFFF5C84C);
  static const _heroBlue = Color(0xFF3A4A9A);
  static const _heroBlueDeep = Color(0xFF2A3878);
  static const _btnPurple = Color(0xFF6B5BBE);

  bool _loading = true;
  bool _saving = false;
  bool _showAllHistory = false;
  DateTime _viewDay = DateTime.now();
  List<Map<String, dynamic>> _entries = [];
  late String _babyName = widget.babyName;

  String get _viewKey => UserRepository.dailyTaskDateKey(_viewDay);

  String get _todayKey => UserRepository.dailyTaskDateKey();

  List<Map<String, dynamic>> get _dayEntries => [
        for (final e in _entries)
          if (e['dateKey']?.toString() == _viewKey) e,
      ];

  int get _nightMin => _sumType('night');

  int get _dayMin => _sumType('day');

  int get _totalMin => _nightMin + _dayMin;

  int _sumType(String type) {
    var total = 0;
    for (final e in _dayEntries) {
      if (e['type']?.toString() != type) continue;
      total += (e['durationMin'] as num?)?.toInt() ?? 0;
    }
    return total;
  }

  /// Last night: night sessions on the viewed day (or yesterday if viewing today
  /// and today has no night yet).
  int get _lastNightMin {
    final tonight = _entries
        .where(
          (e) =>
              e['dateKey']?.toString() == _viewKey &&
              e['type']?.toString() == 'night',
        )
        .fold<int>(
          0,
          (s, e) => s + ((e['durationMin'] as num?)?.toInt() ?? 0),
        );
    if (tonight > 0) return tonight;
    if (_viewKey != _todayKey) return 0;
    final yKey = UserRepository.dailyTaskDateKey(
      DateTime.now().subtract(const Duration(days: 1)),
    );
    return _entries
        .where(
          (e) =>
              e['dateKey']?.toString() == yKey &&
              e['type']?.toString() == 'night',
        )
        .fold<int>(
          0,
          (s, e) => s + ((e['durationMin'] as num?)?.toInt() ?? 0),
        );
  }

  /// Soft awake slice for the donut (keeps chart readable for moms).
  double get _awakeHours {
    if (_totalMin <= 0) return 1.0;
    final sleepH = _totalMin / 60.0;
    return (14.0 - sleepH).clamp(0.5, 6.0);
  }

  String get _heroSubtitle {
    final name = _babyName.trim().isEmpty ? 'Baby' : _babyName.trim();
    if (_dayEntries.isEmpty) {
      return 'Tap + Add Sleep to start tracking $name';
    }
    if (_totalMin >= 12 * 60) return '$name slept well 👶';
    if (_totalMin >= 8 * 60) return 'Solid rest for $name so far today 👶';
    return 'Naps add up for $name — keep logging when you can';
  }

  String get _summaryDateLabel {
    final d = _viewDay;
    final today = DateTime.now();
    final isToday = d.year == today.year &&
        d.month == today.month &&
        d.day == today.day;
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
    final stamp = '${months[d.month - 1]} ${d.day}';
    return isToday ? 'Today, $stamp' : stamp;
  }

  List<Map<String, dynamic>> get _visibleLogEntries {
    if (_showAllHistory) {
      return _entries.take(40).toList();
    }
    final day = _dayEntries;
    if (day.isNotEmpty) return day;
    return _entries.take(4).toList();
  }

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final repo = UserRepository.instance;
      final results = await Future.wait([
        repo.getBabySleepLogs(journeyId: _journeyId),
        repo.getProfile(),
        repo.hydrateLocalFromJourney(_journeyId),
      ]);
      final data = results[0] as Map<String, dynamic>;
      final profile = results[1] as AppUserProfile?;
      final journey = results[2] as Map<String, dynamic>?;

      var name = widget.babyName.trim().isNotEmpty ? widget.babyName.trim() : 'Baby';
      final profileBaby = profile?.babyName?.trim();
      if (profileBaby != null && profileBaby.isNotEmpty) name = profileBaby;
      if (journey != null) {
        final personalize = journey['personalize'];
        if (personalize is Map) {
          final bn = Map<String, dynamic>.from(personalize)['babyName']
              ?.toString()
              .trim();
          if (bn != null && bn.isNotEmpty) name = bn;
        }
        final jBaby = journey['babyName']?.toString().trim();
        if (jBaby != null && jBaby.isNotEmpty) name = jBaby;
      }

      final list = ((data['entries'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (!mounted) return;
      setState(() {
        _babyName = name;
        _entries = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String _fmtDuration(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h <= 0) return '${m}m';
    if (m == 0) return '${h}h 00m';
    return '${h}h ${m.toString().padLeft(2, '0')}m';
  }

  String _fmtRange(Map<String, dynamic> e) {
    final start = DateTime.fromMillisecondsSinceEpoch(
      (e['startMs'] as num?)?.toInt() ?? 0,
    );
    final end = DateTime.fromMillisecondsSinceEpoch(
      (e['endMs'] as num?)?.toInt() ?? 0,
    );
    return '${DoctorShare.clock(start)} - ${DoctorShare.clock(end)}';
  }

  String _labelFor(Map<String, dynamic> e) {
    final type = e['type']?.toString() ?? 'day';
    if (type == 'night') return 'Night Sleep';
    // Number day naps on the same date.
    final key = e['dateKey']?.toString() ?? '';
    final days = _entries
        .where(
          (x) =>
              x['dateKey']?.toString() == key &&
              x['type']?.toString() == 'day',
        )
        .toList();
    final idx = days.indexWhere((x) => x['id'] == e['id']);
    if (idx < 0) return 'Day Sleep';
    return 'Day Sleep ${idx + 1}';
  }

  Future<void> _syncBabyDailyHours() async {
    try {
      final todayKey = _todayKey;
      final todayMin = _entries
          .where((e) => e['dateKey']?.toString() == todayKey)
          .fold<int>(
            0,
            (s, e) => s + ((e['durationMin'] as num?)?.toInt() ?? 0),
          );
      final hours = (todayMin / 60).round().clamp(0, 24);
      final items = await UserRepository.instance.getProfileToolItems(
        journeyId: _journeyId,
        toolType: _babyDailyTool,
      );
      Map<String, dynamic>? existing;
      for (final item in items) {
        if (item['id']?.toString() == todayKey) {
          existing = Map<String, dynamic>.from(item);
          break;
        }
      }
      final today = existing ??
          <String, dynamic>{
            'id': todayKey,
            'title': 'Baby care $todayKey',
            'note': 'Daily baby care stats',
            'done': false,
            'dateMs': DateTime.now().millisecondsSinceEpoch,
            'feedCount': 0,
            'diaperCount': 0,
            'sleepHours': 0,
            'tummyMin': 0,
          };
      today['sleepHours'] = hours;
      today['updatedAtMs'] = DateTime.now().millisecondsSinceEpoch;
      final next = <Map<String, dynamic>>[
        today,
        ...items.where((e) => e['id']?.toString() != todayKey),
      ];
      await UserRepository.instance.saveProfileToolItems(
        journeyId: _journeyId,
        toolType: _babyDailyTool,
        items: next.take(14).toList(),
      );
    } catch (_) {}
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _viewDay,
      firstDate: DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: _btnPurple,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() {
      _viewDay = picked;
      _showAllHistory = false;
    });
  }

  Future<void> _addSleep() async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        var isNight = true;
        var minutes = 30;
        return StatefulBuilder(
          builder: (context, setSheet) {
            final bottom = MediaQuery.viewInsetsOf(context).bottom;
            return Padding(
              padding: EdgeInsets.only(bottom: bottom),
              child: Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Add Sleep',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Night'),
                          selected: isNight,
                          selectedColor: _btnPurple,
                          onSelected: (_) => setSheet(() => isNight = true),
                          labelStyle: TextStyle(
                            color: isNight
                                ? AppColors.white
                                : AppColors.textDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: const Text('Day nap'),
                          selected: !isNight,
                          selectedColor: _btnPurple,
                          onSelected: (_) => setSheet(() => isNight = false),
                          labelStyle: TextStyle(
                            color: !isNight
                                ? AppColors.white
                                : AppColors.textDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Duration: $minutes min',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Slider(
                      value: minutes.toDouble(),
                      min: 15,
                      max: 180,
                      divisions: 11,
                      activeColor: _btnPurple,
                      onChanged: (v) => setSheet(() => minutes = v.round()),
                    ),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          final end = DateTime.now();
                          final start =
                              end.subtract(Duration(minutes: minutes));
                          Navigator.pop(context, <String, dynamic>{
                            'type': isNight ? 'night' : 'day',
                            'durationMin': minutes,
                            'startMs': start.millisecondsSinceEpoch,
                            'endMs': end.millisecondsSinceEpoch,
                            'createdAtMs': end.millisecondsSinceEpoch,
                            'dateKey': UserRepository.dailyTaskDateKey(end),
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _btnPurple,
                          foregroundColor: AppColors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                        child: const Text(
                          'Save Sleep',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (result == null || !mounted) return;

    setState(() => _saving = true);
    try {
      await UserRepository.instance.addBabySleepLog(
        journeyId: _journeyId,
        entry: result,
      );
      await _load();
      await _syncBabyDailyHours();
      if (!mounted) return;
      setState(() {
        _viewDay = DateTime.now();
        _showAllHistory = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sleep logged'),
          duration: Duration(seconds: 1),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDelete(Map<String, dynamic> entry) async {
    final id = entry['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this sleep?'),
        content: Text(
          '${_labelFor(entry)} · ${_fmtDuration((entry['durationMin'] as num?)?.toInt() ?? 0)}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.magenta),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _saving = true);
    try {
      await UserRepository.instance.deleteBabySleepLog(
        journeyId: _journeyId,
        entryId: id,
      );
      await _load();
      await _syncBabyDailyHours();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final babyName =
        _babyName.trim().isEmpty ? 'Baby' : _babyName.trim().split(' ').first;
    final nightH = _nightMin / 60.0;
    final dayH = _dayMin / 60.0;
    final awakeH = _awakeHours;
    final chartTotal = nightH + dayH + awakeH;
    final nightP = chartTotal > 0 ? nightH / chartTotal : 0.0;
    final dayP = chartTotal > 0 ? dayH / chartTotal : 0.0;
    final awakeP = chartTotal > 0 ? awakeH / chartTotal : 1.0;
    final logRows = _visibleLogEntries;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : Column(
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
                            'Baby Sleep Tracker',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            IconButton(
                              onPressed: _pickDay,
                              icon: const Icon(Icons.calendar_month_outlined),
                              color: AppColors.textDark,
                            ),
                            Positioned(
                              right: 10,
                              top: 10,
                              child: Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.magenta,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.magenta,
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(18, 18, 10, 18),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(22),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [_heroBlue, _heroBlueDeep],
                              ),
                            ),
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: CustomPaint(painter: _StarsPainter()),
                                ),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Good Morning, $babyName!',
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.white,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            _heroSubtitle,
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w500,
                                              color: Color(0xFFD8DCF5),
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    const Text(
                                                      'Total Sleep',
                                                      style: TextStyle(
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        color:
                                                            Color(0xFFC8CEF0),
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      _totalMin > 0
                                                          ? _fmtDuration(
                                                              _totalMin,
                                                            )
                                                          : '—',
                                                      style: const TextStyle(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: AppColors.white,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(
                                                height: 36,
                                                child: VerticalDivider(
                                                  width: 20,
                                                  thickness: 1,
                                                  color: Color(0x66FFFFFF),
                                                ),
                                              ),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    const Text(
                                                      'Last Night',
                                                      style: TextStyle(
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        color:
                                                            Color(0xFFC8CEF0),
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      _lastNightMin > 0
                                                          ? _fmtDuration(
                                                              _lastNightMin,
                                                            )
                                                          : '—',
                                                      style: const TextStyle(
                                                        fontSize: 16,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: AppColors.white,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    Image.asset(
                                      'assets/images/new_mother_baby_sleep.png',
                                      width: 100,
                                      height: 110,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, error, stack) =>
                                          const Icon(
                                        Icons.child_care_rounded,
                                        size: 72,
                                        color: AppColors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.04),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Sleep Summary',
                                  style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _summaryDateLabel,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    SizedBox(
                                      width: 130,
                                      height: 130,
                                      child: CustomPaint(
                                        painter: _SleepDonutPainter(
                                          night: nightP,
                                          day: dayP,
                                          awake: awakeP,
                                          nightColor: _night,
                                          dayColor: _day,
                                          awakeColor: _awake,
                                        ),
                                        child: Center(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Text(
                                                'Total Sleep',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w500,
                                                  color: AppColors.textMuted,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                _totalMin > 0
                                                    ? _fmtDuration(_totalMin)
                                                    : '0h 00m',
                                                style: const TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.textDark,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 18),
                                    Expanded(
                                      child: Column(
                                        children: [
                                          _LegendRow(
                                            color: _night,
                                            label: 'Night Sleep',
                                            value: _nightMin > 0
                                                ? _fmtDuration(_nightMin)
                                                : '0h 00m',
                                          ),
                                          const SizedBox(height: 12),
                                          _LegendRow(
                                            color: _day,
                                            label: 'Day Sleep',
                                            value: _dayMin > 0
                                                ? _fmtDuration(_dayMin)
                                                : '0h 00m',
                                          ),
                                          const SizedBox(height: 12),
                                          _LegendRow(
                                            color: _awake,
                                            label: 'Awake',
                                            value: _fmtDuration(
                                              (awakeH * 60).round(),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'Sleep Log',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        setState(
                                          () => _showAllHistory =
                                              !_showAllHistory,
                                        );
                                      },
                                      style: TextButton.styleFrom(
                                        foregroundColor: _btnPurple,
                                        padding: EdgeInsets.zero,
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: Text(
                                        _showAllHistory
                                            ? 'Today >'
                                            : 'See All >',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                if (logRows.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 16),
                                    child: Text(
                                      'No sleep logged yet. Use + Add Sleep below.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  )
                                else
                                  for (var i = 0; i < logRows.length; i++) ...[
                                    if (i > 0)
                                      Divider(
                                        height: 1,
                                        color: AppColors.mistPink
                                            .withValues(alpha: 0.55),
                                      ),
                                    InkWell(
                                      onLongPress: () =>
                                          _confirmDelete(logRows[i]),
                                      child: _SleepLogRow(
                                        icon: logRows[i]['type']?.toString() ==
                                                'night'
                                            ? Icons.nightlight_round
                                            : Icons.wb_sunny_rounded,
                                        iconColor:
                                            logRows[i]['type']?.toString() ==
                                                    'night'
                                                ? _night
                                                : const Color(0xFFF0A04B),
                                        label: _labelFor(logRows[i]),
                                        range: _fmtRange(logRows[i]),
                                        duration: _fmtDuration(
                                          (logRows[i]['durationMin'] as num?)
                                                  ?.toInt() ??
                                              0,
                                        ),
                                      ),
                                    ),
                                  ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _saving ? null : _addSleep,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _btnPurple,
                          foregroundColor: AppColors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: _saving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.white,
                                ),
                              )
                            : const Text(
                                '+ Add Sleep',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _LegendRow extends StatelessWidget {
  const _LegendRow({
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textDark,
            ),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
      ],
    );
  }
}

class _SleepLogRow extends StatelessWidget {
  const _SleepLogRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.range,
    required this.duration,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String range;
  final String duration;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 10),
          Expanded(
            flex: 4,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: Text(
              range,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ),
          SizedBox(
            width: 58,
            child: Text(
              duration,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StarsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x55B8C0F0);
    final rnd = math.Random(7);
    for (var i = 0; i < 28; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      final r = 0.8 + rnd.nextDouble() * 1.6;
      canvas.drawCircle(Offset(x, y), r, paint);
    }
    // tiny crescents
    final crescent = Paint()
      ..color = const Color(0x44D0D6F5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (var i = 0; i < 6; i++) {
      final x = rnd.nextDouble() * size.width;
      final y = rnd.nextDouble() * size.height;
      canvas.drawArc(
        Rect.fromCircle(center: Offset(x, y), radius: 4),
        -0.8,
        2.2,
        false,
        crescent,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SleepDonutPainter extends CustomPainter {
  const _SleepDonutPainter({
    required this.night,
    required this.day,
    required this.awake,
    required this.nightColor,
    required this.dayColor,
    required this.awakeColor,
  });

  final double night;
  final double day;
  final double awake;
  final Color nightColor;
  final Color dayColor;
  final Color awakeColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 16.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    var start = -math.pi / 2;

    void drawSeg(double portion, Color color) {
      final sweep = 2 * math.pi * portion;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt,
      );
      start += sweep;
    }

    drawSeg(night, nightColor);
    drawSeg(day, dayColor);
    drawSeg(awake, awakeColor);
  }

  @override
  bool shouldRepaint(covariant _SleepDonutPainter oldDelegate) {
    return oldDelegate.night != night ||
        oldDelegate.day != day ||
        oldDelegate.awake != awake;
  }
}
