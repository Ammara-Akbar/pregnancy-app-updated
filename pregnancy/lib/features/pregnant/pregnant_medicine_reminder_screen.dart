import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/doctor_share.dart';
import 'pregnant_needs_dates_gate.dart';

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
    this.taken = false,
  });

  final String id;
  String name;
  String dose;
  TimeOfDay time;
  String notes;
  bool withFood;
  bool enabled;
  String category;
  bool taken;

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'dose': dose,
        'hour': time.hour,
        'minute': time.minute,
        'days': const [1, 2, 3, 4, 5, 6, 7],
        'notes': notes,
        'withFood': withFood,
        'enabled': enabled,
        'category': category,
      };

  factory _MedicineItem.fromMap(
    Map<String, dynamic> map, {
    required Map<String, bool> takenMap,
  }) {
    final id = map['id']?.toString() ??
        DateTime.now().millisecondsSinceEpoch.toString();
    return _MedicineItem(
      id: id,
      name: map['name']?.toString() ?? 'Medicine',
      dose: map['dose']?.toString() ?? '1 tablet',
      time: TimeOfDay(
        hour: (map['hour'] as num?)?.toInt() ?? 9,
        minute: (map['minute'] as num?)?.toInt() ?? 0,
      ),
      notes: map['notes']?.toString() ?? '',
      withFood: map['withFood'] == true,
      enabled: map['enabled'] != false,
      category: map['category']?.toString() ?? 'other',
      taken: takenMap[id] == true,
    );
  }
}

class _Preset {
  const _Preset({
    required this.name,
    required this.dose,
    required this.hour,
    required this.minute,
    this.withFood = false,
    this.category = 'other',
  });

  final String name;
  final String dose;
  final int hour;
  final int minute;
  final bool withFood;
  final String category;
}

/// Simple medication / supplement reminders (Firebase-backed).
class PregnantMedicineReminderScreen extends StatefulWidget {
  const PregnantMedicineReminderScreen({
    super.key,
    this.journeyId,
  });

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

  String get _journeyId =>
      widget.journeyId ??
      UserPreferences.instance.journeyId ??
      'pregnant';

  bool get _isNewMother => _journeyId == 'new_mother';

  bool get _isMiscarriage => _journeyId == 'miscarriage_support';

  bool get _isPregnantJourney => _journeyId == 'pregnant';

  List<_Preset> get _presets {
    if (_isMiscarriage) {
      return const [
        _Preset(
          name: 'Folic Acid',
          dose: 'As prescribed',
          hour: 9,
          minute: 0,
          category: 'vitamin',
        ),
        _Preset(
          name: 'Iron',
          dose: '1 tablet',
          hour: 13,
          minute: 0,
          withFood: true,
          category: 'iron',
        ),
        _Preset(
          name: 'Pain relief',
          dose: 'As prescribed',
          hour: 10,
          minute: 0,
          category: 'other',
        ),
        _Preset(
          name: 'Antibiotics',
          dose: 'As prescribed',
          hour: 8,
          minute: 0,
          withFood: true,
          category: 'other',
        ),
        _Preset(
          name: 'Vitamin D',
          dose: 'As advised',
          hour: 9,
          minute: 0,
          withFood: true,
          category: 'vitamin',
        ),
        _Preset(
          name: 'Prenatal / multivitamin',
          dose: '1 tablet',
          hour: 8,
          minute: 0,
          withFood: true,
          category: 'vitamin',
        ),
      ];
    }
    if (_isNewMother) {
      return const [
        _Preset(
          name: 'Postnatal Vitamin',
          dose: '1 tablet',
          hour: 8,
          minute: 0,
          withFood: true,
          category: 'vitamin',
        ),
        _Preset(
          name: 'Iron',
          dose: 'As prescribed',
          hour: 13,
          minute: 0,
          category: 'iron',
        ),
        _Preset(
          name: 'Vitamin D',
          dose: 'As advised',
          hour: 9,
          minute: 0,
          withFood: true,
          category: 'vitamin',
        ),
        _Preset(
          name: 'Pain relief',
          dose: 'As prescribed',
          hour: 10,
          minute: 0,
          category: 'other',
        ),
        _Preset(
          name: 'Calcium',
          dose: '1 tablet',
          hour: 18,
          minute: 30,
          withFood: true,
          category: 'mineral',
        ),
      ];
    }
    return const [
      _Preset(
        name: 'Prenatal Vitamin',
        dose: '1 tablet',
        hour: 8,
        minute: 0,
        withFood: true,
        category: 'vitamin',
      ),
      _Preset(
        name: 'Folic Acid',
        dose: '400–800 mcg',
        hour: 8,
        minute: 0,
        category: 'vitamin',
      ),
      _Preset(
        name: 'Iron',
        dose: 'As prescribed',
        hour: 13,
        minute: 0,
        category: 'iron',
      ),
      _Preset(
        name: 'Calcium',
        dose: '1 tablet',
        hour: 18,
        minute: 30,
        withFood: true,
        category: 'mineral',
      ),
      _Preset(
        name: 'Vitamin D',
        dose: 'As advised',
        hour: 9,
        minute: 0,
        withFood: true,
        category: 'vitamin',
      ),
    ];
  }

