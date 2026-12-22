import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

const _kBg = Color(0xFFFFF5F7);
const _kBorder = Color(0xFFF0D5DE);
const _kText = Color(0xFF2C2430);
const _kMuted = Color(0xFF8A7A84);
const _kJourneyId = 'new_mother';

const _kHeroCalendar = 'assets/images/vaccine_hero_calendar.png';
const _kHeroAppointment = 'assets/images/vaccine_hero_appointment.png';
const _kCalendarIcon = 'assets/images/vaccine_icon_calendar.png';
const _kCheckIcon = 'assets/images/vaccine_icon_check.png';
const _kBabyFace = 'assets/images/new_mother_baby_face.png';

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

String _shortDate(DateTime d) => '${_months[d.month - 1]} ${d.day}';

String _longDate(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';

String _formatTime(DateTime at) {
  final h = at.hour % 12 == 0 ? 12 : at.hour % 12;
  final m = at.minute.toString().padLeft(2, '0');
  final period = at.hour >= 12 ? 'PM' : 'AM';
  return '$h:$m $period';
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

String _vaccineError(Object error) {
  try {
    return UserRepository.instance.messageFor(error);
  } catch (_) {
    return 'Could not update vaccine reminders.';
  }
}

class VaccineReminder {
  const VaccineReminder({
    required this.id,
    required this.name,
    required this.at,
    required this.completed,
    this.dose = '',
    this.clinic = '',
    this.note = '',
    this.reminderEnabled = false,
    this.remindBeforeDays = 1,
    this.completedAt,
    this.dueDay = 0,
    this.custom = false,
    this.timing = '',
    this.iconKey = 'syringe',
  });

  final String id;
  final String name;
  final DateTime at;
  final bool completed;
  final String dose;
  final String clinic;
  final String note;
  final bool reminderEnabled;
  final int remindBeforeDays;
  final DateTime? completedAt;
  final int dueDay;
  final bool custom;
  final String timing;
  final String iconKey;

  String get doseLabel =>
      dose.trim().isEmpty ? 'As advised by clinic' : dose.trim();

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'timing': timing,
    'dueDay': dueDay,
    'iconKey': iconKey,
    'status': completed ? 'completed' : 'upcoming',
    'completedAtMs': completedAt?.millisecondsSinceEpoch,
    'note': note,
    'clinic': clinic,
    'dose': dose,
    'custom': custom,
    'reminderEnabled': reminderEnabled,
    'remindBeforeDays': remindBeforeDays,
    'dateMs': DateTime(at.year, at.month, at.day).millisecondsSinceEpoch,
    'hour': at.hour,
    'minute': at.minute,
  };
}

VaccineReminder _reminderFromMap(Map<String, dynamic> raw, DateTime birth) {
  final dateMs = (raw['dateMs'] as num?)?.toInt();
  final dueDay = (raw['dueDay'] as num?)?.toInt() ?? 0;
  final day = dateMs != null && dateMs > 0
      ? DateTime.fromMillisecondsSinceEpoch(dateMs)
      : birth.add(Duration(days: dueDay));
  final hour = (raw['hour'] as num?)?.toInt() ?? 9;
  final minute = (raw['minute'] as num?)?.toInt() ?? 0;
  final completedMs = (raw['completedAtMs'] as num?)?.toInt();
  return VaccineReminder(
    id: raw['id']?.toString() ?? '',
    name: raw['name']?.toString() ?? 'Vaccine',
    at: DateTime(day.year, day.month, day.day, hour, minute),
    completed: raw['status']?.toString() == 'completed',
    dose: raw['dose']?.toString() ?? '',
    clinic: raw['clinic']?.toString() ?? '',
    note: raw['note']?.toString() ?? '',
    reminderEnabled: raw['reminderEnabled'] == true,
    remindBeforeDays: (raw['remindBeforeDays'] as num?)?.toInt() ?? 1,
    completedAt: completedMs == null || completedMs <= 0
        ? null
        : DateTime.fromMillisecondsSinceEpoch(completedMs),
    dueDay: dueDay,
    custom: raw['custom'] == true,
    timing: raw['timing']?.toString() ?? '',
    iconKey: raw['iconKey']?.toString() ?? 'syringe',
  );
}

Future<void> _syncVaccineNotifications() async {
  try {
    await ReminderNotificationService.instance.syncFromRepository(
      journeyId: _kJourneyId,
    );
  } catch (_) {}
}

class NewMotherVaccineTrackerScreen extends StatefulWidget {
  const NewMotherVaccineTrackerScreen({
    super.key,
    this.babyName = 'Baby',
    this.daysPostpartum,
  });

  final String babyName;
  final int? daysPostpartum;

  @override
  State<NewMotherVaccineTrackerScreen> createState() =>
      _NewMotherVaccineTrackerScreenState();
}

class _NewMotherVaccineTrackerScreenState
    extends State<NewMotherVaccineTrackerScreen> {
  bool _loading = true;
  bool _recordedTab = false;
  List<VaccineReminder> _items = [];
  late String _babyName = widget.babyName;
  DateTime _birth = DateTime.now();
  int? _daysOld;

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
        repo.getBabyVaccineSchedule(journeyId: _kJourneyId),
        repo.hydrateLocalFromJourney(_kJourneyId),
      ]);
      final data = results[0] as Map<String, dynamic>;
      final journeyRaw = results[1];
      final journey = journeyRaw is Map<String, dynamic> ? journeyRaw : null;

      var name = widget.babyName.trim().isNotEmpty
          ? widget.babyName.trim()
          : 'Baby';
      DateTime? delivery;
      if (journey != null) {
        final personalize = journey['personalize'];
        if (personalize is Map) {
          final map = Map<String, dynamic>.from(personalize);
          final bn = map['babyName']?.toString().trim();
          if (bn != null && bn.isNotEmpty) name = bn;
          delivery = _readDate(map['deliveryDate']);
        }
        final dates = journey['dates'];
        if (dates is Map) {
          delivery ??= _readDate(dates['deliveryDate']);
        }
        final jBaby = journey['babyName']?.toString().trim();
        if (jBaby != null && jBaby.isNotEmpty) name = jBaby;
      }
      if (delivery == null && widget.daysPostpartum != null) {
        delivery = DateTime.now().subtract(
          Duration(days: widget.daysPostpartum!),
        );
      }
      delivery ??= DateTime.now();
      final birth = DateTime(delivery.year, delivery.month, delivery.day);
      final today = DateTime.now();
      final days = DateTime(
        today.year,
        today.month,
        today.day,
      ).difference(birth).inDays;

      final items = [
        for (final raw
            in ((data['items'] as List?) ?? const []).whereType<Map>())
          _reminderFromMap(Map<String, dynamic>.from(raw), birth),
      ];
      if (!mounted) return;
      setState(() {
        _babyName = name;
        _birth = birth;
        _daysOld = days;
        _items = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<VaccineReminder> get _upcoming {
    final list = [
      for (final item in _items)
        if (!item.completed) item,
    ];
    list.sort((a, b) => a.at.compareTo(b.at));
    return list;
  }

  List<VaccineReminder> get _recorded {
    final list = [
      for (final item in _items)
        if (item.completed) item,
    ];
    list.sort(
      (a, b) => (b.completedAt ?? b.at).compareTo(a.completedAt ?? a.at),
    );
    return list;
  }

  Future<void> _openAdd({VaccineReminder? existing}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddVaccineReminderScreen(
          existing: existing,
          birth: _birth,
          items: _items,
        ),
      ),
    );
    if (saved == true && mounted) await _load();
  }

  Future<void> _openDetails(VaccineReminder item) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            VaccineDetailsScreen(item: item, birth: _birth, items: _items),
      ),
    );
    if (changed == true && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final upcoming = _upcoming;
    final recorded = _recorded;
    final next = upcoming.isEmpty ? null : upcoming.first;
    final visible = _recordedTab ? recorded : upcoming;
    final age = _daysOld == null ? null : _ageLabel(_daysOld!);
    final babyLine = age == null ? _babyName : '$_babyName · $age';

    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : Column(
                children: [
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
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              IconButton(
                                onPressed: () =>
                                    Navigator.of(context).maybePop(),
                                icon: const Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  size: 18,
                                ),
                                color: _kText,
                              ),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    _recordedTab
                                        ? 'Vaccination\nhistory'
                                        : 'Vaccine\nreminders',
                                    style: const TextStyle(
                                      fontSize: 28,
                                      height: 1.05,
                                      fontWeight: FontWeight.w800,
                                      color: _kText,
                                    ),
                                  ),
                                ),
                              ),
                              Image.asset(
                                _kHeroCalendar,
                                width: 78,
                                height: 78,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: _kBorder),
                            ),
                            child: Row(
                              children: [
                                ClipOval(
                                  child: Image.asset(
                                    _kBabyFace,
                                    width: 42,
                                    height: 42,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    babyLine,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: _kText,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: _kMuted,
                                ),
                              ],
                            ),
                          ),
                          if (!_recordedTab) ...[
                            const SizedBox(height: 16),
                            const Text(
                              'Next appointment',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: _kMuted,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _NextAppointmentCard(
                              item: next,
                              onTap: next == null
                                  ? null
                                  : () => _openDetails(next),
                            ),
                          ],
                          const SizedBox(height: 14),
                          _TabSwitch(
                            recorded: _recordedTab,
                            onChanged: (value) =>
                                setState(() => _recordedTab = value),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _recordedTab
                                ? 'Recorded vaccinations'
                                : 'Appointments',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: _kText,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (visible.isEmpty)
                            _EmptyCard(
                              _recordedTab
                                  ? 'No vaccinations recorded yet.'
                                  : 'No upcoming vaccine reminders.',
                            )
                          else
                            for (final item in visible) ...[
                              _recordedTab
                                  ? _RecordedCard(
                                      item: item,
                                      onTap: () => _openDetails(item),
                                    )
                                  : _AppointmentCard(
                                      item: item,
                                      onTap: () => _openDetails(item),
                                    ),
                              const SizedBox(height: 10),
                            ],
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: () => _openAdd(),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text(
                          'Add reminder',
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
                  ),
                ],
              ),
      ),
    );
  }
}

