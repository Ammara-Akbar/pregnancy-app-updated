import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/doctor_share.dart';
import 'pregnant_needs_dates_gate.dart';

const _kBg = Color(0xFFFFF5F7);
const _kBorder = Color(0xFFF0D5DE);
const _kText = Color(0xFF2C2430);
const _kMuted = Color(0xFF8A7A84);

class MedicineIconOption {
  const MedicineIconOption(this.id, this.label, this.asset);

  final String id;
  final String label;
  final String asset;
}

const medicineIconOptions = <MedicineIconOption>[
  MedicineIconOption(
    'capsule',
    'Capsule',
    'assets/images/med_icon_capsule.png',
  ),
  MedicineIconOption('tablet', 'Tablet', 'assets/images/med_icon_tablet.png'),
  MedicineIconOption(
    'bottle',
    'Medicine bottle',
    'assets/images/med_icon_bottle.png',
  ),
  MedicineIconOption('syrup', 'Syrup', 'assets/images/med_icon_syrup.png'),
  MedicineIconOption('drops', 'Drops', 'assets/images/med_icon_drops.png'),
  MedicineIconOption(
    'injection',
    'Injection',
    'assets/images/med_icon_injection.png',
  ),
  MedicineIconOption('cream', 'Cream', 'assets/images/med_icon_cream.png'),
  MedicineIconOption(
    'supplements',
    'Supplements',
    'assets/images/med_icon_supplements.png',
  ),
  MedicineIconOption(
    'other',
    'Other medicine',
    'assets/images/med_icon_other.png',
  ),
];

String medicineIconAsset(String? id) {
  for (final option in medicineIconOptions) {
    if (option.id == id) return option.asset;
  }
  return medicineIconOptions.first.asset;
}

String _medicineErrorMessage(Object error) {
  try {
    return UserRepository.instance.messageFor(error);
  } catch (_) {
    return 'Could not update medicine reminders.';
  }
}

String medicineIconLabel(String? id) {
  for (final option in medicineIconOptions) {
    if (option.id == id) return option.label;
  }
  return medicineIconOptions.first.label;
}

class _MedicineItem {
  _MedicineItem({
    required this.id,
    required this.name,
    required this.dose,
    required this.time,
    this.notes = '',
    this.withFood = false,
    this.enabled = true,
    this.category = 'other',
    this.icon = 'capsule',
    this.frequency = 'Daily',
    this.days = const [1, 2, 3, 4, 5, 6, 7],
    this.startDate,
    this.endDate,
    this.taken = false,
    this.skipped = false,
  });

  final String id;
  String name;
  String dose;
  TimeOfDay time;
  String notes;
  bool withFood;
  bool enabled;
  String category;
  String icon;
  String frequency;
  List<int> days;
  DateTime? startDate;
  DateTime? endDate;
  bool taken;
  bool skipped;

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'dose': dose,
    'hour': time.hour,
    'minute': time.minute,
    'days': days.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : days,
    'notes': notes,
    'withFood': withFood,
    'enabled': enabled,
    'category': category,
    'icon': icon,
    'frequency': frequency,
    if (startDate != null) 'startDateMs': _dayMs(startDate!),
    if (endDate != null) 'endDateMs': _dayMs(endDate!),
  };

  factory _MedicineItem.fromMap(
    Map<String, dynamic> map, {
    required Map<String, bool> takenMap,
    Map<String, bool> skippedMap = const {},
  }) {
    final id =
        map['id']?.toString() ??
        DateTime.now().millisecondsSinceEpoch.toString();
    return _MedicineItem(
      id: id,
      name: map['name']?.toString() ?? 'Medicine',
      dose: map['dose']?.toString() ?? '',
      time: TimeOfDay(
        hour: (map['hour'] as num?)?.toInt() ?? 9,
        minute: (map['minute'] as num?)?.toInt() ?? 0,
      ),
      notes: map['notes']?.toString() ?? '',
      withFood: map['withFood'] == true,
      enabled: map['enabled'] != false,
      category: map['category']?.toString() ?? 'other',
      icon: medicineIconOptions.any((option) => option.id == map['icon'])
          ? map['icon'].toString()
          : 'capsule',
      frequency: map['frequency']?.toString() ?? 'Daily',
      days: _parseDays(map['days']),
      startDate: _dateFromMs(map['startDateMs']),
      endDate: _dateFromMs(map['endDateMs']),
      taken: takenMap[id] == true,
      skipped: skippedMap[id] == true && takenMap[id] != true,
    );
  }

  bool activeOn(DateTime day) {
    if (!enabled) return false;
    final d = DateTime(day.year, day.month, day.day);
    if (startDate != null && d.isBefore(startDate!)) return false;
    if (endDate != null && d.isAfter(endDate!)) return false;
    final scheduled = days.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : days;
    return scheduled.contains(d.weekday);
  }
}

