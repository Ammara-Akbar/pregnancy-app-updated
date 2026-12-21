import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_feeding_guide_screen.dart';

const _kBg = Color(0xFFFFF5F7);
const _kBorder = Color(0xFFF0D5DE);
const _kSelected = Color(0xFFF8E4EC);
const _kText = Color(0xFF2C2430);
const _kMuted = Color(0xFF8A7A84);
const _kHero = 'assets/images/feeding_hero_bottle_card.jpg';
const _kBottle = 'assets/images/feeding_icon_bottle.png';
const _kBreast = 'assets/images/feeding_icon_breast.png';
const _kSolids = 'assets/images/feeding_icon_solids.png';
const _kHeart = 'assets/images/feeding_icon_heart.png';
const _kBook = 'assets/images/feeding_icon_book.png';
const _kDrop = 'assets/images/feeding_icon_drop.png';
const _kClock = 'assets/images/feeding_icon_clock.png';
const _kCalendar = 'assets/images/feeding_icon_calendar.png';
const _kEdit = 'assets/images/feeding_icon_edit.png';
const _kDelete = 'assets/images/feeding_icon_delete.png';
const _kNotes = 'assets/images/feeding_icon_notes.png';

const _months = [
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

String _formatTime(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  final period = d.hour >= 12 ? 'PM' : 'AM';
  return '$h:$m $period';
}

String _dayLabel(DateTime d, {bool withToday = true}) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final stamp = '${_months[d.month - 1]} ${d.day}';
  if (withToday && day == today) return 'Today, $stamp';
  if (day == today.subtract(const Duration(days: 1))) {
    return 'Yesterday, $stamp';
  }
  return stamp;
}

String _detailsWhen(DateTime d) {
  return '${_dayLabel(d, withToday: false)}, ${_formatTime(d)}';
}

bool _isBottleType(String type) =>
    type == 'formula' || type == 'expressed' || type == 'other';

String _iconFor(String type) => switch (type) {
  'solid' => _kSolids,
  'breast' => _kBreast,
  _ => _kBottle,
};

String _historySubtitle(Map<String, dynamic> e) {
  final type = e['type']?.toString() ?? 'breast';
  final mins = (e['durationMin'] as num?)?.toInt() ?? 0;
  final ml = (e['amountMl'] as num?)?.toInt() ?? 0;
  final food = (e['foodLabel'] ?? '').toString().trim();
  if (type == 'breast') {
    return mins > 0 ? 'Breastfeeding · $mins min' : 'Breastfeeding';
  }
  if (type == 'solid') {
    if (food.isNotEmpty) return 'Solids · $food';
    return 'Solids';
  }
  if (ml > 0) return 'Bottle · $ml mL';
  return 'Bottle';
}

String _lastFeedSubtitle(Map<String, dynamic> e) => _historySubtitle(e);

int _durationSecOf(Map<String, dynamic> e) {
  final sec = (e['durationSec'] as num?)?.toInt() ?? 0;
  if (sec > 0) return sec;
  return ((e['durationMin'] as num?)?.toInt() ?? 0) * 60;
}