  List<_MedicineItem> get _active {
    final list = _reminders.where((r) => r.enabled).toList();
    list.sort((a, b) {
      final am = a.time.hour * 60 + a.time.minute;
      final bm = b.time.hour * 60 + b.time.minute;
      return am.compareTo(bm);
    });
    return list;
  }

  _MedicineItem? get _nextDue {
    final now = TimeOfDay.now();
    final nowM = now.hour * 60 + now.minute;
    for (final r in _active) {
      if (r.taken) continue;
      final m = r.time.hour * 60 + r.time.minute;
      if (m >= nowM) return r;
    }
    for (final r in _active) {
      if (!r.taken) return r;
    }
    return null;
  }

  String get _tip {
    final next = _nextDue;
    if (_active.isEmpty) {
      return _isMiscarriage
          ? 'Add prescribed meds or supplements for recovery. Tap the circle when you’ve taken a dose.'
          : 'Add your vitamins or prescribed meds. Tap the circle when you’ve taken a dose.';
    }
    if (_active.every((r) => r.taken)) {
      return 'All done for today — nice work.';
    }
    if (next != null) {
      return 'Next up: ${next.name} at ${_formatTime(next.time)}. Tap when taken.';
    }
    return 'Tap a circle to mark a dose taken.';
  }

  String _formatTime(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final p = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $p';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load(silent: true);
    }
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    try {
      final logs = await UserRepository.instance.getMedicineReminders(
        journeyId: _journeyId,
      );
      var taken = await UserRepository.instance.getMedicineTaken(
        journeyId: _journeyId,
      );

      // Miscarriage: seed a starter reminder if the list is empty.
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
          },
        ];
        await UserRepository.instance.saveMedicineReminders(
          journeyId: _journeyId,
          reminders: seed,
        );
        if (!mounted) return;
        setState(() {
          _reminders = [
            for (final m in seed) _MedicineItem.fromMap(m, takenMap: taken),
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
          for (final m in logs) _MedicineItem.fromMap(m, takenMap: taken),
        ];
        _loading = false;
      });
      // Keep phone alerts in sync whenever the list loads.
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
      final active = _active;
      final allTaken =
          active.isNotEmpty && active.every((r) => r.taken);
      await UserRepository.instance.setDailyTaskDone(
        journeyId: _journeyId,
        taskId: 'meds',
        done: allTaken,
      );
    } catch (_) {}
  }

  Future<void> _toggleTaken(_MedicineItem item) async {
    HapticFeedback.selectionClick();
    final next = !item.taken;
    setState(() => item.taken = next);
    try {
      await UserRepository.instance.setMedicineTaken(
        journeyId: _journeyId,
        medicineId: item.id,
        taken: next,
      );
      await _syncPlanMedsTask();
    } catch (error) {
      if (!mounted) return;
      setState(() => item.taken = !next);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    }
  }

  Future<void> _saveItem(_MedicineItem item, {required bool isNew}) async {
    setState(() => _saving = true);
    try {
      if (isNew) {
        _reminders.add(item);
      } else {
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isNew ? 'Saved' : 'Updated'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      if (isNew) _reminders.removeWhere((r) => r.id == item.id);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _deleteItem(_MedicineItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Remove?',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          'Remove “${item.name}” from your list.',
          style: const TextStyle(color: AppColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.magenta),
            child: const Text('Remove'),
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    }
  }

  Future<void> _openEditor({_MedicineItem? existing, _Preset? preset}) async {
    if (_saving) return;
    final result = await showModalBottomSheet<_MedicineItem>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _MedicineEditorSheet(
        existing: existing,
        preset: preset,
      ),
    );
    if (result == null || !mounted) return;
    await _saveItem(result, isNew: existing == null);
  }

  Future<void> _showAddOptions() async {
    final existingNames =
        _reminders.map((r) => r.name.toLowerCase()).toSet();
    final available = _presets
        .where((p) => !existingNames.contains(p.name.toLowerCase()))
        .toList();

    final picked = await showModalBottomSheet<Object>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final maxH = MediaQuery.sizeOf(context).height * 0.72;
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(28),
          ),
          child: SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxH),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.mistPink,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Add medication',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Pick a common one, or add your own.',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      children: [
                        for (final p in available)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: AppColors.blush,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.medication_rounded,
                                color: AppColors.magenta,
                              ),
                            ),
                            title: Text(
                              p.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                            subtitle: Text(
                              '${p.dose} · ${_formatTime(TimeOfDay(hour: p.hour, minute: p.minute))}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.add_circle_outline_rounded,
                              color: AppColors.magenta,
                            ),
                            onTap: () => Navigator.pop(context, p),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.pop(context, 'custom'),
                      icon: const Icon(Icons.edit_rounded),
                      label: const Text(
                        'Custom medicine',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.magenta,
                        side: const BorderSide(color: AppColors.magenta),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (!mounted || picked == null) return;
    if (picked is _Preset) {
      await _openEditor(preset: picked);
    } else {
      await _openEditor();
    }
  }

  DoctorReport _doctorReport() {
    final active = _active;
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
                  r.dose,
                  _formatTime(r.time),
                  r.taken ? 'Yes' : 'No',
                ],
            ],
          ),
      ],
    );
  }

  Widget _buildBody() {
    final active = _active;
    final taken = active.where((r) => r.taken).length;
    final total = active.length;
    final progress = total == 0 ? 0.0 : taken / total;

    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.magenta),
      );
    }

    return RefreshIndicator(
      color: AppColors.magenta,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        children: [
          // Progress
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.mistPink),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        total == 0
                            ? 'No doses yet'
                            : taken == total
                                ? 'All done today'
                                : '$taken of $total taken',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    Icon(
                      taken == total && total > 0
                          ? Icons.check_circle_rounded
                          : Icons.medication_rounded,
                      color: AppColors.magenta,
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
                const SizedBox(height: 12),
                Text(
                  _tip,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (active.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.mistPink),
              ),
              child: Column(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: AppColors.blush,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.medication_rounded,
                      color: AppColors.magenta,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Add your first reminder',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Vitamins, iron, or anything your doctor prescribed.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _showAddOptions,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.magenta,
                        foregroundColor: AppColors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        'Add',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            )
          else ...[
            const Text(
              'Today',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Tap to mark taken · hold to edit · swipe to delete',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 10),
            for (final item in active) ...[
              _MedCard(
                item: item,
                timeLabel: _formatTime(item.time),
                onToggle: () => _toggleTaken(item),
                onEdit: () => _openEditor(existing: item),
                onDelete: () => _deleteItem(item),
              ),
              const SizedBox(height: 10),
            ],
          ],
          const SizedBox(height: 8),
          const Text(
            'Follow your clinician’s advice for doses. This is a tracker, not medical guidance.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              height: 1.35,
              color: AppColors.textMuted,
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
        backgroundColor: AppColors.softPink,
        appBar: AppBar(
          backgroundColor: AppColors.softPink,
          elevation: 0,
          scrolledUnderElevation: 0,
          foregroundColor: AppColors.textDark,
          centerTitle: true,
          title: Text(
            _isMiscarriage ? 'Medicine Reminder' : 'Medication',
            style: const TextStyle(fontSize: 17.5, fontWeight: FontWeight.w800),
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
        floatingActionButton: FloatingActionButton(
          onPressed: _saving ? null : _showAddOptions,
          backgroundColor: AppColors.magenta,
          foregroundColor: AppColors.white,
          child: _saving
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.white,
                  ),
                )
              : const Icon(Icons.add_rounded),
        ),
        body: body,
      ),
    );
  }
}

