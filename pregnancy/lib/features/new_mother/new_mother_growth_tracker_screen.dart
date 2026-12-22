import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/models/app_user_profile.dart';
import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/doctor_share.dart';

const _kBg = Color(0xFFFFF5F7);
const _kBorder = Color(0xFFF0D5DE);
const _kText = Color(0xFF2C2430);
const _kMuted = Color(0xFF8A7A84);
const _kJourneyId = 'new_mother';

const _kWeightIcon = 'assets/images/growth_icon_weight.png';
const _kLengthIcon = 'assets/images/growth_icon_height.png';
const _kHeadIcon = 'assets/images/growth_icon_head.png';
const _kBabyFace = 'assets/images/new_mother_baby_face.png';
const _kDetailHero = 'assets/images/growth_detail_hero.png';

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

String _shortDate(DateTime d) => '${_months[d.month - 1]} ${d.day}';

String _formatTime(DateTime at) {
  final h = at.hour % 12 == 0 ? 12 : at.hour % 12;
  final m = at.minute.toString().padLeft(2, '0');
  final period = at.hour >= 12 ? 'PM' : 'AM';
  return '$h:$m $period';
}

String _rangeLabel(DateTime start, DateTime end) {
  if (start.year == end.year) {
    return '${_shortDate(start)}, ${start.year} – ${_shortDate(end)}, ${end.year}';
  }
  return '${_longDate(start)} – ${_longDate(end)}';
}

String _ageLabel(int days) {
  final safe = days.clamp(0, 9999);
  if (safe < 14) return safe == 1 ? '1 day old' : '$safe days old';
  if (safe < 60) {
    final weeks = (safe / 7).floor();
    return weeks == 1 ? '1 week old' : '$weeks weeks old';
  }
  final months = (safe / 30).floor().clamp(1, 36);
  return months == 1 ? '1 month old' : '$months months old';
}

DateTime? _readDate(dynamic raw) {
  if (raw is Timestamp) return raw.toDate();
  if (raw is DateTime) return raw;
  if (raw is String && raw.isNotEmpty) return DateTime.tryParse(raw);
  if (raw is int && raw > 0) return DateTime.fromMillisecondsSinceEpoch(raw);
  return null;
}

String _growthError(Object error) {
  try {
    return UserRepository.instance.messageFor(error);
  } catch (_) {
    return 'Could not update growth measurements.';
  }
}

String _formatWeight(double value) {
  final text = value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);
  return '$text kg';
}

String _formatCm(double value) {
  final text = value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);
  return '$text cm';
}

class GrowthRecord {
  const GrowthRecord({
    required this.at,
    required this.entryIds,
    this.weightKg,
    this.lengthCm,
    this.headCm,
    this.note = '',
  });

  final DateTime at;
  final List<String> entryIds;
  final double? weightKg;
  final double? lengthCm;
  final double? headCm;
  final String note;

  double? valueFor(String metric) => switch (metric) {
    'height' => lengthCm,
    'head' => headCm,
    _ => weightKg,
  };
}

List<GrowthRecord> _recordsFromEntries(List<Map<String, dynamic>> entries) {
  final grouped = <int, List<Map<String, dynamic>>>{};
  for (final entry in entries) {
    final ms = (entry['createdAtMs'] as num?)?.toInt() ?? 0;
    grouped.putIfAbsent(ms, () => []).add(entry);
  }
  final records = <GrowthRecord>[];
  for (final group in grouped.values) {
    double? weight;
    double? length;
    double? head;
    var note = '';
    final ids = <String>[];
    var at = DateTime.now();
    for (final entry in group) {
      final id = entry['id']?.toString() ?? '';
      if (id.isNotEmpty) ids.add(id);
      final ms = (entry['createdAtMs'] as num?)?.toInt() ?? 0;
      if (ms > 0) at = DateTime.fromMillisecondsSinceEpoch(ms);
      final value = (entry['value'] as num?)?.toDouble();
      final metric = entry['metric']?.toString() ?? 'weight';
      if (value != null && value > 0) {
        if (metric == 'height') {
          length = value;
        } else if (metric == 'head') {
          head = value;
        } else {
          weight = value;
        }
      }
      final entryNote = entry['note']?.toString().trim() ?? '';
      if (note.isEmpty && entryNote.isNotEmpty) note = entryNote;
    }
    if (weight == null && length == null && head == null) continue;
    records.add(
      GrowthRecord(
        at: at,
        entryIds: ids,
        weightKg: weight,
        lengthCm: length,
        headCm: head,
        note: note,
      ),
    );
  }
  records.sort((a, b) => b.at.compareTo(a.at));
  return records;
}