String _clockFace(int totalSec) {
  final m = (totalSec ~/ 60).toString().padLeft(2, '0');
  final s = (totalSec % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

/// Feeding Tracker — day summary, history, log, details, Firebase save/edit/delete.
class NewMotherFeedingTrackerScreen extends StatefulWidget {
  const NewMotherFeedingTrackerScreen({
    super.key,
    this.babyName = 'Baby',
    this.daysPostpartum,
  });

  final String babyName;
  final int? daysPostpartum;

  @override
  State<NewMotherFeedingTrackerScreen> createState() =>
      _NewMotherFeedingTrackerScreenState();
}

class _NewMotherFeedingTrackerScreenState
    extends State<NewMotherFeedingTrackerScreen> {
  static const _journeyId = 'new_mother';

  bool _loading = true;
  bool _saving = false;
  List<Map<String, dynamic>> _entries = [];
  late DateTime _day;
  late String _babyName = widget.babyName;

  String get _dayKey => UserRepository.dailyTaskDateKey(_day);

  bool get _isToday {
    final now = DateTime.now();
    return _day.year == now.year &&
        _day.month == now.month &&
        _day.day == now.day;
  }

  List<Map<String, dynamic>> get _dayEntries {
    final list = [
      for (final e in _entries)
        if (e['dateKey']?.toString() == _dayKey) e,
    ];
    list.sort((a, b) {
      final aMs = (a['createdAtMs'] as num?)?.toInt() ?? 0;
      final bMs = (b['createdAtMs'] as num?)?.toInt() ?? 0;
      return bMs.compareTo(aMs);
    });
    return list;
  }

  Map<String, dynamic>? get _lastFeed =>
      _dayEntries.isEmpty ? null : _dayEntries.first;

  int get _feedCount => _dayEntries.length;

  int get _nursingMin {
    var total = 0;
    for (final e in _dayEntries) {
      if ((e['type']?.toString() ?? '') == 'breast') {
        total += (e['durationMin'] as num?)?.toInt() ?? 0;
      }
    }
    return total;
  }

  int get _bottleMl {
    var total = 0;
    for (final e in _dayEntries) {
      if (_isBottleType(e['type']?.toString() ?? '')) {
        total += (e['amountMl'] as num?)?.toInt() ?? 0;
      }
    }
    return total;
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _day = DateTime(now.year, now.month, now.day);
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        UserRepository.instance.getFeedingLogs(journeyId: _journeyId),
        UserRepository.instance.hydrateLocalFromJourney(_journeyId),
      ]);
      final data = results[0] as Map<String, dynamic>;
      final journey = results[1];
      var name = _babyName;
      if (journey != null) {
        final personalize = journey['personalize'];
        if (personalize is Map) {
          final bn = personalize['babyName']?.toString().trim();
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
        _babyName = name.isEmpty ? 'Baby' : name;
        _entries = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _shiftDay(int delta) {
    final next = _day.add(Duration(days: delta));
    final today = DateTime.now();
    final todayDay = DateTime(today.year, today.month, today.day);
    if (next.isAfter(todayDay)) return;
    setState(() => _day = DateTime(next.year, next.month, next.day));
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime.now().subtract(const Duration(days: 90)),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.magenta,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() => _day = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _saveEntry(Map<String, dynamic> entry) async {
    setState(() => _saving = true);
    try {
      await UserRepository.instance.addFeedingLog(
        journeyId: _journeyId,
        entry: entry,
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Feeding saved'),
          behavior: SnackBarBehavior.floating,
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

  Future<void> _openLog() async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(builder: (_) => LogFeedingScreen(initialDay: _day)),
    );
    if (result == null || !mounted) return;
    await _saveEntry(result);
  }

  Future<void> _openDetails(Map<String, dynamic> entry) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => FeedingDetailsScreen(entry: entry)),
    );
    if (!mounted) return;
    await _load();
  }

  Future<void> _openGuide() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NewMotherFeedingGuideScreen(babyName: _babyName),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final history = _dayEntries;
    final last = _lastFeed;

    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : Column(
                children: [
                  _TopBar(title: 'Feeding Tracker', saving: _saving),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.magenta,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        children: [
                          _DateNav(
                            label: _dayLabel(_day),
                            onPrev: () => _shiftDay(-1),
                            onNext: _isToday ? null : () => _shiftDay(1),
                            onPick: _pickDay,
                          ),
                          const SizedBox(height: 16),
                          _LastFeedCard(entry: last),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _StatCard(
                                  icon: _kBottle,
                                  value: '$_feedCount',
                                  label: 'feeds',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _StatCard(
                                  icon: _kHeart,
                                  value: '$_nursingMin min',
                                  label: 'nursing',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _StatCard(
                                  icon: _kBottle,
                                  value: '$_bottleMl mL',
                                  label: 'bottle',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            'Feeding history',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: _kText,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (history.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: _kBorder),
                              ),
                              child: Text(
                                _isToday
                                    ? 'No feedings logged yet today.'
                                    : 'No feedings logged for this day.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: _kMuted,
                                ),
                              ),
                            )
                          else
                            for (final entry in history) ...[
                              _HistoryCard(
                                entry: entry,
                                onTap: () => _openDetails(entry),
                              ),
                              const SizedBox(height: 10),
                            ],
                          const SizedBox(height: 6),
                          _GuideRow(onTap: _openGuide),
                        ],
                      ),
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                      child: SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: FilledButton(
                          onPressed: _saving ? null : _openLog,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.magenta,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                          child: const Text(
                            '+  Log feeding',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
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

class LogFeedingScreen extends StatefulWidget {
  const LogFeedingScreen({super.key, this.initialDay, this.existing});

  final DateTime? initialDay;
  final Map<String, dynamic>? existing;

  @override
  State<LogFeedingScreen> createState() => _LogFeedingScreenState();
}

class _LogFeedingScreenState extends State<LogFeedingScreen> {
  late DateTime _at;
  String _type = 'breast';
  String _side = 'left';
  String _milkType = 'formula';
  int _amountMl = 90;
  int _elapsedSec = 0;
  bool _running = false;
  Timer? _timer;
  final _notesCtrl = TextEditingController();
  final _foodCtrl = TextEditingController();

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      final ms =
          (existing['createdAtMs'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch;
      _at = DateTime.fromMillisecondsSinceEpoch(ms);
      final type = existing['type']?.toString() ?? 'breast';
      if (type == 'solid') {
        _type = 'solid';
      } else if (_isBottleType(type)) {
        _type = 'bottle';
        _milkType = type == 'expressed' ? 'expressed' : 'formula';
      } else {
        _type = 'breast';
      }
      final side = existing['side']?.toString() ?? 'left';
      _side = (side == 'right' || side == 'both') ? side : 'left';
      _amountMl = ((existing['amountMl'] as num?)?.toInt() ?? 90).clamp(0, 500);
      if (_amountMl <= 0) _amountMl = 90;
      _elapsedSec = _durationSecOf(existing);
      _notesCtrl.text = (existing['note'] ?? '').toString();
      _foodCtrl.text = (existing['foodLabel'] ?? '').toString();
    } else {
      final now = DateTime.now();
      final day = widget.initialDay;
      _at = day == null
          ? now
          : DateTime(day.year, day.month, day.day, now.hour, now.minute);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _notesCtrl.dispose();
    _foodCtrl.dispose();
    super.dispose();
  }

  void _toggleTimer() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _elapsedSec = (_elapsedSec + 1).clamp(0, 10800));
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _at,
      firstDate: DateTime.now().subtract(const Duration(days: 90)),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.magenta,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() {
      _at = DateTime(
        picked.year,
        picked.month,
        picked.day,
        _at.hour,
        _at.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_at),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.magenta,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    setState(() {
      _at = DateTime(_at.year, _at.month, _at.day, picked.hour, picked.minute);
    });
  }

  Future<void> _enterDuration() async {
    final minutes = await showDialog<int>(
      context: context,
      builder: (_) => _DurationDialog(
        initialMinutes: _elapsedSec > 0 ? (_elapsedSec / 60).round() : 0,
      ),
    );
    if (minutes == null || !mounted) return;
    _timer?.cancel();
    setState(() {
      _running = false;
      _elapsedSec = minutes * 60;
    });
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  void _save() {
    if (_type == 'breast' && _elapsedSec <= 0) {
      _toast('Start the timer or enter a duration');
      return;
    }
    if (_type == 'bottle' && _amountMl <= 0) {
      _toast('Enter a bottle amount');
      return;
    }
    if (_type == 'solid' && _foodCtrl.text.trim().isEmpty) {
      _toast('Add what baby ate');
      return;
    }

    final existingId = widget.existing?['id']?.toString();
    final durationMin = _type == 'breast'
        ? ((_elapsedSec / 60).round()).clamp(1, 180)
        : 0;
    final storedType = switch (_type) {
      'bottle' => _milkType == 'expressed' ? 'expressed' : 'formula',
      'solid' => 'solid',
      _ => 'breast',
    };

    Navigator.of(context).pop(<String, dynamic>{
      'id': (existingId != null && existingId.isNotEmpty)
          ? existingId
          : 'feed_${_at.millisecondsSinceEpoch}',
      'createdAtMs': _at.millisecondsSinceEpoch,
      'dateKey': UserRepository.dailyTaskDateKey(_at),
      'type': storedType,
      'side': _type == 'breast' ? _side : 'none',
      'durationMin': durationMin,
      'durationSec': _type == 'breast' ? _elapsedSec : 0,
      'leftMin': _type == 'breast' && _side == 'left' ? durationMin : 0,
      'rightMin': _type == 'breast' && _side == 'right' ? durationMin : 0,
      'amountMl': _type == 'bottle' ? _amountMl : 0,
      'foodLabel': _type == 'solid'
          ? _foodCtrl.text.trim()
          : (_type == 'bottle'
                ? (_milkType == 'expressed' ? 'Expressed milk' : 'Formula')
                : ''),
      'note': _notesCtrl.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(title: _editing ? 'Edit feeding' : 'Log feeding'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: [
                  const _FieldLabel('Feed type'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _TypeCard(
                          icon: _kBreast,
                          label: 'Breastfeeding',
                          selected: _type == 'breast',
                          onTap: () => setState(() => _type = 'breast'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _TypeCard(
                          icon: _kBottle,
                          label: 'Bottle',
                          selected: _type == 'bottle',
                          onTap: () => setState(() => _type = 'bottle'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _TypeCard(
                          icon: _kSolids,
                          label: 'Solids',
                          selected: _type == 'solid',
                          onTap: () => setState(() => _type = 'solid'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const _FieldLabel('Date & time'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _PickerField(
                          icon: _kCalendar,
                          label: _dayLabel(_at),
                          onTap: _pickDate,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _PickerField(
                          icon: _kClock,
                          label: _formatTime(_at),
                          onTap: _pickTime,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (_type == 'breast') ...[
                    const _FieldLabel('Side'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final side in const [
                          ('left', 'Left'),
                          ('right', 'Right'),
                          ('both', 'Both'),
                        ]) ...[
                          if (side.$1 != 'left') const SizedBox(width: 8),
                          Expanded(
                            child: _SideChip(
                              label: side.$2,
                              selected: _side == side.$1,
                              onTap: () => setState(() => _side = side.$1),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 18),
                    const _FieldLabel('Timer'),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _kBorder),
                      ),
                      child: Column(
                        children: [
                          Text(
                            _clockFace(_elapsedSec),
                            style: const TextStyle(
                              fontSize: 42,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1,
                              color: _kText,
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: FilledButton.icon(
                              onPressed: _toggleTimer,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.magenta,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              icon: Icon(
                                _running
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                              label: Text(
                                _running ? 'Pause timer' : 'Start timer',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Center(
                      child: Text(
                        'or',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _kMuted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ManualDurationRow(
                      value: _elapsedSec > 0
                          ? '${(_elapsedSec / 60).round()} min'
                          : 'Enter duration',
                      onTap: _enterDuration,
                    ),
                  ] else if (_type == 'bottle') ...[
                    const _FieldLabel('Milk type'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: _MilkChip(
                            label: 'Formula',
                            selected: _milkType == 'formula',
                            onTap: () => setState(() => _milkType = 'formula'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _MilkChip(
                            label: 'Expressed milk',
                            selected: _milkType == 'expressed',
                            onTap: () =>
                                setState(() => _milkType = 'expressed'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    const _FieldLabel('Amount'),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _kBorder),
                      ),
                      child: Row(
                        children: [
                          _RoundIconButton(
                            icon: Icons.remove_rounded,
                            onTap: () => setState(() {
                              _amountMl = (_amountMl - 10).clamp(0, 500);
                            }),
                          ),
                          Expanded(
                            child: Text(
                              '$_amountMl mL',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: _kText,
                              ),
                            ),
                          ),
                          _RoundIconButton(
                            icon: Icons.add_rounded,
                            onTap: () => setState(() {
                              _amountMl = (_amountMl + 10).clamp(0, 500);
                            }),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    const _FieldLabel('Food'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _foodCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'e.g., mashed banana',
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: _kBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: _kBorder),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: AppColors.magenta,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  const _FieldLabel('Notes (optional)'),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _notesCtrl,
                    minLines: 2,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'Add a note...',
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: _kBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: _kBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(color: AppColors.magenta),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton(
                    onPressed: _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.magenta,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    child: const Text(
                      'Save feeding',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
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

class FeedingDetailsScreen extends StatefulWidget {
  const FeedingDetailsScreen({super.key, required this.entry});

  final Map<String, dynamic> entry;

  @override
  State<FeedingDetailsScreen> createState() => _FeedingDetailsScreenState();
}

class _FeedingDetailsScreenState extends State<FeedingDetailsScreen> {
  static const _journeyId = 'new_mother';

  late Map<String, dynamic> _entry = Map<String, dynamic>.from(widget.entry);
  bool _busy = false;

  DateTime get _at => DateTime.fromMillisecondsSinceEpoch(
    (_entry['createdAtMs'] as num?)?.toInt() ?? 0,
  );

  String get _type => _entry['type']?.toString() ?? 'breast';

  String get _title => switch (_type) {
    'solid' => 'Solids feeding',
    'breast' => 'Breastfeeding',
    _ => 'Bottle feeding',
  };

  Future<void> _edit() async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(builder: (_) => LogFeedingScreen(existing: _entry)),
    );
    if (result == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await UserRepository.instance.updateFeedingLog(
        journeyId: _journeyId,
        entry: result,
      );
      if (!mounted) return;
      setState(() {
        _entry = result;
        _busy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Feeding updated'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _delete() async {
    final id = _entry['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this feeding?'),
        content: const Text(
          'This removes it from your history.',
          style: TextStyle(height: 1.35),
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
    setState(() => _busy = true);
    try {
      await UserRepository.instance.deleteFeedingLog(
        journeyId: _journeyId,
        entryId: id,
      );
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final note = (_entry['note'] ?? '').toString().trim();
    final ml = (_entry['amountMl'] as num?)?.toInt() ?? 0;
    final mins = (_entry['durationMin'] as num?)?.toInt() ?? 0;
    final side = (_entry['side'] ?? '').toString();
    final food = (_entry['foodLabel'] ?? '').toString().trim();
    final milkLabel = _type == 'expressed'
        ? 'Expressed milk'
        : (_type == 'formula' || _type == 'other' ? 'Formula' : '');

    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(
              title: 'Feeding details',
              saving: _busy,
              trailing: PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz_rounded, color: _kText),
                onSelected: (value) {
                  if (value == 'edit') _edit();
                  if (value == 'delete') _delete();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit feeding')),
                  PopupMenuItem(value: 'delete', child: Text('Delete feeding')),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: [
                  Center(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: _type == 'breast' || _type == 'solid'
                          ? Container(
                              width: 148,
                              height: 148,
                              color: const Color(0xFFFDD9DB),
                              alignment: Alignment.center,
                              child: Image.asset(
                                _iconFor(_type),
                                width: 72,
                                height: 72,
                              ),
                            )
                          : Image.asset(
                              _kHero,
                              width: 168,
                              height: 168,
                              fit: BoxFit.cover,
                            ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _detailsWhen(_at),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _kMuted,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _kBorder),
                    ),
                    child: Column(
                      children: [
                        if (_isBottleType(_type))
                          _DetailRow(
                            icon: _kDrop,
                            label: 'Milk type',
                            value: milkLabel,
                          ),
                        if (_type == 'breast') ...[
                          _DetailRow(
                            icon: _kBreast,
                            label: 'Side',
                            value: switch (side) {
                              'right' => 'Right',
                              'both' => 'Both',
                              _ => 'Left',
                            },
                          ),
                          _DetailRow(
                            icon: _kClock,
                            label: 'Duration',
                            value: mins > 0 ? '$mins min' : '—',
                          ),
                        ],
                        if (_type == 'solid')
                          _DetailRow(
                            icon: _kSolids,
                            label: 'Food',
                            value: food.isEmpty ? '—' : food,
                          ),
                        if (_isBottleType(_type))
                          _DetailRow(
                            icon: _kBottle,
                            label: 'Amount',
                            value: '$ml mL',
                          ),
                        _DetailRow(
                          icon: _kNotes,
                          label: 'Notes',
                          value: note.isEmpty ? 'No notes' : note,
                          last: true,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: FilledButton(
                        onPressed: _busy ? null : _edit,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.magenta,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ColorFiltered(
                              colorFilter: const ColorFilter.mode(
                                Colors.white,
                                BlendMode.srcIn,
                              ),
                              child: Image.asset(_kEdit, width: 18, height: 18),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              'Edit feeding',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _busy ? null : _delete,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(_kDelete, width: 18, height: 18),
                          const SizedBox(width: 8),
                          const Text(
                            'Delete feeding',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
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
          ],
        ),
      ),
    );
  }
}

class _DurationDialog extends StatefulWidget {
  const _DurationDialog({required this.initialMinutes});

  final int initialMinutes;

  @override
  State<_DurationDialog> createState() => _DurationDialogState();
}

class _DurationDialogState extends State<_DurationDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(
      text: widget.initialMinutes > 0 ? '${widget.initialMinutes}' : '',
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final value = int.tryParse(_ctrl.text.trim()) ?? 0;
    Navigator.pop(context, value.clamp(0, 180).toInt());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Enter duration'),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onSubmitted: (_) => _submit(),
        decoration: const InputDecoration(
          hintText: 'Minutes',
          suffixText: 'min',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _submit,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, this.saving = false, this.trailing});

  final String title;
  final bool saving;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
      child: SizedBox(
        height: 48,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: _kText,
              ),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: _kText,
                ),
              ),
            ),
            if (trailing != null)
              Align(alignment: Alignment.centerRight, child: trailing)
            else if (saving)
              const Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.magenta,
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

class _DateNav extends StatelessWidget {
  const _DateNav({
    required this.label,
    required this.onPrev,
    required this.onNext,
    required this.onPick,
  });

  final String label;
  final VoidCallback onPrev;
  final VoidCallback? onNext;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _NavCircle(icon: Icons.chevron_left_rounded, onTap: onPrev),
        const SizedBox(width: 8),
        Expanded(
          child: InkWell(
            onTap: onPick,
            borderRadius: BorderRadius.circular(28),
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: _kBorder),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(_kCalendar, width: 18, height: 18),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _kText,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _NavCircle(icon: Icons.chevron_right_rounded, onTap: onNext),
      ],
    );
  }
}

class _NavCircle extends StatelessWidget {
  const _NavCircle({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _kBorder),
          ),
          child: Icon(
            icon,
            color: onTap == null ? const Color(0xFFD0C4CA) : _kText,
          ),
        ),
      ),
    );
  }
}

class _LastFeedCard extends StatelessWidget {
  const _LastFeedCard({required this.entry});

  final Map<String, dynamic>? entry;

  @override
  Widget build(BuildContext context) {
    final e = entry;
    final type = e?['type']?.toString() ?? 'breast';
    final ms = (e?['createdAtMs'] as num?)?.toInt();
    final at = ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: e == null || _isBottleType(type)
                ? Image.asset(_kHero, width: 84, height: 84, fit: BoxFit.cover)
                : Container(
                    width: 84,
                    height: 84,
                    color: const Color(0xFFFDD9DB),
                    alignment: Alignment.center,
                    child: Image.asset(_iconFor(type), width: 42, height: 42),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Last feed',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _kMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  at == null ? '—' : _formatTime(at),
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: _kText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  e == null ? 'No feeds yet' : _lastFeedSubtitle(e),
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: _kMuted,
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

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
  });

  final String icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        children: [
          Image.asset(icon, width: 22, height: 22),
          const SizedBox(height: 6),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: _kText,
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _kMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.entry, required this.onTap});

  final Map<String, dynamic> entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final type = entry['type']?.toString() ?? 'breast';
    final ms = (entry['createdAtMs'] as num?)?.toInt() ?? 0;
    final at = DateTime.fromMillisecondsSinceEpoch(ms);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
            child: Row(
              children: [
                Image.asset(_iconFor(type), width: 28, height: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatTime(at),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: _kText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _historySubtitle(entry),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: _kMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFFB0A4AC),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GuideRow extends StatelessWidget {
  const _GuideRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Image.asset(_kBook, width: 22, height: 22),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'Feeding guide',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _kText,
                ),
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFFB0A4AC)),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: _kText,
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  const _TypeCard({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 92,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? _kSelected : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.magenta : _kBorder,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(icon, width: 32, height: 32, fit: BoxFit.contain),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _kText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Image.asset(icon, width: 18, height: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: _kText,
                  ),
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: _kMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideChip extends StatelessWidget {
  const _SideChip({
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
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? _kSelected : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? AppColors.magenta : _kBorder),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.magenta : _kText,
            ),
          ),
        ),
      ),
    );
  }
}

class _MilkChip extends StatelessWidget {
  const _MilkChip({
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
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: selected ? _kSelected : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? AppColors.magenta : _kBorder),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(_kDrop, width: 16, height: 16),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected ? AppColors.magenta : _kText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ManualDurationRow extends StatelessWidget {
  const _ManualDurationRow({required this.value, required this.onTap});

  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Image.asset(_kClock, width: 18, height: 18),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Manual duration',
                  style: TextStyle(fontWeight: FontWeight.w700, color: _kText),
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _kMuted,
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFFB0A4AC)),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _kSelected,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, color: AppColors.magenta),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.last = false,
  });

  final String icon;
  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        border: last
            ? null
            : const Border(bottom: BorderSide(color: Color(0xFFF6E4EA))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(icon, width: 20, height: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _kMuted,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: _kText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