class AddVaccineReminderScreen extends StatefulWidget {
  const AddVaccineReminderScreen({
    super.key,
    required this.birth,
    required this.items,
    this.existing,
  });

  final DateTime birth;
  final List<VaccineReminder> items;
  final VaccineReminder? existing;

  @override
  State<AddVaccineReminderScreen> createState() =>
      _AddVaccineReminderScreenState();
}

class _AddVaccineReminderScreenState extends State<AddVaccineReminderScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _doseCtrl;
  late final TextEditingController _clinicCtrl;
  late final TextEditingController _notesCtrl;
  DateTime? _date;
  TimeOfDay? _time;
  bool _reminderOn = true;
  int _remindBeforeDays = 1;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameCtrl = TextEditingController(text: existing?.name ?? '');
    _doseCtrl = TextEditingController(text: existing?.dose ?? '');
    _clinicCtrl = TextEditingController(text: existing?.clinic ?? '');
    _notesCtrl = TextEditingController(text: existing?.note ?? '');
    if (existing != null) {
      _date = DateTime(existing.at.year, existing.at.month, existing.at.day);
      _time = TimeOfDay(hour: existing.at.hour, minute: existing.at.minute);
      _reminderOn = existing.reminderEnabled;
      _remindBeforeDays = existing.remindBeforeDays;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _doseCtrl.dispose();
    _clinicCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 3),
    );
    if (picked == null || !mounted) return;
    setState(() => _date = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? TimeOfDay.now(),
    );
    if (picked == null || !mounted) return;
    setState(() => _time = picked);
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty || _date == null || _time == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter vaccine name, date, and time')),
      );
      return;
    }
    final existing = widget.existing;
    final at = DateTime(
      _date!.year,
      _date!.month,
      _date!.day,
      _time!.hour,
      _time!.minute,
    );
    final saved = VaccineReminder(
      id: existing?.id ?? 'vax_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      at: at,
      completed: existing?.completed ?? false,
      dose: _doseCtrl.text.trim(),
      clinic: _clinicCtrl.text.trim(),
      note: _notesCtrl.text.trim(),
      reminderEnabled: _reminderOn,
      remindBeforeDays: _remindBeforeDays,
      completedAt: existing?.completedAt,
      dueDay: existing?.dueDay ?? 0,
      custom: existing?.custom ?? true,
      timing: existing?.timing ?? '',
      iconKey: existing?.iconKey ?? 'syringe',
    );
    final next = <Map<String, dynamic>>[
      for (final item in widget.items)
        if (item.id != saved.id) item.toMap(),
      saved.toMap(),
    ];
    setState(() => _saving = true);
    try {
      await UserRepository.instance.saveBabyVaccineItems(
        journeyId: _kJourneyId,
        items: next,
      );
      await _syncVaccineNotifications();
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_vaccineError(error))));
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
            _SimpleHeader(
              title: editing ? 'Edit vaccine reminder' : 'Add vaccine reminder',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                children: [
                  const _FieldLabel('Vaccine name *'),
                  _IconField(
                    icon: Icons.vaccines_outlined,
                    controller: _nameCtrl,
                    hint: 'Enter vaccine name',
                  ),
                  const SizedBox(height: 14),
                  const _FieldLabel('Dose number (optional)'),
                  _IconField(
                    icon: Icons.layers_outlined,
                    controller: _doseCtrl,
                    hint: 'As advised by clinic',
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _FieldLabel('Date *'),
                            _PickerBox(
                              icon: Icons.calendar_today_outlined,
                              label: _date == null
                                  ? 'Select date'
                                  : _longDate(_date!),
                              onTap: _pickDate,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _FieldLabel('Time *'),
                            _PickerBox(
                              icon: Icons.schedule,
                              label: _time == null
                                  ? 'Select time'
                                  : _time!.format(context),
                              onTap: _pickTime,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const _FieldLabel('Clinic (optional)'),
                  _IconField(
                    icon: Icons.apartment_outlined,
                    controller: _clinicCtrl,
                    hint: 'Enter clinic name',
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Reminder',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: _kText,
                          ),
                        ),
                      ),
                      Switch(
                        value: _reminderOn,
                        activeThumbColor: Colors.white,
                        activeTrackColor: AppColors.magenta,
                        onChanged: (value) =>
                            setState(() => _reminderOn = value),
                      ),
                    ],
                  ),
                  const _FieldLabel('Remind me *'),
                  DropdownButtonFormField<int>(
                    initialValue: _remindBeforeDays,
                    decoration: _inputDecoration(''),
                    items: const [
                      DropdownMenuItem(value: 0, child: Text('On the day')),
                      DropdownMenuItem(value: 1, child: Text('1 day before')),
                      DropdownMenuItem(value: 2, child: Text('2 days before')),
                    ],
                    onChanged: _reminderOn
                        ? (value) {
                            if (value == null) return;
                            setState(() => _remindBeforeDays = value);
                          }
                        : null,
                  ),
                  const SizedBox(height: 14),
                  const _FieldLabel('Notes (optional)'),
                  TextField(
                    controller: _notesCtrl,
                    maxLines: 3,
                    decoration: _inputDecoration(
                      'Add any notes (e.g. things to bring)',
                    ),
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
                        _saving ? 'Saving…' : 'Save reminder',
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

class VaccineDetailsScreen extends StatelessWidget {
  const VaccineDetailsScreen({
    super.key,
    required this.item,
    required this.birth,
    required this.items,
  });

  final VaccineReminder item;
  final DateTime birth;
  final List<VaccineReminder> items;

  Future<void> _record(BuildContext context) async {
    final next = [
      for (final current in items)
        current.id == item.id
            ? VaccineReminder(
                id: current.id,
                name: current.name,
                at: current.at,
                completed: true,
                dose: current.dose,
                clinic: current.clinic,
                note: current.note,
                reminderEnabled: false,
                remindBeforeDays: current.remindBeforeDays,
                completedAt: DateTime.now(),
                dueDay: current.dueDay,
                custom: current.custom,
                timing: current.timing,
                iconKey: current.iconKey,
              ).toMap()
            : current.toMap(),
    ];
    try {
      await UserRepository.instance.saveBabyVaccineItems(
        journeyId: _kJourneyId,
        items: next,
      );
      await _syncVaccineNotifications();
      if (context.mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_vaccineError(error))));
    }
  }

  Future<void> _edit(BuildContext context) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddVaccineReminderScreen(
          existing: item,
          birth: birth,
          items: items,
        ),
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
          'Delete reminder?',
          style: TextStyle(fontWeight: FontWeight.w800, color: _kText),
        ),
        content: Text('Remove ${item.name}.'),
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
      await UserRepository.instance.deleteBabyVaccineItem(
        journeyId: _kJourneyId,
        vaccineId: item.id,
      );
      await _syncVaccineNotifications();
      if (context.mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_vaccineError(error))));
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
            const _SimpleHeader(title: 'Vaccine details'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: _kText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF0F5),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          item.completed ? 'Recorded' : 'Scheduled',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppColors.magenta,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Image.asset(_kHeroCalendar, width: 84, height: 84),
              ],
            ),
            const SizedBox(height: 16),
            _DetailLine(
              icon: Icons.calendar_today_outlined,
              label: 'Date',
              value: _shortDate(item.at),
            ),
            _DetailLine(
              icon: Icons.schedule,
              label: 'Time',
              value: _formatTime(item.at),
            ),
            _DetailLine(
              icon: Icons.apartment_outlined,
              label: 'Clinic',
              value: item.clinic.trim().isEmpty ? '—' : item.clinic,
            ),
            _DetailLine(
              icon: Icons.layers_outlined,
              label: 'Dose',
              value: item.doseLabel,
            ),
            _DetailLine(
              icon: Icons.notifications_none_rounded,
              label: 'Reminder',
              value: item.reminderEnabled ? 'On' : 'Off',
            ),
            _DetailLine(
              icon: Icons.notes_outlined,
              label: 'Notes',
              value: item.note.trim().isEmpty ? '—' : item.note,
            ),
            const SizedBox(height: 8),
            const Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: _kMuted),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Record only after vaccination is given.',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _kMuted,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (!item.completed)
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () => _record(context),
                  icon: const Icon(Icons.check_rounded),
                  label: const Text(
                    'Record vaccination',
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
            if (!item.completed) const SizedBox(height: 10),
            SizedBox(
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () => _edit(context),
                icon: const Icon(Icons.edit_outlined),
                label: const Text(
                  'Edit reminder',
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
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: () => _delete(context),
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text(
                'Delete reminder',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              style: TextButton.styleFrom(foregroundColor: AppColors.magenta),
            ),
          ],
        ),
      ),
    );
  }
}