List<int> _parseDays(dynamic raw) {
  if (raw is List && raw.isNotEmpty) {
    final days = <int>[];
    for (final value in raw) {
      final day = value is num ? value.toInt() : int.tryParse('$value');
      if (day != null && day >= 1 && day <= 7) days.add(day);
    }
    final unique = days.toSet().toList()..sort();
    if (unique.isNotEmpty) return unique;
  }
  return const [1, 2, 3, 4, 5, 6, 7];
}

int _dayMs(DateTime d) =>
    DateTime(d.year, d.month, d.day).millisecondsSinceEpoch;

DateTime? _dateFromMs(dynamic raw) {
  final ms = (raw as num?)?.toInt();
  if (ms == null || ms <= 0) return null;
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return DateTime(d.year, d.month, d.day);
}

String formatMedicineTime(TimeOfDay t) {
  final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
  final m = t.minute.toString().padLeft(2, '0');
  final p = t.period == DayPeriod.am ? 'AM' : 'PM';
  return '$h:$m $p';
}

String formatMedicineDay(DateTime d) {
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
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final label = '${months[d.month - 1]} ${d.day}';
  if (day == today) return 'Today, $label';
  return label;
}

/// Medication reminders with icon selection, details, and history.
class PregnantMedicineReminderScreen extends StatefulWidget {
  const PregnantMedicineReminderScreen({super.key, this.journeyId});

  final String? journeyId;

  @override
  State<PregnantMedicineReminderScreen> createState() =>
      _PregnantMedicineReminderScreenState();
}

