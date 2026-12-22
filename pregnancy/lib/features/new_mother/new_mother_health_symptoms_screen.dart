import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_baby_temperature_screen.dart';
import 'new_mother_care_guides_screen.dart';
import 'new_mother_postpartum_checkup_screen.dart';

const _kBg = Color(0xFFFFF5F7);
const _kPage = Color(0xFFFFF5F7);
const _kBorder = Color(0xFFF0D5DE);
const _kText = Color(0xFF2C2430);
const _kMuted = Color(0xFF8A7A84);
const _kMagenta = Color(0xFFC24D7F);
const _kSelected = Color(0xFFC24D7F);
const _kHero = 'assets/images/health_baby_hero.jpg';
const _kCalendar = 'assets/images/health_icon_calendar.png';
const _kClock = 'assets/images/health_icon_clock.png';
const _kCross = 'assets/images/health_icon_cross.png';
const _kClipboard = 'assets/images/health_icon_clipboard.png';
const _kThermo = 'assets/images/health_icon_thermo.png';
const _kStethoscope = 'assets/images/health_icon_stethoscope.png';
const _kBook = 'assets/images/health_icon_book.png';
const _kNose = 'assets/images/health_icon_nose.png';
const _kNotes = 'assets/images/temp_icon_notes.png';
const _kPencil = 'assets/images/temp_icon_pencil.png';
const _kTrash = 'assets/images/temp_icon_trash.png';
const _kStethoscopeArt = 'assets/images/health_record_stethoscope.jpg';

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

