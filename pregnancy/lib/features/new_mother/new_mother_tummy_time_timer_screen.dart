import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

const _kBg = Color(0xFFFFF5F7);
const _kBorder = Color(0xFFF0D5DE);
const _kText = Color(0xFF2C2430);
const _kMuted = Color(0xFF8A7A84);
const _kJourneyId = 'new_mother';
const _kBabyDailyTool = 'baby_daily';
const _kBaby = 'assets/images/new_mother_tummy_baby.png';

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

String _longDate(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';

String _formatTime(DateTime at) {
  final h = at.hour % 12 == 0 ? 12 : at.hour % 12;
  final m = at.minute.toString().padLeft(2, '0');
  final period = at.hour >= 12 ? 'PM' : 'AM';
  return '$h:$m $period';
}

String _clock(int totalSeconds) {
  final safe = totalSeconds.clamp(0, 99 * 3600);
  final h = (safe ~/ 3600).toString().padLeft(2, '0');
  final m = ((safe % 3600) ~/ 60).toString().padLeft(2, '0');
  final s = (safe % 60).toString().padLeft(2, '0');
  return '$h:$m:$s';
}

String _durationLabel(int seconds) {
  if (seconds < 60) return '$seconds sec';
  final minutes = (seconds / 60).round().clamp(1, 24 * 60);
  return '$minutes min';
}

String _dayChip(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  if (day == today) return 'Today';
  if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
  return _longDate(day);
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime _entryAt(Map<String, dynamic> entry) {
  final ms = (entry['createdAtMs'] as num?)?.toInt() ?? 0;
  if (ms > 0) return DateTime.fromMillisecondsSinceEpoch(ms);
  return DateTime.now();
}

int _entrySeconds(Map<String, dynamic> entry) =>
    (entry['durationSec'] as num?)?.toInt() ?? 0;

String _tummyError(Object error) {
  try {
    return UserRepository.instance.messageFor(error);
  } catch (_) {
    return 'Could not update tummy time.';
  }
}

Future<List<Map<String, dynamic>>> _loadEntries() async {
  final data = await UserRepository.instance.getBabyTummyLogs(
    journeyId: _kJourneyId,
  );
  return [
    for (final e in ((data['entries'] as List?) ?? const []))
      if (e is Map) Map<String, dynamic>.from(e),
  ];
}

Future<void> _syncBabyDaily(DateTime day) async {
  try {
    final entries = await _loadEntries();
    final key = UserRepository.dailyTaskDateKey(day);
    final seconds = entries
        .where((e) => e['dateKey']?.toString() == key)
        .fold<int>(0, (sum, e) => sum + _entrySeconds(e));
    final minutes = (seconds / 60).round().clamp(0, 120);
    final items = await UserRepository.instance.getProfileToolItems(
      journeyId: _kJourneyId,
      toolType: _kBabyDailyTool,
    );
    Map<String, dynamic>? existing;
    for (final item in items) {
      if (item['id']?.toString() == key) {
        existing = Map<String, dynamic>.from(item);
        break;
      }
    }
    final today =
        existing ??
        <String, dynamic>{
          'id': key,
          'title': 'Baby care $key',
          'note': 'Daily baby care stats',
          'done': false,
          'dateMs': day.millisecondsSinceEpoch,
          'feedCount': 0,
          'diaperCount': 0,
          'sleepHours': 0,
          'tummyMin': 0,
        };
    today['tummyMin'] = minutes;
    today['updatedAtMs'] = DateTime.now().millisecondsSinceEpoch;
    final next = <Map<String, dynamic>>[
      today,
      ...items.where((e) => e['id']?.toString() != key),
    ];
    await UserRepository.instance.saveProfileToolItems(
      journeyId: _kJourneyId,
      toolType: _kBabyDailyTool,
      items: next.take(14).toList(),
    );
    if (_sameDay(day, DateTime.now())) {
      await UserRepository.instance.setDailyTaskDone(
        journeyId: _kJourneyId,
        taskId: 'tummy',
        done: minutes > 0,
      );
    }
  } catch (_) {}
}

class NewMotherTummyTimeTimerScreen extends StatefulWidget {
  const NewMotherTummyTimeTimerScreen({
    super.key,
    this.babyName = 'Baby',
    this.daysPostpartum,
  });

  final String babyName;
  final int? daysPostpartum;

  @override
  State<NewMotherTummyTimeTimerScreen> createState() =>
      _NewMotherTummyTimeTimerScreenState();
}

class _NewMotherTummyTimeTimerScreenState
    extends State<NewMotherTummyTimeTimerScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _entries = [];
  late DateTime _day;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _day = DateTime(now.year, now.month, now.day);
    UserPreferences.instance.setJourneyId(_kJourneyId);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final entries = await _loadEntries();
      if (!mounted) return;
      setState(() {
        _entries = entries;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _dayEntries {
    final key = UserRepository.dailyTaskDateKey(_day);
    return [
      for (final entry in _entries)
        if (entry['dateKey']?.toString() == key) entry,
    ];
  }

  int get _daySeconds =>
      _dayEntries.fold<int>(0, (sum, e) => sum + _entrySeconds(e));

  int get _targetSeconds {
    final days = widget.daysPostpartum ?? 21;
    if (days <= 14) return 3 * 60;
    if (days <= 42) return 8 * 60;
    if (days <= 90) return 15 * 60;
    return 20 * 60;
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null || !mounted) return;
    setState(() => _day = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _openTimer() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const TummyTimeProgressScreen()),
    );
    if (saved == true && mounted) await _load();
  }

  Future<void> _openLog({Map<String, dynamic>? existing}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            LogTummyTimeScreen(existing: existing, initialDay: _day),
      ),
    );
    if (saved == true && mounted) await _load();
  }

  Future<void> _openDetails(Map<String, dynamic> entry) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TummySessionDetailsScreen(entry: entry),
      ),
    );
    if (changed == true && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final entries = _dayEntries;
    final seconds = _daySeconds;
    final progress = (seconds / _targetSeconds).clamp(0.0, 1.0);
    final minutes = (seconds / 60).round();

    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 12, 0),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 18,
                          ),
                          color: _kText,
                        ),
                        const Expanded(
                          child: Text(
                            'Tummy Time',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: _kText,
                            ),
                          ),
                        ),
                        _DayChip(label: _dayChip(_day), onTap: _pickDay),
                      ],
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.magenta,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _sameDay(_day, DateTime.now())
                                          ? "Today's\ntummy time"
                                          : '${_dayChip(_day)}\ntummy time',
                                      style: const TextStyle(
                                        fontSize: 22,
                                        height: 1.1,
                                        fontWeight: FontWeight.w800,
                                        color: _kText,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '$minutes min',
                                      style: const TextStyle(
                                        fontSize: 32,
                                        fontWeight: FontWeight.w800,
                                        color: _kText,
                                      ),
                                    ),
                                    Text(
                                      entries.length == 1
                                          ? '1 session'
                                          : '${entries.length} sessions',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: _kMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Image.asset(
                                _kBaby,
                                width: 132,
                                height: 110,
                                fit: BoxFit.contain,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: _kBorder),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.timer_outlined,
                                      color: AppColors.magenta,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    const Expanded(
                                      child: Text(
                                        "Today's total",
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          color: _kText,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '$minutes min',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: _kText,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    minHeight: 8,
                                    backgroundColor: AppColors.blush,
                                    color: AppColors.magenta,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: _kBorder),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.favorite_rounded,
                                  size: 16,
                                  color: AppColors.magenta,
                                ),
                                SizedBox(width: 8),
                                Text(
                                  'Awake and supervised',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: _kText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Recent history',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: _kText,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (entries.isEmpty)
                            const _EmptyCard('No tummy time sessions yet.')
                          else
                            for (final entry in entries) ...[
                              _HistoryTile(
                                entry: entry,
                                onTap: () => _openDetails(entry),
                              ),
                              const SizedBox(height: 8),
                            ],
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      children: [
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            onPressed: _openTimer,
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text(
                              'Start timer',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.magenta,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: OutlinedButton.icon(
                            onPressed: () => _openLog(),
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text(
                              'Log past session',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.magenta,
                              side: const BorderSide(color: _kBorder),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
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

class TummyTimeProgressScreen extends StatefulWidget {
  const TummyTimeProgressScreen({super.key});

  @override
  State<TummyTimeProgressScreen> createState() =>
      _TummyTimeProgressScreenState();
}

class _TummyTimeProgressScreenState extends State<TummyTimeProgressScreen> {
  final _notesCtrl = TextEditingController();
  Timer? _ticker;
  int _seconds = 0;
  bool _running = true;
  bool _saving = false;
  bool _forcePop = false;
  late final DateTime _startedAt = DateTime.now();

  @override
  void initState() {
    super.initState();
    _startTicker();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || !_running) return;
      setState(() => _seconds += 1);
    });
  }

  void _togglePause() {
    setState(() => _running = !_running);
    if (_running) {
      _startTicker();
    } else {
      _ticker?.cancel();
    }
  }

  Future<bool> _saveSession() async {
    if (_seconds < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Keep going a few more seconds to save')),
      );
      return false;
    }
    setState(() => _saving = true);
    try {
      await UserRepository.instance.addBabyTummyLog(
        journeyId: _kJourneyId,
        entry: {
          'durationSec': _seconds,
          'createdAtMs': _startedAt.millisecondsSinceEpoch,
          'dateKey': UserRepository.dailyTaskDateKey(_startedAt),
          'note': _notesCtrl.text.trim(),
        },
      );
      await _syncBabyDaily(_startedAt);
      return true;
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_tummyError(error))));
      }
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _endSession() async {
    _ticker?.cancel();
    setState(() => _running = false);
    final saved = await _saveSession();
    if (saved && mounted) Navigator.pop(context, true);
  }

  Future<void> _leave() async {
    if (_forcePop) return;
    _ticker?.cancel();
    setState(() => _running = false);
    if (_seconds >= 5) {
      final action = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Save tummy time?'),
          content: Text('You have ${_clock(_seconds)} in this session.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'discard'),
              child: const Text('Discard'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'save'),
              style: TextButton.styleFrom(foregroundColor: AppColors.magenta),
              child: const Text('Save'),
            ),
          ],
        ),
      );
      if (!mounted || action == null) {
        if (mounted) {
          setState(() => _running = true);
          _startTicker();
        }
        return;
      }
      if (action == 'save') {
        final saved = await _saveSession();
        if (!saved || !mounted) return;
        setState(() => _forcePop = true);
        Navigator.pop(context, true);
        return;
      }
    }
    setState(() => _forcePop = true);
    if (mounted) Navigator.pop(context, false);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _forcePop || _seconds < 5,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: _kBg,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: [
              _Header(title: 'Tummy time in progress', onBack: _leave),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: ColoredBox(
                  color: _kBg,
                  child: Image.asset(
                    _kBaby,
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _clock(_seconds),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 42,
                  fontWeight: FontWeight.w800,
                  color: _kText,
                ),
              ),
              const SizedBox(height: 6),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.favorite_rounded,
                    size: 16,
                    color: AppColors.magenta,
                  ),
                  SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Baby is awake and supervised',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _kMuted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _saving ? null : _togglePause,
                  icon: Icon(
                    _running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  ),
                  label: Text(
                    _running ? 'Pause' : 'Resume',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : _endSession,
                  icon: const Icon(Icons.stop_rounded),
                  label: const Text(
                    'End session',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.magenta,
                    side: const BorderSide(color: _kBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Notes (optional)',
                style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _notesCtrl,
                maxLines: 3,
                decoration: _inputDecoration('Add a note...'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LogTummyTimeScreen extends StatefulWidget {
  const LogTummyTimeScreen({super.key, this.existing, this.initialDay});

  final Map<String, dynamic>? existing;
  final DateTime? initialDay;

  @override
  State<LogTummyTimeScreen> createState() => _LogTummyTimeScreenState();
}

class _LogTummyTimeScreenState extends State<LogTummyTimeScreen> {
  late DateTime _date;
  late TimeOfDay _time;
  late final TextEditingController _durationCtrl;
  late final TextEditingController _notesCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final at = existing == null ? null : _entryAt(existing);
    final day = at ?? widget.initialDay ?? DateTime.now();
    _date = DateTime(day.year, day.month, day.day);
    _time = TimeOfDay(
      hour: at?.hour ?? DateTime.now().hour,
      minute: at?.minute ?? DateTime.now().minute,
    );
    final seconds = existing == null ? 5 * 60 : _entrySeconds(existing);
    final minutes = (seconds / 60).round().clamp(1, 120);
    _durationCtrl = TextEditingController(text: '$minutes');
    _notesCtrl = TextEditingController(
      text: existing?['note']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _durationCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null || !mounted) return;
    setState(() => _date = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked == null || !mounted) return;
    setState(() => _time = picked);
  }

  Future<void> _save() async {
    final minutes = int.tryParse(_durationCtrl.text.trim());
    if (minutes == null || minutes < 1 || minutes > 120) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a duration between 1 and 120 min')),
      );
      return;
    }
    final at = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    );
    setState(() => _saving = true);
    try {
      final existingId = widget.existing?['id']?.toString() ?? '';
      if (existingId.isNotEmpty) {
        await UserRepository.instance.deleteBabyTummyLog(
          journeyId: _kJourneyId,
          entryId: existingId,
        );
      }
      await UserRepository.instance.addBabyTummyLog(
        journeyId: _kJourneyId,
        entry: {
          'durationSec': minutes * 60,
          'createdAtMs': at.millisecondsSinceEpoch,
          'dateKey': UserRepository.dailyTaskDateKey(at),
          'note': _notesCtrl.text.trim(),
        },
      );
      await _syncBabyDaily(at);
      if (widget.existing != null) {
        await _syncBabyDaily(_entryAt(widget.existing!));
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_tummyError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    final dateLabel = _sameDay(_date, DateTime.now())
        ? 'Today, ${_longDate(_date)}'
        : _longDate(_date);
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _Header(title: editing ? 'Edit session' : 'Log tummy time'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                children: [
                  _PickerRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'Date',
                    value: dateLabel,
                    onTap: _pickDate,
                  ),
                  const SizedBox(height: 10),
                  _PickerRow(
                    icon: Icons.schedule,
                    label: 'Time',
                    value: _time.format(context),
                    onTap: _pickTime,
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _kBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.timer_outlined,
                          color: AppColors.magenta,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'Duration',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: _kText,
                          ),
                        ),
                        const Spacer(),
                        SizedBox(
                          width: 64,
                          child: TextField(
                            controller: _durationCtrl,
                            textAlign: TextAlign.center,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: _inputDecoration(''),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Text(
                          'min',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: _kMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Notes (optional)',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 3,
                    decoration: _inputDecoration('Add a note...'),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.magenta,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: Text(
                        _saving ? 'Saving…' : 'Save session',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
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

class TummySessionDetailsScreen extends StatelessWidget {
  const TummySessionDetailsScreen({super.key, required this.entry});

  final Map<String, dynamic> entry;

  Future<void> _edit(BuildContext context) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => LogTummyTimeScreen(existing: entry)),
    );
    if (saved == true && context.mounted) Navigator.pop(context, true);
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Delete session?',
          style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
        ),
        content: const Text('Remove this tummy time session.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.magenta),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await UserRepository.instance.deleteBabyTummyLog(
        journeyId: _kJourneyId,
        entryId: entry['id']?.toString() ?? '',
      );
      await _syncBabyDaily(_entryAt(entry));
      if (context.mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_tummyError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final at = _entryAt(entry);
    final note = entry['note']?.toString().trim() ?? '';
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            const _Header(title: 'Session details'),
            const SizedBox(height: 8),
            _DetailRow(
              icon: Icons.calendar_today_outlined,
              label: 'Date',
              value: _longDate(at),
            ),
            const SizedBox(height: 8),
            _DetailRow(
              icon: Icons.schedule,
              label: 'Start time',
              value: _formatTime(at),
            ),
            const SizedBox(height: 8),
            _DetailRow(
              icon: Icons.timer_outlined,
              label: 'Duration',
              value: _durationLabel(_entrySeconds(entry)),
            ),
            const SizedBox(height: 8),
            _DetailRow(
              icon: Icons.notes_outlined,
              label: 'Notes',
              value: note.isEmpty ? 'No notes added.' : note,
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 50,
              child: ElevatedButton.icon(
                onPressed: () => _edit(context),
                icon: const Icon(Icons.edit_outlined),
                label: const Text(
                  'Edit session',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.magenta,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () => _delete(context),
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text(
                  'Delete session',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.magenta,
                  side: const BorderSide(color: _kBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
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

class _Header extends StatelessWidget {
  const _Header({required this.title, this.onBack});

  final String title;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: onBack ?? () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          color: _kText,
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: _kText,
            ),
          ),
        ),
        const SizedBox(width: 48),
      ],
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _kText,
                ),
              ),
              const Icon(Icons.keyboard_arrow_down_rounded, color: _kMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.entry, required this.onTap});

  final Map<String, dynamic> entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 16,
                color: AppColors.magenta,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _formatTime(_entryAt(entry)),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _kText,
                  ),
                ),
              ),
              Text(
                _durationLabel(_entrySeconds(entry)),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _kText,
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: _kMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.magenta),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _kText,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _kMuted,
                  ),
                ),
              ),
              const Icon(Icons.keyboard_arrow_down_rounded, color: _kMuted),
            ],
          ),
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
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.magenta),
          const SizedBox(width: 8),
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w800, color: _kText),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: _kMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorder),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w600, color: _kMuted),
      ),
    );
  }
}

InputDecoration _inputDecoration(String hint) {
  return InputDecoration(
    hintText: hint.isEmpty ? null : hint,
    filled: true,
    fillColor: Colors.white,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _kBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: _kBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.magenta),
    ),
  );
}