class _SimpleHeader extends StatelessWidget {
  const _SimpleHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 4, 8, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
            color: _kText,
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: _kText,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _NextAppointmentCard extends StatelessWidget {
  const _NextAppointmentCard({required this.item, this.onTap});

  final VaccineReminder? item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item?.name ?? 'No upcoming appointment',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (item != null)
                      Row(
                        children: [
                          Image.asset(_kCalendarIcon, width: 18, height: 18),
                          const SizedBox(width: 6),
                          Text(
                            '${_shortDate(item!.at)} · ${_formatTime(item!.at)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: _kMuted,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              Image.asset(_kHeroAppointment, width: 72, height: 72),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabSwitch extends StatelessWidget {
  const _TabSwitch({required this.recorded, required this.onChanged});

  final bool recorded;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _TabButton(
            label: 'Upcoming',
            selected: !recorded,
            onTap: () => onChanged(false),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _TabButton(
            label: 'Recorded',
            selected: recorded,
            onTap: () => onChanged(true),
          ),
        ),
      ],
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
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

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({required this.item, required this.onTap});

  final VaccineReminder item;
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
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Image.asset(_kCalendarIcon, width: 42, height: 42),
              const SizedBox(width: 10),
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
                    const SizedBox(height: 2),
                    Text(
                      '${_shortDate(item.at)} · ${_formatTime(item.at)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _kMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const Text(
                'View details',
                style: TextStyle(fontWeight: FontWeight.w700, color: _kMuted),
              ),
              const Icon(Icons.chevron_right_rounded, color: _kMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordedCard extends StatelessWidget {
  const _RecordedCard({required this.item, required this.onTap});

  final VaccineReminder item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final when = item.completedAt ?? item.at;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Image.asset(_kCheckIcon, width: 36, height: 36),
              const SizedBox(width: 10),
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
                    Row(
                      children: [
                        Image.asset(_kCalendarIcon, width: 16, height: 16),
                        const SizedBox(width: 4),
                        Text(
                          'Administered on ${_shortDate(when)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: _kMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE7F6EC),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'Recorded by you',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF3E8E5A),
                        ),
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

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: _kMuted),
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
          Flexible(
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

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w800, color: _kText),
      ),
    );
  }
}

class _IconField extends StatelessWidget {
  const _IconField({
    required this.icon,
    required this.controller,
    required this.hint,
  });

  final IconData icon;
  final TextEditingController controller;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      decoration: _inputDecoration(
        hint,
      ).copyWith(prefixIcon: Icon(icon, color: AppColors.magenta, size: 20)),
    );
  }
}

class _PickerBox extends StatelessWidget {
  const _PickerBox({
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
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _kBorder),
          ),
          child: Row(
            children: [
              Icon(icon, size: 16, color: AppColors.magenta),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _kMuted,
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
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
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
