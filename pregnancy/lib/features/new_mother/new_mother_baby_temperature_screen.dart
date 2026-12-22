import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';

const _kBg = Color(0xFFFFF5F7);
const _kBorder = Color(0xFFF0D5DE);
const _kText = Color(0xFF2C2430);
const _kMuted = Color(0xFF8A7A84);
const _kMagenta = Color(0xFFC24D7F);
const _kHero = 'assets/images/temp_hero_thermometer.jpg';
const _kCalendar = 'assets/images/temp_icon_calendar.png';
const _kClock = 'assets/images/temp_icon_clock.png';
const _kThermo = 'assets/images/temp_icon_thermo.png';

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

String _dayWord(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  if (day == today) return 'Today';
  if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
  return '${_months[d.month - 1]} ${d.day}';
}

String _dateLabel(DateTime d) {
  final word = _dayWord(d);
  if (word == 'Today' || word == 'Yesterday') {
    return '$word, ${_months[d.month - 1]} ${d.day}, ${d.year}';
  }
  return '${_months[d.month - 1]} ${d.day}, ${d.year}';
}

String _historyWhen(DateTime d) {
  final word = _dayWord(d);
  if (word == 'Today' || word == 'Yesterday') {
    return '$word, ${_formatTime(d)}';
  }
  return '${_months[d.month - 1]} ${d.day}, ${_formatTime(d)}';
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Baby Temperature — last reading, history, and log form.
class NewMotherBabyTemperatureScreen extends StatefulWidget {
  const NewMotherBabyTemperatureScreen({super.key, this.babyName = 'Baby'});

  final String babyName;

  @override
  State<NewMotherBabyTemperatureScreen> createState() =>
      _NewMotherBabyTemperatureScreenState();
}

class _TempEntry {
  const _TempEntry({
    required this.id,
    required this.tempC,
    required this.when,
    this.note,
    this.method,
  });

  final String id;
  final double tempC;
  final DateTime when;
  final String? note;
  final String? method;

  factory _TempEntry.fromMap(Map<String, dynamic> raw) {
    final ms =
        (raw['createdAtMs'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    final note = (raw['note'] ?? '').toString().trim();
    final method = (raw['method'] ?? '').toString().trim();
    return _TempEntry(
      id: raw['id']?.toString() ?? 'temp_$ms',
      tempC: (raw['tempC'] as num?)?.toDouble() ?? 36.6,
      when: DateTime.fromMillisecondsSinceEpoch(ms),
      note: note.isEmpty ? null : note,
      method: method.isEmpty ? null : method,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'tempC': tempC,
    'createdAtMs': when.millisecondsSinceEpoch,
    'dateKey': UserRepository.dailyTaskDateKey(when),
    if (note != null) 'note': note,
    if (method != null) 'method': method,
  };
}

class _NewMotherBabyTemperatureScreenState
    extends State<NewMotherBabyTemperatureScreen> {
  static const _journeyId = 'new_mother';
  static const _babyDailyTool = 'baby_daily';

  bool _loading = true;
  List<_TempEntry> _logs = [];
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDay = DateTime(now.year, now.month, now.day);
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  _TempEntry? get _latestForDay {
    for (final e in _logs) {
      if (_sameDay(e.when, _selectedDay)) return e;
    }
    return null;
  }

  Future<void> _load() async {
    try {
      final data = await UserRepository.instance.getBabyTempLogs(
        journeyId: _journeyId,
      );
      final logs = <_TempEntry>[
        for (final e in ((data['entries'] as List?) ?? const []))
          if (e is Map) _TempEntry.fromMap(Map<String, dynamic>.from(e)),
      ]..sort((a, b) => b.when.compareTo(a.when));
      if (!mounted) return;
      setState(() {
        _logs = logs;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _syncBabyDaily() async {
    try {
      final todayKey = UserRepository.dailyTaskDateKey();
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
      final today =
          existing ??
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

      double? todayTemp;
      for (final e in _logs) {
        if (UserRepository.dailyTaskDateKey(e.when) == todayKey) {
          todayTemp = e.tempC;
          break;
        }
      }
      if (todayTemp != null) {
        today['tempC'] = double.parse(todayTemp.toStringAsFixed(1));
      } else {
        today.remove('tempC');
      }
      today['updatedAtMs'] = DateTime.now().millisecondsSinceEpoch;

      await UserRepository.instance.saveProfileToolItems(
        journeyId: _journeyId,
        toolType: _babyDailyTool,
        items: [
          today,
          ...items.where((e) => e['id']?.toString() != todayKey),
        ].take(14).toList(),
      );
    } catch (_) {}
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDay,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (picked == null) return;
    setState(() {
      _selectedDay = DateTime(picked.year, picked.month, picked.day);
    });
  }

  Future<void> _openLog({_TempEntry? existing}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => LogTemperatureScreen(
          existing: existing?.toMap(),
          initialDay: existing?.when ?? _selectedDay,
        ),
      ),
    );
    if (saved == true) {
      await _load();
      await _syncBabyDaily();
    }
  }

  @override
  Widget build(BuildContext context) {
    final latest = _latestForDay;
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            const _TempHeader(title: 'Temperature'),
            Expanded(
              child: RefreshIndicator(
                color: _kMagenta,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: [
                    _DateFilterBar(
                      label: _dateLabel(_selectedDay),
                      onTap: _pickDay,
                    ),
                    const SizedBox(height: 18),
                    _LastRecordedCard(entry: latest),
                    const SizedBox(height: 22),
                    const Text(
                      'Reading history',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: CircularProgressIndicator(color: _kMagenta),
                        ),
                      )
                    else if (_logs.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _kBorder),
                        ),
                        child: const Text(
                          'No temperature readings yet.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: _kMuted,
                          ),
                        ),
                      )
                    else
                      for (final entry in _logs) ...[
                        _HistoryRow(
                          entry: entry,
                          onTap: () => _openLog(existing: entry),
                        ),
                        const SizedBox(height: 10),
                      ],
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: () => _openLog(),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text(
                      'Log temperature',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: _kMagenta,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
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

class _TempHeader extends StatelessWidget {
  const _TempHeader({required this.title});

  final String title;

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
                fontSize: 18,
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
          ],
        ),
      ),
    );
  }
}

class _DateFilterBar extends StatelessWidget {
  const _DateFilterBar({required this.label, required this.onTap});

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
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Image.asset(_kCalendar, width: 20, height: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: _kText,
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

class _LastRecordedCard extends StatelessWidget {
  const _LastRecordedCard({required this.entry});

  final _TempEntry? entry;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Image.asset(_kHero, width: 132, height: 132, fit: BoxFit.contain),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Last recorded',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _kMuted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                entry == null ? '— °C' : '${entry!.tempC.toStringAsFixed(1)}°C',
                style: const TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: _kText,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 8),
              if (entry != null) ...[
                Row(
                  children: [
                    Image.asset(_kClock, width: 16, height: 16),
                    const SizedBox(width: 6),
                    Text(
                      _formatTime(entry!.when),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: _kText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Image.asset(_kThermo, width: 16, height: 16),
                    const SizedBox(width: 6),
                    Text(
                      entry!.method ?? 'Underarm',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: _kText,
                      ),
                    ),
                  ],
                ),
              ] else
                const Text(
                  'No reading for this day',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _kMuted,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.entry, required this.onTap});

  final _TempEntry entry;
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
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${entry.tempC.toStringAsFixed(1)}°C',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Image.asset(_kClock, width: 14, height: 14),
                        const SizedBox(width: 4),
                        Text(
                          _historyWhen(entry.when),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _kMuted,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Image.asset(_kThermo, width: 14, height: 14),
                        const SizedBox(width: 4),
                        Text(
                          entry.method ?? 'Underarm',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _kMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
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

class LogTemperatureScreen extends StatefulWidget {
  const LogTemperatureScreen({super.key, this.existing, this.initialDay});

  final Map<String, dynamic>? existing;
  final DateTime? initialDay;

  @override
  State<LogTemperatureScreen> createState() => _LogTemperatureScreenState();
}

class _LogTemperatureScreenState extends State<LogTemperatureScreen> {
  static const _journeyId = 'new_mother';

  late DateTime _at;
  late double _tempC;
  bool _celsius = true;
  String _method = 'Underarm';
  final _notesCtrl = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      final parsed = _TempEntry.fromMap(existing);
      _at = parsed.when;
      _tempC = parsed.tempC;
      final method = parsed.method ?? 'Underarm';
      _method = method == 'Underarm' ? 'Underarm' : 'Other';
      _notesCtrl.text = parsed.note ?? '';
    } else {
      final now = DateTime.now();
      final day = widget.initialDay ?? now;
      _at = DateTime(day.year, day.month, day.day, now.hour, now.minute);
      _tempC = 36.8;
    }
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  double get _displayTemp {
    final value = _celsius ? _tempC : (_tempC * 9 / 5) + 32;
    return double.parse(value.toStringAsFixed(1));
  }

  void _nudge(double delta) {
    setState(() {
      if (_celsius) {
        _tempC = double.parse(
          (_tempC + delta).clamp(34.0, 42.0).toStringAsFixed(1),
        );
      } else {
        final currentF = double.parse(
          ((_tempC * 9 / 5) + 32).toStringAsFixed(1),
        );
        final f = (currentF + delta).clamp(93.2, 107.6);
        _tempC = ((f - 32) * 5 / 9).clamp(34.0, 42.0);
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _at,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked == null) return;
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
    );
    if (picked == null) return;
    setState(() {
      _at = DateTime(_at.year, _at.month, _at.day, picked.hour, picked.minute);
    });
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final entry = <String, dynamic>{
      'id':
          widget.existing?['id']?.toString() ??
          'temp_${_at.millisecondsSinceEpoch}',
      'tempC': double.parse(_tempC.toStringAsFixed(1)),
      'createdAtMs': _at.millisecondsSinceEpoch,
      'dateKey': UserRepository.dailyTaskDateKey(_at),
      'method': _method,
      'note': _notesCtrl.text.trim(),
    };
    try {
      if (widget.existing == null) {
        await UserRepository.instance.addBabyTempLog(
          journeyId: _journeyId,
          entry: entry,
        );
      } else {
        await UserRepository.instance.updateBabyTempLog(
          journeyId: _journeyId,
          entry: entry,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _delete() async {
    final id = widget.existing?['id']?.toString();
    if (id == null) return;
    setState(() => _saving = true);
    try {
      await UserRepository.instance.deleteBabyTempLog(
        journeyId: _journeyId,
        entryId: id,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final notesLen = _notesCtrl.text.characters.length;
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _TempHeader(
              title: widget.existing == null
                  ? 'Log temperature'
                  : 'Edit temperature',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _kBorder),
                    ),
                    child: Column(
                      children: [
                        _PickerRow(
                          icon: _kCalendar,
                          label: 'Date',
                          value: _dateLabel(_at),
                          onTap: _pickDate,
                        ),
                        const Divider(height: 1, color: _kBorder),
                        _PickerRow(
                          icon: _kClock,
                          label: 'Time',
                          value: _formatTime(_at),
                          onTap: _pickTime,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Temperature',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 10, 8, 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _kBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _displayTemp.toStringAsFixed(1),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              color: _kText,
                            ),
                          ),
                        ),
                        Column(
                          children: [
                            IconButton(
                              onPressed: () => _nudge(0.1),
                              icon: const Icon(
                                Icons.keyboard_arrow_up_rounded,
                                color: _kText,
                              ),
                            ),
                            IconButton(
                              onPressed: () => _nudge(-0.1),
                              icon: const Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: _kText,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: _UnitChip(
                          label: '°C',
                          selected: _celsius,
                          onTap: () => setState(() => _celsius = true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _UnitChip(
                          label: '°F',
                          selected: !_celsius,
                          onTap: () => setState(() => _celsius = false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Measurement method',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _MethodChip(
                          label: 'Underarm',
                          selected: _method == 'Underarm',
                          onTap: () => setState(() => _method = 'Underarm'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MethodChip(
                          label: 'Other',
                          selected: _method == 'Other',
                          onTap: () => setState(() => _method = 'Other'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Notes ',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: _kText,
                          ),
                        ),
                        TextSpan(
                          text: '(optional)',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: _kMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _kBorder),
                    ),
                    child: TextField(
                      controller: _notesCtrl,
                      maxLength: 200,
                      maxLines: 4,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        hintText:
                            'Add any details, e.g. how it was measured...',
                        hintStyle: TextStyle(color: _kMuted),
                        border: InputBorder.none,
                        counterText: '',
                        contentPadding: EdgeInsets.fromLTRB(14, 12, 14, 8),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4, right: 4),
                      child: Text(
                        '$notesLen/200',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _kMuted,
                        ),
                      ),
                    ),
                  ),
                  if (widget.existing != null) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _saving ? null : _delete,
                      child: const Text(
                        'Delete reading',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: _kMagenta,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: _kMagenta,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    child: Text(
                      _saving ? 'Saving...' : 'Save temperature',
                      style: const TextStyle(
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

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
        child: Row(
          children: [
            Image.asset(icon, width: 22, height: 22),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: _kText,
              ),
            ),
            const Spacer(),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _kText,
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: _kMuted),
          ],
        ),
      ),
    );
  }
}

class _UnitChip extends StatelessWidget {
  const _UnitChip({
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
      color: selected ? _kMagenta : Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? _kMagenta : _kBorder),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : _kText,
            ),
          ),
        ),
      ),
    );
  }
}

class _MethodChip extends StatelessWidget {
  const _MethodChip({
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
      color: selected ? const Color(0xFFF8E4EC) : Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? _kMagenta : _kBorder),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (selected) ...[
                const Icon(Icons.check_rounded, size: 16, color: _kMagenta),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: selected ? _kMagenta : _kText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