class _MedCard extends StatelessWidget {
  const _MedCard({
    required this.item,
    required this.timeLabel,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final _MedicineItem item;
  final String timeLabel;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final taken = item.taken;
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) async {
        onDelete();
        return false;
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 18),
        decoration: BoxDecoration(
          color: const Color(0xFFD45A5A).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: Color(0xFFD45A5A),
        ),
      ),
      child: Material(
        color: taken ? AppColors.blush : AppColors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onToggle,
          onLongPress: onEdit,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: taken
                    ? AppColors.magenta.withValues(alpha: 0.35)
                    : AppColors.mistPink,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.softPink,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        timeLabel.split(' ').first,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.magenta,
                        ),
                      ),
                      Text(
                        timeLabel.split(' ').length > 1
                            ? timeLabel.split(' ').last
                            : '',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                          decoration:
                              taken ? TextDecoration.lineThrough : null,
                          decorationColor: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          item.dose,
                          if (item.withFood) 'with food',
                        ].join(' · '),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  taken
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 32,
                  color: taken ? AppColors.magenta : AppColors.mistPink,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MedicineEditorSheet extends StatefulWidget {
  const _MedicineEditorSheet({
    this.existing,
    this.preset,
  });

  final _MedicineItem? existing;
  final _Preset? preset;

  @override
  State<_MedicineEditorSheet> createState() => _MedicineEditorSheetState();
}