class _PregnantMedicineReminderScreenState
    extends State<PregnantMedicineReminderScreen>
    with WidgetsBindingObserver {
  bool _loading = true;
  bool _saving = false;
  List<_MedicineItem> _reminders = [];
  DateTime _day = DateTime.now();

  String get _journeyId =>
      widget.journeyId ?? UserPreferences.instance.journeyId ?? 'pregnant';

  bool get _isMiscarriage => _journeyId == 'miscarriage_support';

  bool get _isPregnantJourney => _journeyId == 'pregnant';

  String get _dateKey => UserRepository.dailyTaskDateKey(_day);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    UserPreferences.instance.setJourneyId(_journeyId);
    _day = DateTime(_day.year, _day.month, _day.day);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load(silent: true);
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final logs = await UserRepository.instance.getMedicineReminders(
        journeyId: _journeyId,
      );
      final taken = await UserRepository.instance.getMedicineTaken(
        journeyId: _journeyId,
        dateKey: _dateKey,
      );
      final skipped = await UserRepository.instance.getMedicineSkipped(
        journeyId: _journeyId,
        dateKey: _dateKey,
      );

      if (logs.isEmpty && _isMiscarriage) {
        final seed = <Map<String, dynamic>>[
          {
            'id': 'ms_iron_tablet',
            'name': 'Iron Tablet',
            'dose': '1 tablet',
            'hour': 9,
            'minute': 0,
            'days': const [1, 2, 3, 4, 5, 6, 7],
            'enabled': true,
            'withFood': true,
            'category': 'mineral',
            'notes': 'As prescribed by doctor',
            'icon': 'tablet',
          },
        ];
        await UserRepository.instance.saveMedicineReminders(
          journeyId: _journeyId,
          reminders: seed,
        );
        if (!mounted) return;
        setState(() {
          _reminders = [
            for (final m in seed)
              _MedicineItem.fromMap(m, takenMap: taken, skippedMap: skipped),
          ];
          _loading = false;
        });
        ReminderNotificationService.instance
            .syncFromRepository(journeyId: _journeyId)
            .catchError((_) => 0);
        return;
      }

      if (!mounted) return;
      setState(() {
        _reminders = [
          for (final m in logs)
            _MedicineItem.fromMap(m, takenMap: taken, skippedMap: skipped),
        ];
        _loading = false;
      });
      ReminderNotificationService.instance
          .syncFromRepository(journeyId: _journeyId)
          .catchError((_) => 0);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _persistList() async {
    await UserRepository.instance.saveMedicineReminders(
      journeyId: _journeyId,
      reminders: [for (final r in _reminders) r.toMap()],
    );
    await ReminderNotificationService.instance.syncFromRepository(
      journeyId: _journeyId,
    );
  }

  Future<void> _syncPlanMedsTask() async {
    if (!_isMiscarriage) return;
    try {
      final active = _visible;
      final allTaken = active.isNotEmpty && active.every((r) => r.taken);
      await UserRepository.instance.setDailyTaskDone(
        journeyId: _journeyId,
        taskId: 'meds',
        done: allTaken,
      );
    } catch (_) {}
  }

  List<_MedicineItem> get _visible {
    final list = _reminders.where((r) => r.activeOn(_day)).toList();
    list.sort((a, b) {
      final am = a.time.hour * 60 + a.time.minute;
      final bm = b.time.hour * 60 + b.time.minute;
      return am.compareTo(bm);
    });
    return list;
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    setState(() => _day = DateTime(picked.year, picked.month, picked.day));
    await _load();
  }

  Future<void> _setTaken(
    _MedicineItem item,
    bool taken, {
    DateTime? day,
  }) async {
    final targetDay = day ?? _day;
    final dateKey = UserRepository.dailyTaskDateKey(targetDay);
    final sameDay = dateKey == _dateKey;
    HapticFeedback.selectionClick();
    if (sameDay) {
      setState(() {
        item.taken = taken;
        if (taken) item.skipped = false;
      });
    }
    try {
      await UserRepository.instance.setMedicineTaken(
        journeyId: _journeyId,
        medicineId: item.id,
        taken: taken,
        dateKey: dateKey,
      );
      if (taken) {
        await UserRepository.instance.setMedicineSkipped(
          journeyId: _journeyId,
          medicineId: item.id,
          skipped: false,
          dateKey: dateKey,
        );
      }
      if (sameDay) await _syncPlanMedsTask();
    } catch (error) {
      if (!mounted) return;
      if (sameDay) setState(() => item.taken = !taken);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_medicineErrorMessage(error))));
    }
  }

  Future<void> _skip(_MedicineItem item, {DateTime? day}) async {
    final targetDay = day ?? _day;
    final dateKey = UserRepository.dailyTaskDateKey(targetDay);
    final sameDay = dateKey == _dateKey;
    if (sameDay) {
      setState(() {
        item.skipped = true;
        item.taken = false;
      });
    }
    try {
      await UserRepository.instance.setMedicineTaken(
        journeyId: _journeyId,
        medicineId: item.id,
        taken: false,
        dateKey: dateKey,
      );
      await UserRepository.instance.setMedicineSkipped(
        journeyId: _journeyId,
        medicineId: item.id,
        skipped: true,
        dateKey: dateKey,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_medicineErrorMessage(error))));
    }
  }

  Future<void> _saveItems(
    List<_MedicineItem> items, {
    required bool isNew,
  }) async {
    setState(() => _saving = true);
    try {
      for (final item in items) {
        final i = _reminders.indexWhere((r) => r.id == item.id);
        if (i >= 0) {
          _reminders[i] = item;
        } else {
          _reminders.add(item);
        }
      }
      await _persistList();
      if (!mounted) return;
      setState(() {});
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_medicineErrorMessage(error))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteItem(_MedicineItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Delete reminder?',
          style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
        ),
        content: Text('Remove “${item.name}” from your reminders.'),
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
    if (ok != true || !mounted) return;
    final backup = List<_MedicineItem>.from(_reminders);
    setState(() => _reminders.removeWhere((r) => r.id == item.id));
    try {
      await _persistList();
    } catch (error) {
      if (!mounted) return;
      setState(() => _reminders = backup);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_medicineErrorMessage(error))));
    }
  }

  Future<void> _openEditor({_MedicineItem? existing}) async {
    if (_saving) return;
    final result = await Navigator.of(context).push<List<_MedicineItem>>(
      MaterialPageRoute(
        builder: (_) => _MedicineEditorScreen(existing: existing),
      ),
    );
    if (result == null || result.isEmpty || !mounted) return;
    await _saveItems(result, isNew: existing == null);
  }

  Future<void> _openDetails(_MedicineItem item, {DateTime? day}) async {
    final targetDay = day ?? _day;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _MedicineDetailsScreen(
          item: item,
          day: targetDay,
          onTaken: () => _setTaken(item, true, day: targetDay),
          onSkip: () => _skip(item, day: targetDay),
          onEdit: () async {
            Navigator.of(context).pop();
            await _openEditor(existing: item);
          },
          onDelete: () async {
            Navigator.of(context).pop();
            await _deleteItem(item);
          },
        ),
      ),
    );
    if (mounted) await _load(silent: true);
  }

  Future<void> _openHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _MedicineHistoryScreen(
          journeyId: _journeyId,
          reminders: _reminders,
          initialDay: _day,
          onOpen: (item, day) => _openDetails(item, day: day),
        ),
      ),
    );
    if (mounted) await _load(silent: true);
  }

  DoctorReport _doctorReport() {
    final active = _visible;
    final taken = active.where((r) => r.taken).length;
    return DoctorReport(
      title: 'Medication schedule',
      clinicalFocus: 'Patient medication adherence log',
      summary: [
        DoctorKv('Active reminders', '${active.length}'),
        DoctorKv('Taken today', '$taken of ${active.length}'),
      ],
      sections: [
        if (active.isEmpty)
          const DoctorSection(
            title: 'Data',
            paragraphs: ['No medicine reminders configured.'],
          )
        else
          DoctorSection(
            title: 'Today’s schedule',
            tableHeaders: const ['Name', 'Dose', 'Time', 'Taken'],
            tableRows: [
              for (final r in active)
                [
                  r.name,
                  r.dose.isEmpty ? 'As prescribed' : r.dose,
                  formatMedicineTime(r.time),
                  r.taken ? 'Yes' : 'No',
                ],
            ],
          ),
      ],
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.magenta),
      );
    }
    final items = _visible;
    final taken = items.where((r) => r.taken).length;
    final total = items.length;
    final progress = total == 0 ? 0.0 : taken / total;

    return RefreshIndicator(
      color: AppColors.magenta,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          _DateChip(label: formatMedicineDay(_day), onTap: _pickDay),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Today's reminders",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      total == 0 ? 'No reminders' : '$taken of $total logged',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _kMuted,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        backgroundColor: const Color(0xFFF8E4EC),
                        color: AppColors.magenta,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Image.asset(
                'assets/images/medicine_reminder_hero.png',
                width: 108,
                height: 88,
                fit: BoxFit.contain,
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _kBorder),
              ),
              child: const Text(
                'No medicine reminders for this day.',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w600, color: _kMuted),
              ),
            )
          else
            for (final item in items) ...[
              _ReminderCard(
                item: item,
                onOpen: () => _openDetails(item),
                onMarkTaken: () => _setTaken(item, true),
              ),
              const SizedBox(height: 10),
            ],
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: _openHistory,
              child: const Text(
                'View history  >',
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
              onPressed: _saving ? null : () => _openEditor(),
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Add reminder',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final body = _isPregnantJourney
        ? PregnantDatesGate(
            message:
                'Reminders can show your pregnancy week. Add your date to unlock them.',
            child: _buildBody(),
          )
        : _buildBody();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: Scaffold(
        backgroundColor: _kBg,
        appBar: AppBar(
          backgroundColor: _kBg,
          elevation: 0,
          scrolledUnderElevation: 0,
          foregroundColor: _kText,
          centerTitle: true,
          title: const Text(
            'Medicine reminders',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          actions: [
            DoctorShare.appBarIcon(
              onPressed: _loading
                  ? null
                  : () => DoctorShare.present(
                      context,
                      subject: 'Medication schedule for my care team',
                      report: _doctorReport(),
                    ),
            ),
          ],
        ),
        body: body,
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({required this.label, required this.onTap});

  final String label;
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
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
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

class _MedicineThumb extends StatelessWidget {
  const _MedicineThumb({required this.icon, this.size = 52});

  final String icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5F7),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Image.asset(medicineIconAsset(icon), fit: BoxFit.contain),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({
    required this.item,
    required this.onOpen,
    required this.onMarkTaken,
  });

  final _MedicineItem item;
  final VoidCallback onOpen;
  final VoidCallback onMarkTaken;

  @override
  Widget build(BuildContext context) {
    final status = item.taken
        ? 'Taken'
        : item.skipped
        ? 'Skipped'
        : 'Upcoming';
    final statusColor = item.taken
        ? const Color(0xFF3E9B62)
        : item.skipped
        ? const Color(0xFF8A7A84)
        : const Color(0xFF7B6CD9);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              _MedicineThumb(icon: item.icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.schedule, size: 14, color: _kMuted),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            formatMedicineTime(item.time),
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: _kMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!item.taken && !item.skipped)
                TextButton(
                  onPressed: onMarkTaken,
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    minimumSize: const Size(0, 32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Mark taken',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: statusColor,
                    ),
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

Future<String?> showMedicineIconPicker(
  BuildContext context, {
  required String selected,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => _MedicineIconSheet(selected: selected),
  );
}

class _MedicineIconSheet extends StatefulWidget {
  const _MedicineIconSheet({required this.selected});

  final String selected;

  @override
  State<_MedicineIconSheet> createState() => _MedicineIconSheetState();
}

class _MedicineIconSheetState extends State<_MedicineIconSheet> {
  late String _selected = widget.selected;

  @override
  Widget build(BuildContext context) {
    final sheetHeight = MediaQuery.sizeOf(context).height * 0.82;
    return SafeArea(
      top: false,
      child: SizedBox(
        height: sheetHeight,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _kBorder,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Choose Medicine Icon',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: _kText,
                ),
              ),
              const SizedBox(height: 14),
              Expanded(
                child: GridView.builder(
                  itemCount: medicineIconOptions.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.86,
                  ),
                  itemBuilder: (context, index) {
                    final option = medicineIconOptions[index];
                    final on = option.id == _selected;
                    return InkWell(
                      onTap: () => setState(() => _selected = option.id),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                        decoration: BoxDecoration(
                          color: on ? const Color(0xFFFFF5F7) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: on ? AppColors.magenta : _kBorder,
                            width: on ? 1.8 : 1,
                          ),
                        ),
                        child: Stack(
                          children: [
                            Column(
                              children: [
                                Expanded(
                                  child: Image.asset(
                                    option.asset,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  option.label,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: _kText,
                                  ),
                                ),
                              ],
                            ),
                            if (on)
                              const Align(
                                alignment: Alignment.topRight,
                                child: Icon(
                                  Icons.check_circle_rounded,
                                  size: 18,
                                  color: AppColors.magenta,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context, _selected),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Use Icon',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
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

class _MedicineEditorScreen extends StatefulWidget {
  const _MedicineEditorScreen({this.existing});

  final _MedicineItem? existing;

  @override
  State<_MedicineEditorScreen> createState() => _MedicineEditorScreenState();
}

class _MedicineEditorScreenState extends State<_MedicineEditorScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _doseCtrl;
  late final TextEditingController _notesCtrl;
  late String _icon;
  late String _frequency;
  late List<int> _days;
  late List<TimeOfDay> _times;
  late DateTime _start;
  late bool _legacyStart;
  DateTime? _end;
  late bool _notify;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _nameCtrl = TextEditingController(text: e?.name ?? '');
    _doseCtrl = TextEditingController(text: e?.dose ?? '');
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _icon = e?.icon ?? 'capsule';
    _frequency = e?.frequency ?? 'Daily';
    _days = e?.days ?? const [1, 2, 3, 4, 5, 6, 7];
    _times = [e?.time ?? const TimeOfDay(hour: 8, minute: 0)];
    final now = DateTime.now();
    _legacyStart = e != null && e.startDate == null;
    _start = e?.startDate ?? DateTime(now.year, now.month, now.day);
    _end = e?.endDate;
    _notify = e?.enabled ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _doseCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickIcon() async {
    final picked = await showMedicineIconPicker(context, selected: _icon);
    if (picked != null && mounted) setState(() => _icon = picked);
  }

  Future<void> _addTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _times.last,
    );
    if (picked == null || !mounted) return;
    setState(() => _times = [..._times, picked]);
  }

  Future<void> _changeTime(int index) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _times[index],
    );
    if (picked == null || !mounted) return;
    setState(() => _times[index] = picked);
  }

  Future<void> _pickStart() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _legacyStart = false;
      _start = DateTime(picked.year, picked.month, picked.day);
    });
  }

  Future<void> _pickEnd() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _end ?? _start,
      firstDate: _start,
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (picked == null || !mounted) return;
    setState(() => _end = DateTime(picked.year, picked.month, picked.day));
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter a medicine name')));
      return;
    }
    final dose = _doseCtrl.text.trim();
    final notes = _notesCtrl.text.trim();
    final existing = widget.existing;
    final items = <_MedicineItem>[];
    for (var i = 0; i < _times.length; i++) {
      final time = _times[i];
      final id = i == 0 && existing != null
          ? existing.id
          : 'med_${DateTime.now().millisecondsSinceEpoch}_$i';
      items.add(
        _MedicineItem(
          id: id,
          name: name,
          dose: dose,
          time: time,
          notes: notes,
          withFood: existing?.withFood ?? false,
          enabled: _notify,
          category: existing?.category ?? 'other',
          icon: _icon,
          frequency: _frequency,
          days: _days,
          startDate: _legacyStart ? null : _start,
          endDate: _end,
          taken: i == 0 ? (existing?.taken ?? false) : false,
        ),
      );
    }
    Navigator.pop(context, items);
  }

  InputDecoration _decoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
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
        borderSide: const BorderSide(color: AppColors.magenta, width: 1.4),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kBg,
        elevation: 0,
        foregroundColor: _kText,
        centerTitle: true,
        title: Text(
          editing ? 'Edit reminder' : 'Add reminder',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const Text(
            'Medicine icon',
            style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: _pickIcon,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: _kBorder),
              ),
              child: Row(
                children: [
                  _MedicineThumb(icon: _icon, size: 56),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      medicineIconLabel(_icon),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _kText,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: _kMuted),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Medicine name *',
            style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: _decoration('Enter medicine name'),
          ),
          const SizedBox(height: 14),
          const Text(
            'Prescribed dose (optional)',
            style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _doseCtrl,
            decoration: _decoration('Enter prescribed dose'),
          ),
          const SizedBox(height: 14),
          const Text(
            'Repeat schedule',
            style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _kBorder),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _frequency,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(value: 'Daily', child: Text('Daily')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _frequency = v);
                },
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Times',
            style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < _times.length; i++)
                InputChip(
                  label: Text(formatMedicineTime(_times[i])),
                  avatar: const Icon(Icons.schedule, size: 16),
                  onPressed: () => _changeTime(i),
                  onDeleted: _times.length == 1
                      ? null
                      : () => setState(() => _times.removeAt(i)),
                ),
              ActionChip(
                label: const Text('+ Add time'),
                onPressed: _addTime,
                labelStyle: const TextStyle(
                  color: AppColors.magenta,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Start date *',
            style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
          ),
          const SizedBox(height: 8),
          _DateChip(
            label: _legacyStart ? 'Not set' : formatMedicineDay(_start),
            onTap: _pickStart,
          ),
          const SizedBox(height: 14),
          const Text(
            'End date (optional)',
            style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
          ),
          const SizedBox(height: 8),
          _DateChip(
            label: _end == null ? 'Select end date' : formatMedicineDay(_end!),
            onTap: _pickEnd,
          ),
          const SizedBox(height: 8),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Reminder notification',
              style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
            ),
            value: _notify,
            activeThumbColor: AppColors.magenta,
            onChanged: (v) => setState(() => _notify = v),
          ),
          const Text(
            'Notes (optional)',
            style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _notesCtrl,
            maxLines: 3,
            decoration: _decoration('As directed by your clinician'),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.magenta,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Save reminder',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MedicineDetailsScreen extends StatelessWidget {
  const _MedicineDetailsScreen({
    required this.item,
    required this.day,
    required this.onTaken,
    required this.onSkip,
    required this.onEdit,
    required this.onDelete,
  });

  final _MedicineItem item;
  final DateTime day;
  final Future<void> Function() onTaken;
  final Future<void> Function() onSkip;
  final Future<void> Function() onEdit;
  final Future<void> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    final status = item.taken
        ? 'Taken'
        : item.skipped
        ? 'Skipped'
        : 'Pending';
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kBg,
        elevation: 0,
        foregroundColor: _kText,
        centerTitle: true,
        title: const Text(
          'Reminder details',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _kBorder),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    _MedicineThumb(icon: item.icon, size: 58),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: _kText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _DetailRow('Scheduled time', formatMedicineTime(item.time)),
                _DetailRow('Frequency', item.frequency),
                _DetailRow(
                  'Prescribed dose',
                  item.dose.trim().isEmpty ? 'As prescribed' : item.dose,
                ),
                _DetailRow(
                  'Notes',
                  item.notes.trim().isEmpty
                      ? 'As directed by your clinician'
                      : item.notes,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Text(
                'Current status',
                style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: item.taken
                      ? const Color(0xFFE5F6EC)
                      : item.skipped
                      ? const Color(0xFFF3EEF1)
                      : const Color(0xFFFFF1D6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: item.taken
                        ? const Color(0xFF3E9B62)
                        : item.skipped
                        ? _kMuted
                        : const Color(0xFFB5812A),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              onPressed: item.taken
                  ? null
                  : () async {
                      await onTaken();
                      if (context.mounted) Navigator.pop(context);
                    },
              icon: const Icon(Icons.check_rounded),
              label: const Text(
                'Mark as taken',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.magenta,
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFFE7C3D2),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 48,
            child: OutlinedButton(
              onPressed: item.taken || item.skipped
                  ? null
                  : () async {
                      await onSkip();
                      if (context.mounted) Navigator.pop(context);
                    },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.magenta,
                side: const BorderSide(color: _kBorder),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Skip this reminder',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(height: 10),
          _ActionTile(
            icon: Icons.edit_outlined,
            label: 'Edit reminder',
            onTap: onEdit,
          ),
          const SizedBox(height: 8),
          _ActionTile(
            icon: Icons.delete_outline_rounded,
            label: 'Delete reminder',
            onTap: onDelete,
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: _kMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: _kText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: _kBorder),
        ),
        leading: Icon(icon, color: AppColors.magenta),
        title: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w800, color: _kText),
        ),
        trailing: const Icon(Icons.chevron_right_rounded, color: _kMuted),
      ),
    );
  }
}