class NewMotherGrowthTrackerScreen extends StatefulWidget {
  const NewMotherGrowthTrackerScreen({super.key, this.babyName = 'Baby'});

  final String babyName;

  @override
  State<NewMotherGrowthTrackerScreen> createState() =>
      _NewMotherGrowthTrackerScreenState();
}

class _NewMotherGrowthTrackerScreenState
    extends State<NewMotherGrowthTrackerScreen> {
  bool _loading = true;
  int _metric = 0;
  List<Map<String, dynamic>> _entries = [];
  late String _babyName = widget.babyName;
  int? _daysOld;

  static const _metrics = ['weight', 'height', 'head'];
  static const _metricLabels = ['Weight', 'Length', 'Head'];

  String get _metricId => _metrics[_metric];

  List<GrowthRecord> get _records => _recordsFromEntries(_entries);

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_kJourneyId);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final repo = UserRepository.instance;
      final results = await Future.wait([
        repo.getBabyGrowthLogs(journeyId: _kJourneyId),
        repo.getProfile(),
        repo.hydrateLocalFromJourney(_kJourneyId),
      ]);
      final data = results[0] as Map<String, dynamic>;
      final profile = results[1] as AppUserProfile?;
      final journey = results[2] as Map<String, dynamic>?;

      var name = widget.babyName.trim().isNotEmpty
          ? widget.babyName.trim()
          : 'Baby';
      final profileBaby = profile?.babyName?.trim();
      if (profileBaby != null && profileBaby.isNotEmpty) name = profileBaby;

      DateTime? delivery;
      int? days;
      if (journey != null) {
        final personalize = journey['personalize'];
        if (personalize is Map) {
          final map = Map<String, dynamic>.from(personalize);
          final bn = map['babyName']?.toString().trim();
          if (bn != null && bn.isNotEmpty) name = bn;
          delivery = _readDate(map['deliveryDate']) ?? delivery;
        }
        final dates = journey['dates'];
        if (dates is Map) {
          delivery = _readDate(dates['deliveryDate']) ?? delivery;
        }
        final jDays = journey['daysPostpartum'];
        if (jDays is num && jDays >= 0) days = jDays.round();
        final jBaby = journey['babyName']?.toString().trim();
        if (jBaby != null && jBaby.isNotEmpty) name = jBaby;
      }
      if (delivery != null) {
        final today = DateTime.now();
        days = DateTime(today.year, today.month, today.day)
            .difference(DateTime(delivery.year, delivery.month, delivery.day))
            .inDays;
      }

      final list = ((data['entries'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (!mounted) return;
      setState(() {
        _babyName = name;
        _daysOld = days;
        _entries = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  double? _latestValue(String metric) {
    for (final entry in _entries) {
      if (entry['metric']?.toString() != metric) continue;
      final value = (entry['value'] as num?)?.toDouble();
      if (value != null && value > 0) return value;
    }
    return null;
  }

  Future<void> _syncLatestToProfile() async {
    try {
      final patch = <String, dynamic>{};
      final weight = _latestValue('weight');
      final length = _latestValue('height');
      if (weight != null) patch['babyWeightKg'] = weight;
      if (length != null) patch['babyHeightCm'] = length;
      if (patch.isEmpty) return;
      await UserRepository.instance.savePersonalize(
        journeyId: _kJourneyId,
        personalize: patch,
        babyName: _babyName.trim().isEmpty ? null : _babyName.trim(),
      );
    } catch (_) {}
  }

  DoctorReport _doctorReport() {
    final records = _records;
    return DoctorReport(
      title: 'Baby growth log',
      clinicalFocus: 'Parent-reported weight, length, and head circumference.',
      summary: [
        DoctorKv('Baby', _babyName),
        DoctorKv(
          'Latest weight',
          _latestValue('weight') == null
              ? '—'
              : _formatWeight(_latestValue('weight')!),
        ),
        DoctorKv(
          'Latest length',
          _latestValue('height') == null
              ? '—'
              : _formatCm(_latestValue('height')!),
        ),
        DoctorKv(
          'Latest head',
          _latestValue('head') == null ? '—' : _formatCm(_latestValue('head')!),
        ),
      ],
      sections: [
        if (records.isEmpty)
          const DoctorSection(
            title: 'Data',
            paragraphs: ['No growth measurements were saved.'],
          )
        else
          DoctorSection(
            title: 'Measurements',
            tableHeaders: const ['When', 'Weight', 'Length', 'Head', 'Note'],
            tableRows: [
              for (final record in records.take(40))
                [
                  '${_longDate(record.at)} ${_formatTime(record.at)}',
                  record.weightKg == null
                      ? '—'
                      : _formatWeight(record.weightKg!),
                  record.lengthCm == null ? '—' : _formatCm(record.lengthCm!),
                  record.headCm == null ? '—' : _formatCm(record.headCm!),
                  record.note.isEmpty ? '—' : record.note,
                ],
            ],
          ),
      ],
    );
  }

  Future<void> _openAdd({GrowthRecord? existing}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddGrowthMeasurementScreen(existing: existing),
      ),
    );
    if (saved == true && mounted) {
      await _load();
      await _syncLatestToProfile();
    }
  }

  Future<void> _openHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GrowthHistoryScreen(babyName: _babyName),
      ),
    );
    if (mounted) {
      await _load();
      await _syncLatestToProfile();
    }
  }

  @override
  Widget build(BuildContext context) {
    final records = _records;
    final latestWeight = _latestValue('weight');
    final latestLength = _latestValue('height');
    final latestHead = _latestValue('head');
    final chartRecords = [
      for (final record in records.reversed)
        if (record.valueFor(_metricId) != null) record,
    ];
    final chartPoints = chartRecords.length > 6
        ? chartRecords.sublist(chartRecords.length - 6)
        : chartRecords;
    final age = _daysOld == null ? null : _ageLabel(_daysOld!);
    final subtitle = age == null ? _babyName : '$_babyName · $age';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: _kBg,
        body: SafeArea(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.magenta),
                )
              : RefreshIndicator(
                  color: AppColors.magenta,
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    children: [
                      _GrowthHeader(
                        title: 'Baby Growth',
                        onShare: () => DoctorShare.present(
                          context,
                          subject: 'Baby growth log for my care team',
                          report: _doctorReport(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          ClipOval(
                            child: Image.asset(
                              _kBabyFace,
                              width: 46,
                              height: 46,
                              fit: BoxFit.cover,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              subtitle,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: _kText,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Latest measurements',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: _kText,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _LatestCard(
                              icon: _kWeightIcon,
                              label: 'Weight',
                              value: latestWeight == null
                                  ? '—'
                                  : _formatWeight(latestWeight),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _LatestCard(
                              icon: _kLengthIcon,
                              label: 'Length',
                              value: latestLength == null
                                  ? '—'
                                  : _formatCm(latestLength),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _LatestCard(
                              icon: _kHeadIcon,
                              label: 'Head',
                              value: latestHead == null
                                  ? '—'
                                  : _formatCm(latestHead),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          for (var i = 0; i < _metricLabels.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            Expanded(
                              child: _MetricTab(
                                label: _metricLabels[i],
                                selected: _metric == i,
                                onTap: () => setState(() => _metric = i),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 12),
                      _GrowthChartCard(
                        title: _metricId == 'weight'
                            ? 'Weight (kg)'
                            : _metricId == 'height'
                            ? 'Length (cm)'
                            : 'Head (cm)',
                        metric: _metricId,
                        records: chartPoints,
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _openHistory,
                          child: const Text(
                            'View history >',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.magenta,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: () => _openAdd(),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text(
                            'Add measurement',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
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
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class AddGrowthMeasurementScreen extends StatefulWidget {
  const AddGrowthMeasurementScreen({super.key, this.existing});

  final GrowthRecord? existing;

  @override
  State<AddGrowthMeasurementScreen> createState() =>
      _AddGrowthMeasurementScreenState();
}

class _AddGrowthMeasurementScreenState
    extends State<AddGrowthMeasurementScreen> {
  late DateTime _date;
  late final TextEditingController _weightCtrl;
  late final TextEditingController _lengthCtrl;
  late final TextEditingController _headCtrl;
  late final TextEditingController _notesCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final at = existing?.at ?? DateTime.now();
    _date = DateTime(at.year, at.month, at.day);
    _weightCtrl = TextEditingController(
      text: existing?.weightKg == null ? '' : _plain(existing!.weightKg!),
    );
    _lengthCtrl = TextEditingController(
      text: existing?.lengthCm == null ? '' : _plain(existing!.lengthCm!),
    );
    _headCtrl = TextEditingController(
      text: existing?.headCm == null ? '' : _plain(existing!.headCm!),
    );
    _notesCtrl = TextEditingController(text: existing?.note ?? '');
  }

  String _plain(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);

  @override
  void dispose() {
    _weightCtrl.dispose();
    _lengthCtrl.dispose();
    _headCtrl.dispose();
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

  double? _parse(String raw) {
    final text = raw.trim().replaceAll(',', '.');
    if (text.isEmpty) return null;
    return double.tryParse(text);
  }

  Future<void> _save() async {
    final weight = _parse(_weightCtrl.text);
    final length = _parse(_lengthCtrl.text);
    final head = _parse(_headCtrl.text);
    if (_weightCtrl.text.trim().isNotEmpty && weight == null ||
        _lengthCtrl.text.trim().isNotEmpty && length == null ||
        _headCtrl.text.trim().isNotEmpty && head == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter valid measurement numbers')),
      );
      return;
    }
    if (weight == null && length == null && head == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one measurement')),
      );
      return;
    }
    if (weight != null && (weight < 1 || weight > 30)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Weight should be between 1 and 30 kg')),
      );
      return;
    }
    if (length != null && (length < 20 || length > 120)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Length should be between 20 and 120 cm')),
      );
      return;
    }
    if (head != null && (head < 20 || head > 70)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Head circumference should be between 20 and 70 cm'),
        ),
      );
      return;
    }

    final existing = widget.existing;
    final now = DateTime.now();
    final takenAt =
        existing != null &&
            existing.at.year == _date.year &&
            existing.at.month == _date.month &&
            existing.at.day == _date.day
        ? existing.at
        : DateTime(_date.year, _date.month, _date.day, now.hour, now.minute);
    final note = _notesCtrl.text.trim();
    final dateKey = UserRepository.dailyTaskDateKey(takenAt);

    setState(() => _saving = true);
    try {
      if (existing != null) {
        for (final id in existing.entryIds) {
          await UserRepository.instance.deleteBabyGrowthLog(
            journeyId: _kJourneyId,
            entryId: id,
          );
        }
      }
      Future<void> add(String metric, double value) {
        return UserRepository.instance.addBabyGrowthLog(
          journeyId: _kJourneyId,
          entry: {
            'metric': metric,
            'value': value,
            'note': note,
            'createdAtMs': takenAt.millisecondsSinceEpoch,
            'dateKey': dateKey,
          },
        );
      }

      if (weight != null) await add('weight', weight);
      if (length != null) await add('height', length);
      if (head != null) await add('head', head);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_growthError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _GrowthHeader(
              title: editing ? 'Edit measurement' : 'Add measurement',
              subtitle: 'Enter the measurements you have.',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                children: [
                  _DateField(label: _longDate(_date), onTap: _pickDate),
                  const SizedBox(height: 14),
                  _MeasureField(
                    icon: _kWeightIcon,
                    label: 'Weight (optional)',
                    controller: _weightCtrl,
                    unit: 'kg',
                  ),
                  const SizedBox(height: 12),
                  _MeasureField(
                    icon: _kLengthIcon,
                    label: 'Length (optional)',
                    controller: _lengthCtrl,
                    unit: 'cm',
                  ),
                  const SizedBox(height: 12),
                  _MeasureField(
                    icon: _kHeadIcon,
                    label: 'Head circumference (optional)',
                    controller: _headCtrl,
                    unit: 'cm',
                  ),
                  const SizedBox(height: 12),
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
                    maxLength: 300,
                    decoration: _inputDecoration(
                      'Add a note (e.g. recorded at checkup)',
                    ),
                  ),
                  const SizedBox(height: 8),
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
                        _saving ? 'Saving…' : 'Save measurement',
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

class GrowthHistoryScreen extends StatefulWidget {
  const GrowthHistoryScreen({super.key, required this.babyName});

  final String babyName;

  @override
  State<GrowthHistoryScreen> createState() => _GrowthHistoryScreenState();
}

class _GrowthHistoryScreenState extends State<GrowthHistoryScreen> {
  late DateTime _end;
  late DateTime _start;
  bool _loading = true;
  List<GrowthRecord> _records = [];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _end = DateTime(now.year, now.month, now.day);
    _start = DateTime(now.year, now.month - 1, 1);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await UserRepository.instance.getBabyGrowthLogs(
        journeyId: _kJourneyId,
      );
      final entries = ((data['entries'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (!mounted) return;
      setState(() {
        _records = _recordsFromEntries(entries);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<GrowthRecord> get _visible {
    final end = DateTime(_end.year, _end.month, _end.day, 23, 59, 59);
    return [
      for (final record in _records)
        if (!record.at.isBefore(_start) && !record.at.isAfter(end)) record,
    ];
  }

  Future<void> _pickRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: _start, end: _end),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _start = DateTime(
        picked.start.year,
        picked.start.month,
        picked.start.day,
      );
      _end = DateTime(picked.end.year, picked.end.month, picked.end.day);
    });
  }

  Future<void> _openDetails(GrowthRecord record) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => GrowthMeasurementDetailsScreen(record: record),
      ),
    );
    if (changed == true && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _visible;
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            const _GrowthHeader(title: 'Growth history'),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: _DateField(
                label: _rangeLabel(_start, _end),
                onTap: _pickRange,
                showDateLabel: false,
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.magenta,
                      ),
                    )
                  : items.isEmpty
                  ? const Center(
                      child: Text(
                        'No measurements in this range.',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: _kMuted,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final record = items[index];
                        return _HistoryCard(
                          record: record,
                          onTap: () => _openDetails(record),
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

class GrowthMeasurementDetailsScreen extends StatelessWidget {
  const GrowthMeasurementDetailsScreen({super.key, required this.record});

  final GrowthRecord record;

  Future<void> _edit(BuildContext context) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddGrowthMeasurementScreen(existing: record),
      ),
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
          'Delete record?',
          style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
        ),
        content: const Text('Remove this growth measurement.'),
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
      for (final id in record.entryIds) {
        await UserRepository.instance.deleteBabyGrowthLog(
          journeyId: _kJourneyId,
          entryId: id,
        );
      }
      if (context.mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_growthError(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            const _GrowthHeader(title: 'Measurement details'),
            const SizedBox(height: 8),
            Text(
              _longDate(record.at),
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: _kText,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _formatTime(record.at),
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: _kMuted,
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: SizedBox(
                width: 280,
                child: AspectRatio(
                  aspectRatio: 1152 / 864,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final w = constraints.maxWidth;
                      final h = constraints.maxHeight;
                      return Stack(
                        children: [
                          Positioned.fill(
                            child: Image.asset(
                              _kDetailHero,
                              fit: BoxFit.contain,
                            ),
                          ),
                          if (record.weightKg != null)
                            Positioned(
                              left: w * 418 / 1152,
                              top: h * 476 / 864,
                              width: w * 198 / 1152,
                              height: h * 80 / 864,
                              child: Center(
                                child: Text(
                                  _formatWeight(record.weightKg!),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: _kText,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            _DetailRow(
              icon: _kWeightIcon,
              label: 'Weight',
              value: record.weightKg == null
                  ? '—'
                  : _formatWeight(record.weightKg!),
            ),
            const SizedBox(height: 8),
            _DetailRow(
              icon: _kLengthIcon,
              label: 'Length',
              value: record.lengthCm == null
                  ? '—'
                  : _formatCm(record.lengthCm!),
            ),
            const SizedBox(height: 8),
            _DetailRow(
              icon: _kHeadIcon,
              label: 'Head circumference',
              value: record.headCm == null ? '—' : _formatCm(record.headCm!),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _kBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Notes',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    record.note.isEmpty ? 'No notes added.' : record.note,
                    style: const TextStyle(
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                      color: _kMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: () => _edit(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.magenta,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Edit measurement',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 50,
              child: OutlinedButton(
                onPressed: () => _delete(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.magenta,
                  side: const BorderSide(color: _kBorder),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Delete record',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GrowthHeader extends StatelessWidget {
  const _GrowthHeader({required this.title, this.subtitle, this.onShare});

  final String title;
  final String? subtitle;
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 4, 0, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            color: _kText,
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _kText,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: _kMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onShare != null)
            IconButton(
              tooltip: 'Share with doctor',
              onPressed: onShare,
              icon: const Icon(Icons.ios_share_rounded, color: _kText),
            )
          else
            const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _LatestCard extends StatelessWidget {
  const _LatestCard({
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
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        children: [
          Image.asset(icon, width: 34, height: 34),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: _kMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: _kText,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTab extends StatelessWidget {
  const _MetricTab({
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
      color: selected ? AppColors.magenta : Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? AppColors.magenta : _kBorder),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : _kText,
            ),
          ),
        ),
      ),
    );
  }
}

class _GrowthChartCard extends StatelessWidget {
  const _GrowthChartCard({
    required this.title,
    required this.metric,
    required this.records,
  });

  final String title;
  final String metric;
  final List<GrowthRecord> records;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800, color: _kText),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 180,
            width: double.infinity,
            child: records.isEmpty
                ? const Center(
                    child: Text(
                      'No measurements yet',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _kMuted,
                      ),
                    ),
                  )
                : CustomPaint(
                    painter: _GrowthChartPainter(
                      metric: metric,
                      records: records,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _GrowthChartPainter extends CustomPainter {
  const _GrowthChartPainter({required this.metric, required this.records});

  final String metric;
  final List<GrowthRecord> records;

  @override
  void paint(Canvas canvas, Size size) {
    final values = [for (final record in records) record.valueFor(metric) ?? 0];
    if (values.isEmpty) return;
    var minV = values.reduce((a, b) => a < b ? a : b);
    var maxV = values.reduce((a, b) => a > b ? a : b);
    if ((maxV - minV).abs() < 0.2) {
      minV -= 0.5;
      maxV += 0.5;
    } else {
      final pad = (maxV - minV) * 0.25;
      minV -= pad;
      maxV += pad;
    }
    if (minV < 0) minV = 0;

    const left = 34.0;
    const bottom = 22.0;
    final chartWidth = size.width - left;
    final chartHeight = size.height - bottom;
    final grid = Paint()
      ..color = _kBorder
      ..strokeWidth = 1;

    for (var i = 0; i <= 4; i++) {
      final value = minV + (maxV - minV) * (4 - i) / 4;
      final y = chartHeight * i / 4;
      canvas.drawLine(Offset(left, y), Offset(size.width, y), grid);
      final label = metric == 'weight'
          ? value.toStringAsFixed(1)
          : value.toStringAsFixed(0);
      final text = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(fontSize: 9, color: _kMuted),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, Offset(0, y - text.height / 2));
    }

    Offset pointAt(int i) {
      final x = records.length == 1
          ? left + chartWidth / 2
          : left + i * chartWidth / (records.length - 1);
      final value = values[i];
      final y = chartHeight - ((value - minV) / (maxV - minV)) * chartHeight;
      return Offset(x, y);
    }

    final path = Path()..moveTo(pointAt(0).dx, pointAt(0).dy);
    for (var i = 1; i < records.length; i++) {
      path.lineTo(pointAt(i).dx, pointAt(i).dy);
    }
    final fill = Path.from(path)
      ..lineTo(pointAt(records.length - 1).dx, chartHeight)
      ..lineTo(pointAt(0).dx, chartHeight)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.magenta.withValues(alpha: 0.22),
            AppColors.magenta.withValues(alpha: 0.02),
          ],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.magenta
        ..strokeWidth = 2.4
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    for (var i = 0; i < records.length; i++) {
      final point = pointAt(i);
      canvas.drawCircle(point, 4, Paint()..color = AppColors.magenta);
      final valueText = metric == 'weight'
          ? values[i].toStringAsFixed(1)
          : values[i].toStringAsFixed(0);
      final valuePainter = TextPainter(
        text: TextSpan(
          text: valueText,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: _kText,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      valuePainter.paint(
        canvas,
        Offset(point.dx - valuePainter.width / 2, point.dy - 16),
      );
      final datePainter = TextPainter(
        text: TextSpan(
          text: _shortDate(records[i].at),
          style: const TextStyle(fontSize: 9, color: _kMuted),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      datePainter.paint(
        canvas,
        Offset(point.dx - datePainter.width / 2, chartHeight + 4),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _GrowthChartPainter oldDelegate) =>
      oldDelegate.records != records || oldDelegate.metric != metric;
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.record, required this.onTap});

  final GrowthRecord record;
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
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _longDate(record.at),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: _kText,
                          ),
                        ),
                        Text(
                          _formatTime(record.at),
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
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _MiniMetric(
                      icon: _kWeightIcon,
                      value: record.weightKg == null
                          ? '—'
                          : _formatWeight(record.weightKg!),
                    ),
                  ),
                  Expanded(
                    child: _MiniMetric(
                      icon: _kLengthIcon,
                      value: record.lengthCm == null
                          ? '—'
                          : _formatCm(record.lengthCm!),
                    ),
                  ),
                  Expanded(
                    child: _MiniMetric(
                      icon: _kHeadIcon,
                      value: record.headCm == null
                          ? '—'
                          : _formatCm(record.headCm!),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  const _MiniMetric({required this.icon, required this.value});

  final String icon;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Image.asset(icon, width: 22, height: 22),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800, color: _kText),
          ),
        ),
      ],
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.onTap,
    this.showDateLabel = true,
  });

  final String label;
  final VoidCallback onTap;
  final bool showDateLabel;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                size: 18,
                color: AppColors.magenta,
              ),
              const SizedBox(width: 10),
              if (showDateLabel)
                const Text(
                  'Date',
                  style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  textAlign: showDateLabel ? TextAlign.right : TextAlign.left,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _kText,
                  ),
                ),
              ),
              Icon(
                showDateLabel
                    ? Icons.chevron_right_rounded
                    : Icons.keyboard_arrow_down_rounded,
                color: _kMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MeasureField extends StatelessWidget {
  const _MeasureField({
    required this.icon,
    required this.label,
    required this.controller,
    required this.unit,
  });

  final String icon;
  final String label;
  final TextEditingController controller;
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(icon, width: 22, height: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _kText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
            ],
            decoration: _inputDecoration('').copyWith(
              suffixText: unit,
              suffixStyle: const TextStyle(
                fontWeight: FontWeight.w800,
                color: _kMuted,
              ),
            ),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _kText,
            ),
          ),
        ],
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

  final String icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          Image.asset(icon, width: 28, height: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: _kText,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w800, color: _kText),
          ),
        ],
      ),
    );
  }
}

InputDecoration _inputDecoration(String hint) {
  return InputDecoration(
    hintText: hint.isEmpty ? null : hint,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