class _MedicineEditorSheetState extends State<_MedicineEditorSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _doseCtrl;
  late TimeOfDay _time;
  late bool _withFood;
  late String _category;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    final p = widget.preset;
    _nameCtrl = TextEditingController(text: e?.name ?? p?.name ?? '');
    _doseCtrl = TextEditingController(text: e?.dose ?? p?.dose ?? '1 tablet');
    _time = e?.time ?? TimeOfDay(hour: p?.hour ?? 9, minute: p?.minute ?? 0);
    _withFood = e?.withFood ?? p?.withFood ?? false;
    _category = e?.category ?? p?.category ?? 'other';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _doseCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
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
    if (picked != null && mounted) setState(() => _time = picked);
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    final dose = _doseCtrl.text.trim();
    Navigator.pop(
      context,
      _MedicineItem(
        id: widget.existing?.id ??
            'med_${DateTime.now().millisecondsSinceEpoch}',
        name: name,
        dose: dose.isEmpty ? '1 tablet' : dose,
        time: _time,
        withFood: _withFood,
        enabled: widget.existing?.enabled ?? true,
        category: _category,
        taken: widget.existing?.taken ?? false,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final editing = widget.existing != null;

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(28),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.mistPink,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                editing ? 'Edit' : 'Add reminder',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _nameCtrl,
                autofocus: !editing && widget.preset == null,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Name',
                  filled: true,
                  fillColor: AppColors.softPink,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppColors.magenta,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _doseCtrl,
                decoration: InputDecoration(
                  labelText: 'Dose',
                  hintText: 'e.g. 1 tablet',
                  filled: true,
                  fillColor: AppColors.softPink,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: AppColors.magenta,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Material(
                color: AppColors.softPink,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: _pickTime,
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          color: AppColors.magenta,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _time.format(context),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        const Text(
                          'Change',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.magenta,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Take with food',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                value: _withFood,
                activeColor: AppColors.magenta,
                onChanged: (v) => setState(() => _withFood = v),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  child: Text(
                    editing ? 'Save' : 'Add',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                    ),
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