class _MedicineHistoryScreen extends StatefulWidget {
  const _MedicineHistoryScreen({
    required this.journeyId,
    required this.reminders,
    required this.initialDay,
    required this.onOpen,
  });

  final String journeyId;
  final List<_MedicineItem> reminders;
  final DateTime initialDay;
  final Future<void> Function(_MedicineItem item, DateTime day) onOpen;

  @override
  State<_MedicineHistoryScreen> createState() => _MedicineHistoryScreenState();
}

class _MedicineHistoryScreenState extends State<_MedicineHistoryScreen> {
  late DateTime _day = widget.initialDay;
  late List<_MedicineItem> _reminders = widget.reminders;
  Map<String, bool> _taken = {};
  Map<String, bool> _skipped = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final key = UserRepository.dailyTaskDateKey(_day);
    try {
      final reminders = await UserRepository.instance.getMedicineReminders(
        journeyId: widget.journeyId,
      );
      final taken = await UserRepository.instance.getMedicineTaken(
        journeyId: widget.journeyId,
        dateKey: key,
      );
      final skipped = await UserRepository.instance.getMedicineSkipped(
        journeyId: widget.journeyId,
        dateKey: key,
      );
      if (!mounted) return;
      setState(() {
        _reminders = [
          for (final reminder in reminders)
            _MedicineItem.fromMap(
              reminder,
              takenMap: taken,
              skippedMap: skipped,
            ),
        ];
        _taken = taken;
        _skipped = skipped;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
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
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _reminders.where((r) => r.activeOn(_day)).toList()
      ..sort((a, b) {
        final am = a.time.hour * 60 + a.time.minute;
        final bm = b.time.hour * 60 + b.time.minute;
        return am.compareTo(bm);
      });
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        backgroundColor: _kBg,
        elevation: 0,
        foregroundColor: _kText,
        centerTitle: true,
        title: const Text(
          'Medicine history',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.magenta),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                _DateChip(label: formatMedicineDay(_day), onTap: _pickDay),
                const SizedBox(height: 14),
                if (items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'No medicine records for this day.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _kMuted,
                      ),
                    ),
                  )
                else
                  for (final item in items) ...[
                    _HistoryCard(
                      item: item,
                      taken: _taken[item.id] == true,
                      skipped:
                          _skipped[item.id] == true && _taken[item.id] != true,
                      onTap: () async {
                        final copy = _MedicineItem.fromMap(
                          item.toMap(),
                          takenMap: _taken,
                          skippedMap: _skipped,
                        );
                        await widget.onOpen(copy, _day);
                        if (mounted) await _load();
                      },
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.item,
    required this.taken,
    required this.skipped,
    required this.onTap,
  });

  final _MedicineItem item;
  final bool taken;
  final bool skipped;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = taken
        ? 'Taken'
        : skipped
        ? 'Skipped'
        : 'Not logged';
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              _MedicineThumb(icon: item.icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatMedicineTime(item.time),
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _kMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: taken
                      ? const Color(0xFF3E9B62)
                      : skipped
                      ? _kMuted
                      : const Color(0xFF7B6CD9),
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