const _symptoms = [
  'Cough',
  'Runny nose',
  'Rash',
  'Vomiting',
  'Diarrhea',
  'Other',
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

String _recordWhen(DateTime d) => '${_dayWord(d)} ${_formatTime(d)}';

String _ageLabel(int daysPostpartum) {
  final days = daysPostpartum.clamp(0, 9999);
  if (days < 14) return days == 1 ? '1 day old' : '$days days old';
  if (days < 60) {
    final weeks = (days / 7).floor();
    return weeks == 1 ? '1 week old' : '$weeks weeks old';
  }
  final months = (days / 30).floor().clamp(1, 36);
  return months == 1 ? '1 month old' : '$months months old';
}

DateTime? _entryWhen(Map<String, dynamic> e) {
  final ms =
      (e['dateMs'] as num?)?.toInt() ?? (e['createdAtMs'] as num?)?.toInt();
  if (ms == null || ms <= 0) return null;
  return DateTime.fromMillisecondsSinceEpoch(ms);
}

String _symptomIcon(String title) {
  final key = title.toLowerCase();
  if (key.contains('nose') || key.contains('cold') || key.contains('cough')) {
    return _kNose;
  }
  if (key.contains('temp') || key.contains('fever')) return _kThermo;
  return _kClipboard;
}

/// Baby Health & Symptoms hub.
class NewMotherHealthSymptomsScreen extends StatefulWidget {
  const NewMotherHealthSymptomsScreen({
    super.key,
    this.babyName = 'Baby',
    this.daysPostpartum = 14,
  });

  final String babyName;
  final int daysPostpartum;

  @override
  State<NewMotherHealthSymptomsScreen> createState() =>
      _NewMotherHealthSymptomsScreenState();
}

class _HealthRecord {
  const _HealthRecord({
    required this.id,
    required this.title,
    required this.when,
    required this.kind,
    required this.raw,
  });

  final String id;
  final String title;
  final DateTime when;
  final String kind;
  final Map<String, dynamic> raw;

  bool get isTemp => kind == 'temp';
}

class _NewMotherHealthSymptomsScreenState
    extends State<NewMotherHealthSymptomsScreen> {
  static const _journeyId = 'new_mother';
  static const _toolType = 'baby_illness_log';

  bool _loading = true;
  List<_HealthRecord> _records = const [];

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  Future<void> _open(Widget page) {
    return Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _load() async {
    try {
      final symptoms = await UserRepository.instance.getProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
      );
      final temps = await UserRepository.instance.getBabyTempLogs(
        journeyId: _journeyId,
      );
      final records = <_HealthRecord>[];
      for (final item in symptoms) {
        final when = _entryWhen(item) ?? DateTime.now();
        final title = (item['symptom'] ?? item['title'] ?? 'Symptom')
            .toString();
        records.add(
          _HealthRecord(
            id: item['id']?.toString() ?? title,
            title: title,
            when: when,
            kind: 'symptom',
            raw: Map<String, dynamic>.from(item),
          ),
        );
      }
      final entries = (temps['entries'] as List?) ?? const [];
      for (final item in entries) {
        if (item is! Map) continue;
        final map = Map<String, dynamic>.from(item);
        final when = _entryWhen(map) ?? DateTime.now();
        final temp = (map['tempC'] as num?)?.toDouble();
        records.add(
          _HealthRecord(
            id: map['id']?.toString() ?? 'temp',
            title: temp == null
                ? 'Temperature'
                : 'Temperature ${temp.toStringAsFixed(1)}°C',
            when: when,
            kind: 'temp',
            raw: map,
          ),
        );
      }
      records.sort((a, b) => b.when.compareTo(a.when));
      if (!mounted) return;
      setState(() {
        _records = records;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _logSymptom() async {
    final saved = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const LogSymptomScreen()));
    if (saved == true) await _load();
  }

  Future<void> _openRecord(_HealthRecord record) async {
    if (record.isTemp) {
      await _open(NewMotherBabyTemperatureScreen(babyName: widget.babyName));
      await _load();
      return;
    }
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            SymptomDetailsScreen(record: record.raw, babyName: widget.babyName),
      ),
    );
    if (changed == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final recent = _records.take(3).toList();
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            const _ScreenHeader(title: 'Health & Symptoms'),
            Expanded(
              child: RefreshIndicator(
                color: _kMagenta,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 28),
                  children: [
                    _HeroBanner(ageLabel: _ageLabel(widget.daysPostpartum)),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _HelpCard(
                            onTap: () => _open(
                              _WhenToSeeDoctorScreen(babyName: widget.babyName),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _ActionCard(
                                  icon: _kClipboard,
                                  label: 'Log symptom',
                                  onTap: _logSymptom,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _ActionCard(
                                  icon: _kThermo,
                                  label: 'Temperature',
                                  onTap: () async {
                                    await _open(
                                      NewMotherBabyTemperatureScreen(
                                        babyName: widget.babyName,
                                      ),
                                    );
                                    await _load();
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _ActionCard(
                                  icon: _kStethoscope,
                                  label: 'Checkups',
                                  onTap: () => _open(
                                    NewMotherPostpartumCheckupScreen(
                                      daysPostpartum: widget.daysPostpartum,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _ActionCard(
                                  icon: _kBook,
                                  label: 'Care guides',
                                  onTap: () => _open(
                                    NewMotherCareGuidesScreen(
                                      babyName: widget.babyName,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          const Text(
                            'Recent health records',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: _kText,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (_loading)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: _kMagenta,
                                ),
                              ),
                            )
                          else if (recent.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: _kBorder),
                              ),
                              child: const Text(
                                'No health records yet. Log a symptom or temperature to see it here.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: _kMuted,
                                ),
                              ),
                            )
                          else
                            for (final record in recent) ...[
                              _RecordRow(
                                record: record,
                                onTap: () => _openRecord(record),
                              ),
                              const SizedBox(height: 10),
                            ],
                          const SizedBox(height: 4),
                          _HistoryLink(
                            onTap: () async {
                              await _open(
                                _HealthHistoryScreen(
                                  babyName: widget.babyName,
                                  records: _records,
                                ),
                              );
                              await _load();
                            },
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

class _ScreenHeader extends StatelessWidget {
  const _ScreenHeader({required this.title});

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

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.ageLabel});

  final String ageLabel;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: _kBg,
      child: SizedBox(
        height: 168,
        width: double.infinity,
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                _kHero,
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
              ),
            ),
            Positioned(
              left: 16,
              top: 18,
              child: Container(
                padding: const EdgeInsets.fromLTRB(10, 7, 12, 7),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14000000),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(_kCalendar, width: 16, height: 16),
                    const SizedBox(width: 6),
                    Text(
                      ageLabel,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _kMagenta,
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

class _HelpCard extends StatelessWidget {
  const _HelpCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFF0F4),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFF3D0DC)),
          ),
          child: Row(
            children: [
              Image.asset(_kCross, width: 36, height: 36),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Worried about your baby?',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Get medical help',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _kMuted,
                      ),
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

class _ActionCard extends StatelessWidget {
  const _ActionCard({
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
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 108,
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Image.asset(icon, width: 34, height: 34),
                  const Spacer(),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: _kMuted,
                  ),
                ],
              ),
              const Spacer(),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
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

class _RecordRow extends StatelessWidget {
  const _RecordRow({required this.record, required this.onTap});

  final _HealthRecord record;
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
          padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Image.asset(
                record.isTemp ? _kThermo : _symptomIcon(record.title),
                width: 28,
                height: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      record.title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _recordWhen(record.when),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: _kMuted,
                      ),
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

class _HistoryLink extends StatelessWidget {
  const _HistoryLink({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFF0F4),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF3D0DC)),
          ),
          child: const Row(
            children: [
              Expanded(
                child: Text(
                  'View history',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: _kMagenta,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: _kMagenta),
            ],
          ),
        ),
      ),
    );
  }
}

class LogSymptomScreen extends StatefulWidget {
  const LogSymptomScreen({super.key, this.existing});

  final Map<String, dynamic>? existing;

  @override
  State<LogSymptomScreen> createState() => _LogSymptomScreenState();
}

class _LogSymptomScreenState extends State<LogSymptomScreen> {
  static const _journeyId = 'new_mother';
  static const _toolType = 'baby_illness_log';

  late DateTime _loggedAt;
  late DateTime _onsetAt;
  String? _symptom;
  final _otherCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final now = DateTime.now();
    _loggedAt = _entryWhen(existing ?? const {}) ?? now;
    final onsetMs = (existing?['onsetDateMs'] as num?)?.toInt();
    _onsetAt = onsetMs == null || onsetMs <= 0
        ? _loggedAt
        : DateTime.fromMillisecondsSinceEpoch(onsetMs);
    final title = (existing?['symptom'] ?? existing?['title'] ?? '').toString();
    if (title.isNotEmpty) {
      if (_symptoms.contains(title)) {
        _symptom = title;
      } else {
        _symptom = 'Other';
        _otherCtrl.text = title;
      }
    }
    _notesCtrl.text = (existing?['note'] ?? '').toString();
  }

  @override
  void dispose() {
    _otherCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool onset}) async {
    final current = onset ? _onsetAt : _loggedAt;
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked == null) return;
    setState(() {
      final next = DateTime(
        picked.year,
        picked.month,
        picked.day,
        current.hour,
        current.minute,
      );
      if (onset) {
        _onsetAt = next;
      } else {
        _loggedAt = next;
      }
    });
  }

  Future<void> _pickTime({required bool onset}) async {
    final current = onset ? _onsetAt : _loggedAt;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (picked == null) return;
    setState(() {
      final next = DateTime(
        current.year,
        current.month,
        current.day,
        picked.hour,
        picked.minute,
      );
      if (onset) {
        _onsetAt = next;
      } else {
        _loggedAt = next;
      }
    });
  }

  String? get _resolvedSymptom {
    final selected = _symptom;
    if (selected == null) return null;
    if (selected == 'Other') {
      final custom = _otherCtrl.text.trim();
      return custom.isEmpty ? null : custom;
    }
    return selected;
  }

  Future<void> _save() async {
    final symptom = _resolvedSymptom;
    if (symptom == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Select a symptom to save'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final items = await UserRepository.instance.getProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
      );
      final id =
          widget.existing?['id']?.toString() ??
          'symptom_${_loggedAt.millisecondsSinceEpoch}';
      final entry = <String, dynamic>{
        'id': id,
        'title': symptom,
        'symptom': symptom,
        'note': _notesCtrl.text.trim(),
        'done': true,
        'kind': 'baby_illness',
        'dateMs': _loggedAt.millisecondsSinceEpoch,
        'dateKey': UserRepository.dailyTaskDateKey(_loggedAt),
        'hour': _loggedAt.hour,
        'minute': _loggedAt.minute,
        'onsetDateMs': _onsetAt.millisecondsSinceEpoch,
        'onsetHour': _onsetAt.hour,
        'onsetMinute': _onsetAt.minute,
      };
      final next = [
        entry,
        ...items.where((e) => e['id']?.toString() != id),
      ].take(80).toList();
      await UserRepository.instance.saveProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
        items: next,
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
      backgroundColor: _kPage,
      body: SafeArea(
        child: Column(
          children: [
            _ScreenHeader(
              title: widget.existing == null ? 'Log symptom' : 'Edit symptom',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  _PickerCard(
                    children: [
                      _PickerRow(
                        icon: _kCalendar,
                        label: 'Date',
                        value: _dateLabel(_loggedAt),
                        onTap: () => _pickDate(onset: false),
                      ),
                      const Divider(height: 1, color: _kBorder),
                      _PickerRow(
                        icon: _kClock,
                        label: 'Time',
                        value: _formatTime(_loggedAt),
                        onTap: () => _pickTime(onset: false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Symptom',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final symptom in _symptoms)
                        _SymptomChip(
                          label: symptom,
                          selected: _symptom == symptom,
                          onTap: () => setState(() => _symptom = symptom),
                        ),
                    ],
                  ),
                  if (_symptom == 'Other') ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _otherCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Describe the symptom',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: _kBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: _kBorder),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  const Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Observations ',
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
                        hintText: 'Add any details you’ve noticed...',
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
                  const SizedBox(height: 12),
                  const Text(
                    'Onset (when it started)',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _PickerCard(
                    children: [
                      _PickerRow(
                        icon: _kCalendar,
                        label: 'Date',
                        value: _dateLabel(_onsetAt),
                        onTap: () => _pickDate(onset: true),
                      ),
                      const Divider(height: 1, color: _kBorder),
                      _PickerRow(
                        icon: _kClock,
                        label: 'Time',
                        value: _formatTime(_onsetAt),
                        onTap: () => _pickTime(onset: true),
                      ),
                    ],
                  ),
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
                      disabledBackgroundColor: const Color(0xFFE7B7C8),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    child: Text(
                      _saving ? 'Saving...' : 'Save symptom',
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

class _PickerCard extends StatelessWidget {
  const _PickerCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorder),
      ),
      child: Column(children: children),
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

class _SymptomChip extends StatelessWidget {
  const _SymptomChip({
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
      color: selected ? _kSelected : Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? _kSelected : _kBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (selected) ...[
                const Icon(Icons.check_rounded, size: 16, color: Colors.white),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : _kText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SymptomDetailsScreen extends StatefulWidget {
  const SymptomDetailsScreen({
    super.key,
    required this.record,
    this.babyName = 'Baby',
  });

  final Map<String, dynamic> record;
  final String babyName;

  @override
  State<SymptomDetailsScreen> createState() => _SymptomDetailsScreenState();
}

class _SymptomDetailsScreenState extends State<SymptomDetailsScreen> {
  late Map<String, dynamic> _record;

  @override
  void initState() {
    super.initState();
    _record = Map<String, dynamic>.from(widget.record);
  }

  Future<void> _reload() async {
    final id = _record['id']?.toString();
    if (id == null) return;
    final items = await UserRepository.instance.getProfileToolItems(
      journeyId: 'new_mother',
      toolType: 'baby_illness_log',
    );
    for (final item in items) {
      if (item['id']?.toString() == id) {
        if (!mounted) return;
        setState(() => _record = Map<String, dynamic>.from(item));
        return;
      }
    }
  }

  Future<void> _edit() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => LogSymptomScreen(existing: _record)),
    );
    if (saved == true) await _reload();
  }

  Future<void> _delete() async {
    final id = _record['id']?.toString();
    if (id == null) return;
    final items = await UserRepository.instance.getProfileToolItems(
      journeyId: 'new_mother',
      toolType: 'baby_illness_log',
    );
    await UserRepository.instance.saveProfileToolItems(
      journeyId: 'new_mother',
      toolType: 'baby_illness_log',
      items: items.where((e) => e['id']?.toString() != id).toList(),
    );
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final title = (_record['symptom'] ?? _record['title'] ?? 'Symptom')
        .toString();
    final note = (_record['note'] ?? '').toString();
    final logged = _entryWhen(_record);
    final onsetMs = (_record['onsetDateMs'] as num?)?.toInt();
    final onset = onsetMs == null || onsetMs <= 0
        ? logged
        : DateTime.fromMillisecondsSinceEpoch(onsetMs);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(true);
      },
      child: Scaffold(
        backgroundColor: _kPage,
        body: SafeArea(
          child: Column(
            children: [
              const _ScreenHeader(title: 'Health record'),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF8E4EC),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Image.asset(
                            _symptomIcon(title),
                            width: 34,
                            height: 34,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: _kText,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                logged == null
                                    ? 'Saved'
                                    : '${_dateLabel(logged)}  ·  ${_formatTime(logged)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _kMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _RecordInfoCard(
                      icon: _kCalendar,
                      label: 'Onset',
                      value: onset == null
                          ? 'Not set'
                          : '${_dateLabel(onset)}  ·  ${_formatTime(onset)}',
                    ),
                    const SizedBox(height: 10),
                    _RecordInfoCard(
                      icon: _kNotes,
                      label: 'Notes',
                      value: note.isEmpty ? 'No notes added' : note,
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 92,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          const Positioned(
                            left: 0,
                            top: 8,
                            child: Text(
                              'Need guidance?',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: _kText,
                              ),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            top: -8,
                            child: Image.asset(
                              _kStethoscopeArt,
                              width: 88,
                              height: 88,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _ActionRow(
                      label: 'When to contact a healthcare\nprofessional',
                      labelColor: _kMagenta,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => _WhenToSeeDoctorScreen(
                              babyName: widget.babyName,
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 10),
                    _ActionRow(
                      icon: _kPencil,
                      label: 'Edit record',
                      onTap: _edit,
                    ),
                    const SizedBox(height: 10),
                    _ActionRow(
                      icon: _kTrash,
                      label: 'Delete record',
                      onTap: _delete,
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

class _RecordInfoCard extends StatelessWidget {
  const _RecordInfoCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final String icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(icon, width: 22, height: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: _kText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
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

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.label,
    required this.onTap,
    this.icon,
    this.labelColor = _kText,
  });

  final String? icon;
  final String label;
  final Color labelColor;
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
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Image.asset(icon!, width: 22, height: 22),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: labelColor,
                    height: 1.25,
                  ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: labelColor),
            ],
          ),
        ),
      ),
    );
  }
}

class _HealthHistoryScreen extends StatelessWidget {
  const _HealthHistoryScreen({required this.babyName, required this.records});

  final String babyName;
  final List<_HealthRecord> records;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kPage,
      body: SafeArea(
        child: Column(
          children: [
            const _ScreenHeader(title: 'Health history'),
            Expanded(
              child: records.isEmpty
                  ? const Center(
                      child: Text(
                        'No health records yet.',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _kMuted,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: records.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final record = records[index];
                        return _RecordRow(
                          record: record,
                          onTap: () async {
                            if (record.isTemp) {
                              await Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      NewMotherBabyTemperatureScreen(
                                        babyName: babyName,
                                      ),
                                ),
                              );
                              return;
                            }
                            final changed = await Navigator.of(context)
                                .push<bool>(
                                  MaterialPageRoute(
                                    builder: (_) => SymptomDetailsScreen(
                                      record: record.raw,
                                      babyName: babyName,
                                    ),
                                  ),
                                );
                            if (changed == true && context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WhenToSeeDoctorScreen extends StatelessWidget {
  const _WhenToSeeDoctorScreen({required this.babyName});

  final String babyName;

  @override
  Widget build(BuildContext context) {
    final signs = [
      'Fever in a baby under 3 months',
      'Difficulty breathing, flaring nostrils, or bluish lips',
      'Won’t wake to feed or is unusually hard to rouse',
      'Fewer wet diapers / signs of dehydration',
      'Seizure, stiff neck, or purple/red rash that doesn’t blanch',
      'Forceful/green vomiting or blood in stool',
    ];

    return Scaffold(
      backgroundColor: _kPage,
      body: SafeArea(
        child: Column(
          children: [
            const _ScreenHeader(title: 'When to See a Doctor'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0E8),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFF0C8B0)),
                    ),
                    child: Text(
                      'If you’re worried about $babyName, trust your instincts and seek care. '
                      'These are common urgent warning signs:',
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final s in signs) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.ringPink),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: Color(0xFFE07A4A),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              s,
                              style: const TextStyle(
                                fontSize: 13.5,
                                height: 1.4,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
