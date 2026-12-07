import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'pregnant_needs_dates_gate.dart';

abstract final class _Cu {
  static const bg = Color(0xFFF7F7F8);
  static const card = Color(0xFFFFFFFF);
  static const ink = Color(0xFF2C2C2E);
  static const muted = Color(0xFF8E8E93);
  static const pink = AppColors.magenta;
  static const pinkSoft = Color(0xFFF8E4EC);
  static const prepBg = Color(0xFFF3E8F5);
  static const green = Color(0xFF2E9E6F);
  static const greenSoft = Color(0xFFE8F6EF);
  static const border = Color(0xFFE8E8EA);
  static const segmentIdle = Color(0xFFF0F0F2);
}

class _CheckupType {
  const _CheckupType({
    required this.id,
    required this.label,
    required this.recommendedLabel,
    this.weekHint,
  });

  final String id;
  final String label;
  final String recommendedLabel;
  final String? weekHint;
}

abstract final class _CheckupCatalog {
  static const types = <_CheckupType>[
    _CheckupType(
      id: 'routine',
      label: 'Routine Prenatal Checkup',
      recommendedLabel: 'Routine Prenatal Checkup',
    ),
    _CheckupType(
      id: 't1',
      label: '1st Trimester Checkup',
      recommendedLabel: '1st Trimester (6-12 weeks)',
      weekHint: '6–12 weeks',
    ),
    _CheckupType(
      id: 'nt_scan',
      label: 'NT Scan',
      recommendedLabel: 'NT Scan (11-14 weeks)',
      weekHint: '11–14 weeks',
    ),
    _CheckupType(
      id: 'anomaly',
      label: 'Anomaly Scan',
      recommendedLabel: 'Anomaly Scan (18-22 weeks)',
      weekHint: '18–22 weeks',
    ),
    _CheckupType(
      id: 'glucose',
      label: 'Glucose Test',
      recommendedLabel: 'Glucose Test (24-28 weeks)',
      weekHint: '24–28 weeks',
    ),
    _CheckupType(
      id: 'growth',
      label: 'Growth Scan',
      recommendedLabel: 'Growth Scan (28-36 weeks)',
      weekHint: '28–36 weeks',
    ),
    _CheckupType(
      id: 't3',
      label: '3rd Trimester Checkup',
      recommendedLabel: '3rd Trimester Checkups',
      weekHint: '28–40 weeks',
    ),
    _CheckupType(
      id: 'custom',
      label: 'Other / Custom',
      recommendedLabel: 'Other / Custom',
    ),
  ];

  static const recommendedIds = ['t1', 'nt_scan', 'anomaly', 'glucose', 'growth', 't3'];

  static _CheckupType byId(String id) =>
      types.firstWhere((t) => t.id == id, orElse: () => types.first);

  static _CheckupType? matchTitle(String title) {
    final t = title.trim().toLowerCase();
    for (final type in types) {
      if (type.label.toLowerCase() == t ||
          type.recommendedLabel.toLowerCase() == t) {
        return type;
      }
    }
    if (t.contains('nt')) return byId('nt_scan');
    if (t.contains('anomaly') || t.contains('anatomy')) return byId('anomaly');
    if (t.contains('glucose')) return byId('glucose');
    if (t.contains('growth')) return byId('growth');
    if (t.contains('1st') || t.contains('first trimester')) return byId('t1');
    if (t.contains('3rd') || t.contains('third')) return byId('t3');
    if (t.contains('routine') || t.contains('prenatal') || t.contains('month')) {
      return byId('routine');
    }
    return null;
  }
}

class _Checkup {
  const _Checkup({
    required this.id,
    required this.title,
    required this.typeId,
    required this.done,
    this.dateMs,
    this.hour,
    this.minute,
    this.hospital = '',
    this.note = '',
    this.prepDone = const {},
    this.reminderEnabled = true,
  });

  final String id;
  final String title;
  final String typeId;
  final bool done;
  final int? dateMs;
  final int? hour;
  final int? minute;
  final String hospital;
  final String note;
  final Set<String> prepDone;
  final bool reminderEnabled;

  bool get isScheduled => dateMs != null && dateMs! > 0;

  DateTime? get date =>
      dateMs == null ? null : DateTime.fromMillisecondsSinceEpoch(dateMs!);

  TimeOfDay? get time => hour == null || minute == null
      ? null
      : TimeOfDay(hour: hour!, minute: minute!);

  DateTime? get dateTime {
    if (date == null) return null;
    final t = time ?? const TimeOfDay(hour: 10, minute: 0);
    return DateTime(date!.year, date!.month, date!.day, t.hour, t.minute);
  }

  static const defaultPrep = [
    'Carry previous reports',
    'List questions for the doctor',
    'Drink water (if advised)',
  ];

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'typeId': typeId,
        'note': note,
        'hospital': hospital,
        'done': done,
        if (dateMs != null) 'dateMs': dateMs,
        if (hour != null) 'hour': hour,
        if (minute != null) 'minute': minute,
        'reminderEnabled': reminderEnabled && !done && isScheduled,
        if (hour != null) 'reminderHour': hour,
        if (minute != null) 'reminderMinute': minute,
        'isCustom': typeId == 'custom' || typeId == 'routine',
        'prepDone': prepDone.toList(),
      };

  factory _Checkup.fromMap(Map<String, dynamic> map) {
    final title = map['title']?.toString() ?? 'Checkup';
    final typeId = map['typeId']?.toString() ??
        _CheckupCatalog.matchTitle(title)?.id ??
        'routine';
    final prepRaw = map['prepDone'];
    final prep = <String>{};
    if (prepRaw is List) {
      for (final e in prepRaw) {
        final s = e?.toString() ?? '';
        if (s.isNotEmpty) prep.add(s);
      }
    }
    return _Checkup(
      id: map['id']?.toString() ?? '',
      title: title,
      typeId: typeId,
      done: map['done'] == true,
      dateMs: (map['dateMs'] as num?)?.toInt(),
      hour: (map['hour'] as num?)?.toInt(),
      minute: (map['minute'] as num?)?.toInt(),
      hospital: map['hospital']?.toString() ??
          map['place']?.toString() ??
          map['doctor']?.toString() ??
          '',
      note: map['note']?.toString() ?? map['subtitle']?.toString() ?? '',
      prepDone: prep,
      reminderEnabled: map['reminderEnabled'] != false,
    );
  }

  _Checkup copyWith({
    String? title,
    String? typeId,
    bool? done,
    int? dateMs,
    int? hour,
    int? minute,
    String? hospital,
    String? note,
    Set<String>? prepDone,
    bool? reminderEnabled,
    bool clearDate = false,
  }) {
    return _Checkup(
      id: id,
      title: title ?? this.title,
      typeId: typeId ?? this.typeId,
      done: done ?? this.done,
      dateMs: clearDate ? null : (dateMs ?? this.dateMs),
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      hospital: hospital ?? this.hospital,
      note: note ?? this.note,
      prepDone: prepDone ?? this.prepDone,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
    );
  }
}

/// Pregnancy checkup hub — Upcoming / Completed + Add / Details flow.
class PregnantCheckupsScreen extends StatefulWidget {
  const PregnantCheckupsScreen({super.key, required this.weeksPregnant});

  final int weeksPregnant;

  @override
  State<PregnantCheckupsScreen> createState() => _PregnantCheckupsScreenState();
}

class _PregnantCheckupsScreenState extends State<PregnantCheckupsScreen> {
  static const _journeyId = 'pregnant';
  static const _toolType = 'checkups';
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  bool _loading = true;
  bool _showUpcoming = true;
  List<_Checkup> _items = const [];

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.ensureWeeksPregnant(widget.weeksPregnant);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final maps = await UserRepository.instance.getProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
      );
      if (!mounted) return;
      final items = <_Checkup>[];
      for (final m in maps) {
        final c = _Checkup.fromMap(m);
        if (c.id.isEmpty) continue;
        // Keep scheduled or completed appointments in the hub list.
        // Skip bare recommended templates without a date from the old guide.
        if (!c.isScheduled && !c.done) continue;
        items.add(c);
      }
      items.sort((a, b) {
        final aMs = a.dateTime?.millisecondsSinceEpoch ?? 0;
        final bMs = b.dateTime?.millisecondsSinceEpoch ?? 0;
        return aMs.compareTo(bMs);
      });
      setState(() {
        _items = items;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _items = const [];
        _loading = false;
      });
    }
  }

  Future<void> _persist(List<_Checkup> next) async {
    try {
      await UserRepository.instance.saveProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
        items: [for (final c in next) c.toMap()],
      );
      try {
        await UserRepository.instance.syncJourneyNotificationsInbox(
          journeyId: _journeyId,
        );
      } catch (_) {}
      try {
        await ReminderNotificationService.instance.syncFromRepository(
          journeyId: _journeyId,
        );
      } catch (_) {}
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    }
  }

  List<_Checkup> get _upcoming =>
      _items.where((c) => !c.done && c.isScheduled).toList()
        ..sort((a, b) {
          final aMs = a.dateTime?.millisecondsSinceEpoch ?? 0;
          final bMs = b.dateTime?.millisecondsSinceEpoch ?? 0;
          return aMs.compareTo(bMs);
        });

  List<_Checkup> get _completed =>
      _items.where((c) => c.done).toList()
        ..sort((a, b) {
          final aMs = a.dateTime?.millisecondsSinceEpoch ?? 0;
          final bMs = b.dateTime?.millisecondsSinceEpoch ?? 0;
          return bMs.compareTo(aMs);
        });

  bool _recommendedDone(String typeId) =>
      _items.any((c) => c.done && c.typeId == typeId);

  String _formatDate(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';

  String _formatTime(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $period';
  }

  String _whenLabel(_Checkup c) {
    if (c.date == null) return 'No date set';
    final date = _formatDate(c.date!);
    if (c.time == null) return date;
    return '$date • ${_formatTime(c.time!)}';
  }

  Future<void> _openAdd({String? typeId, _Checkup? existing}) async {
    final result = await Navigator.of(context).push<_Checkup>(
      MaterialPageRoute(
        builder: (_) => _AddCheckupScreen(
          weeksPregnant: UserPreferences.instance.weeksPregnant,
          initial: existing,
          presetTypeId: typeId,
          formatDate: _formatDate,
          formatTime: _formatTime,
        ),
      ),
    );
    if (result == null || !mounted) return;
    final next = List<_Checkup>.from(_items);
    final i = next.indexWhere((e) => e.id == result.id);
    if (i >= 0) {
      next[i] = result;
    } else {
      next.add(result);
    }
    setState(() => _items = next);
    await _persist(next);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(existing != null ? 'Checkup updated' : 'Checkup saved'),
      ),
    );
  }

  Future<void> _openDetails(_Checkup item) async {
    final result = await Navigator.of(context).push<_CheckupDetailResult>(
      MaterialPageRoute(
        builder: (_) => _CheckupDetailsScreen(
          checkup: item,
          formatDate: _formatDate,
          formatTime: _formatTime,
        ),
      ),
    );
    if (result == null || !mounted) return;

    var next = List<_Checkup>.from(_items);
    final i = next.indexWhere((e) => e.id == result.checkup.id);

    if (result.deleted) {
      if (i >= 0) next.removeAt(i);
    } else if (i >= 0) {
      next[i] = result.checkup;
    } else {
      next.add(result.checkup);
    }

    setState(() {
      _items = next;
      if (result.checkup.done) _showUpcoming = false;
    });
    await _persist(next);

    if (result.openedEditor) {
      await _openAdd(existing: result.checkup);
    }
  }

  @override
  Widget build(BuildContext context) {
    final upcoming = _upcoming;
    final completed = _completed;
    final list = _showUpcoming ? upcoming : completed;

    return Scaffold(
      backgroundColor: _Cu.bg,
      appBar: AppBar(
        backgroundColor: _Cu.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _Cu.ink,
          ),
        ),
        title: const Text(
          'Pregnancy Checkups',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: _Cu.ink,
          ),
        ),
        centerTitle: true,
      ),
      body: PregnantDatesGate(
        message:
            'Checkups are timed to your pregnancy week. Add your date to unlock this list.',
        onDatesAdded: () {
          setState(() {});
          _load();
        },
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: _Cu.pink),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: _SegmentTabs(
                      upcomingCount: upcoming.length,
                      completedCount: completed.length,
                      showUpcoming: _showUpcoming,
                      onChanged: (v) => setState(() => _showUpcoming = v),
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: _Cu.pink,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                        children: [
                          if (list.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 36),
                              child: Center(
                                child: Text(
                                  _showUpcoming
                                      ? 'No upcoming checkups yet.\nTap + Add Checkup to schedule one.'
                                      : 'No completed checkups yet.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    height: 1.4,
                                    fontWeight: FontWeight.w500,
                                    color: _Cu.muted,
                                  ),
                                ),
                              ),
                            )
                          else
                            for (final item in list) ...[
                              _AppointmentCard(
                                title: item.title,
                                whenLabel: _whenLabel(item),
                                completed: item.done,
                                onTap: () => _openDetails(item),
                              ),
                              const SizedBox(height: 10),
                            ],
                          if (_showUpcoming) ...[
                            const SizedBox(height: 18),
                            const Text(
                              'Recommended Checkups',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: _Cu.ink,
                              ),
                            ),
                            const SizedBox(height: 12),
                            for (final id in _CheckupCatalog.recommendedIds) ...[
                              _RecommendedRow(
                                label: _CheckupCatalog.byId(id).recommendedLabel,
                                done: _recommendedDone(id),
                                onTap: () => _openAdd(typeId: id),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
      bottomNavigationBar: UserPreferences.instance.hasPregnancyDates
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: () => _openAdd(),
                    style: FilledButton.styleFrom(
                      backgroundColor: _Cu.pink,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    child: const Text(
                      '+ Add Checkup',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

class _SegmentTabs extends StatelessWidget {
  const _SegmentTabs({
    required this.upcomingCount,
    required this.completedCount,
    required this.showUpcoming,
    required this.onChanged,
  });

  final int upcomingCount;
  final int completedCount;
  final bool showUpcoming;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _Cu.segmentIdle,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegChip(
              label: 'Upcoming ($upcomingCount)',
              selected: showUpcoming,
              onTap: () => onChanged(true),
            ),
          ),
          Expanded(
            child: _SegChip(
              label: 'Completed ($completedCount)',
              selected: !showUpcoming,
              onTap: () => onChanged(false),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegChip extends StatelessWidget {
  const _SegChip({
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
      color: selected ? _Cu.pink : Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : _Cu.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  const _AppointmentCard({
    required this.title,
    required this.whenLabel,
    required this.completed,
    required this.onTap,
  });

  final String title;
  final String whenLabel;
  final bool completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = completed ? _Cu.green : _Cu.pink;
    final bg = completed ? _Cu.greenSoft : _Cu.card;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: completed
                  ? _Cu.green.withValues(alpha: 0.22)
                  : _Cu.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  completed
                      ? Icons.check_rounded
                      : Icons.calendar_month_rounded,
                  color: accent,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _Cu.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      whenLabel,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: _Cu.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: _Cu.muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecommendedRow extends StatelessWidget {
  const _RecommendedRow({
    required this.label,
    required this.done,
    required this.onTap,
  });

  final String label;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _Cu.card,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Icon(
                done ? Icons.check_circle_rounded : Icons.check_circle_outline,
                color: _Cu.pink,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: done ? _Cu.muted : _Cu.ink,
                    decoration: done ? TextDecoration.lineThrough : null,
                  ),
                ),
              ),
              const Icon(
                Icons.add_circle_outline_rounded,
                size: 20,
                color: _Cu.pink,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Add / Edit ─────────────────────────────────────────────────────────────

class _AddCheckupScreen extends StatefulWidget {
  const _AddCheckupScreen({
    required this.weeksPregnant,
    required this.formatDate,
    required this.formatTime,
    this.initial,
    this.presetTypeId,
  });

  final int weeksPregnant;
  final _Checkup? initial;
  final String? presetTypeId;
  final String Function(DateTime) formatDate;
  final String Function(TimeOfDay) formatTime;

  @override
  State<_AddCheckupScreen> createState() => _AddCheckupScreenState();
}

class _AddCheckupScreenState extends State<_AddCheckupScreen> {
  late String _typeId;
  late DateTime _date;
  late TimeOfDay _time;
  late final TextEditingController _hospitalCtrl;
  late final TextEditingController _notesCtrl;

  bool get _editing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    _typeId = i?.typeId ??
        widget.presetTypeId ??
        'routine';
    if (!_CheckupCatalog.types.any((t) => t.id == _typeId)) {
      _typeId = 'routine';
    }
    final now = DateTime.now();
    _date = i?.date ?? DateTime(now.year, now.month, now.day);
    _time = i?.time ?? const TimeOfDay(hour: 17, minute: 30);
    _hospitalCtrl = TextEditingController(text: i?.hospital ?? '');
    _notesCtrl = TextEditingController(text: i?.note ?? '');
    _notesCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _hospitalCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 400)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _Cu.pink,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: _Cu.ink,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: _Cu.pink,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: _Cu.ink,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _time = picked);
  }

  void _save() {
    final type = _CheckupCatalog.byId(_typeId);
    final title = type.id == 'custom' && widget.initial != null
        ? (widget.initial!.title.trim().isEmpty
            ? type.label
            : widget.initial!.title)
        : type.label;
    final day = DateTime(_date.year, _date.month, _date.day);
    final saved = _Checkup(
      id: widget.initial?.id ??
          'cu_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      typeId: _typeId,
      done: widget.initial?.done ?? false,
      dateMs: day.millisecondsSinceEpoch,
      hour: _time.hour,
      minute: _time.minute,
      hospital: _hospitalCtrl.text.trim(),
      note: _notesCtrl.text.trim(),
      prepDone: widget.initial?.prepDone ?? {},
      reminderEnabled: true,
    );
    Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final type = _CheckupCatalog.byId(_typeId);
    return Scaffold(
      backgroundColor: _Cu.bg,
      appBar: AppBar(
        backgroundColor: _Cu.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _Cu.ink,
          ),
        ),
        title: Text(
          _editing ? 'Edit Checkup' : 'Add Checkup',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: _Cu.ink,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _FieldLabel('Checkup Type *'),
          const SizedBox(height: 8),
          _FormTile(
            icon: Icons.medical_services_outlined,
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _typeId,
                isExpanded: true,
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
                items: [
                  for (final t in _CheckupCatalog.types)
                    DropdownMenuItem(
                      value: t.id,
                      child: Text(
                        t.label,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: _Cu.ink,
                        ),
                      ),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _typeId = v);
                },
              ),
            ),
          ),
          if (type.weekHint != null) ...[
            const SizedBox(height: 6),
            Text(
              'Typical window: ${type.weekHint}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: _Cu.muted,
              ),
            ),
          ],
          const SizedBox(height: 16),
          _FieldLabel('Date *'),
          const SizedBox(height: 8),
          _FormTile(
            icon: Icons.calendar_month_rounded,
            onTap: _pickDate,
            child: Text(
              widget.formatDate(_date),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: _Cu.ink,
              ),
            ),
          ),
          const SizedBox(height: 16),
          _FieldLabel('Time *'),
          const SizedBox(height: 8),
          _FormTile(
            icon: Icons.access_time_rounded,
            onTap: _pickTime,
            child: Text(
              widget.formatTime(_time),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: _Cu.ink,
              ),
            ),
          ),
          const SizedBox(height: 16),
          _FieldLabel('Doctor / Hospital (optional)'),
          const SizedBox(height: 8),
          _FormTile(
            icon: Icons.local_hospital_outlined,
            child: TextField(
              controller: _hospitalCtrl,
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                hintText: 'City Women Hospital',
                hintStyle: TextStyle(
                  color: _Cu.muted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: _Cu.ink,
              ),
            ),
          ),
          const SizedBox(height: 16),
          _FieldLabel('Notes (optional)'),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            decoration: BoxDecoration(
              color: _Cu.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _Cu.border),
            ),
            child: Column(
              children: [
                TextField(
                  controller: _notesCtrl,
                  maxLines: 4,
                  maxLength: 200,
                  maxLengthEnforcement: MaxLengthEnforcement.enforced,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: 'Add a short note…',
                    hintStyle: TextStyle(
                      color: _Cu.muted,
                      fontWeight: FontWeight.w500,
                    ),
                    counterText: '',
                  ),
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                    color: _Cu.ink,
                    height: 1.35,
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '${_notesCtrl.text.length}/200',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: _Cu.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: _Cu.pink,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
                ),
              ),
              child: Text(
                _editing ? 'Save Changes' : 'Save Checkup',
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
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
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: _Cu.ink,
      ),
    );
  }
}

class _FormTile extends StatelessWidget {
  const _FormTile({
    required this.icon,
    required this.child,
    this.onTap,
  });

  final IconData icon;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      constraints: const BoxConstraints(minHeight: 52),
      decoration: BoxDecoration(
        color: _Cu.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _Cu.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: _Cu.pink, size: 22),
          const SizedBox(width: 10),
          Expanded(child: child),
        ],
      ),
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: content,
      ),
    );
  }
}

// ─── Details ────────────────────────────────────────────────────────────────

class _CheckupDetailResult {
  const _CheckupDetailResult({
    required this.checkup,
    this.deleted = false,
    this.openedEditor = false,
  });

  final _Checkup checkup;
  final bool deleted;
  final bool openedEditor;
}

class _CheckupDetailsScreen extends StatefulWidget {
  const _CheckupDetailsScreen({
    required this.checkup,
    required this.formatDate,
    required this.formatTime,
  });

  final _Checkup checkup;
  final String Function(DateTime) formatDate;
  final String Function(TimeOfDay) formatTime;

  @override
  State<_CheckupDetailsScreen> createState() => _CheckupDetailsScreenState();
}

class _CheckupDetailsScreenState extends State<_CheckupDetailsScreen> {
  late _Checkup _checkup;

  @override
  void initState() {
    super.initState();
    _checkup = widget.checkup;
  }

  String get _whenLabel {
    if (_checkup.date == null) return 'No date set';
    final date = widget.formatDate(_checkup.date!);
    if (_checkup.time == null) return date;
    return '$date • ${widget.formatTime(_checkup.time!)}';
  }

  void _togglePrep(String item) {
    final next = Set<String>.from(_checkup.prepDone);
    if (next.contains(item)) {
      next.remove(item);
    } else {
      next.add(item);
    }
    setState(() => _checkup = _checkup.copyWith(prepDone: next));
  }

  Future<void> _confirmDone() async {
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (context) => const _MarkDoneDialog(),
    );
    if (ok != true || !mounted) return;
    Navigator.of(context).pop(
      _CheckupDetailResult(checkup: _checkup.copyWith(done: true)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final upcoming = !_checkup.done;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop(
          _CheckupDetailResult(checkup: _checkup),
        );
      },
      child: Scaffold(
      backgroundColor: _Cu.bg,
      appBar: AppBar(
        backgroundColor: _Cu.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(
            _CheckupDetailResult(checkup: _checkup),
          ),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _Cu.ink,
          ),
        ),
        title: const Text(
          'Checkup Details',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: _Cu.ink,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _Cu.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _Cu.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _Cu.pink.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.medical_services_outlined,
                    color: _Cu.pink,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _checkup.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: _Cu.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: upcoming
                              ? _Cu.pink.withValues(alpha: 0.12)
                              : _Cu.greenSoft,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          upcoming ? 'Upcoming' : 'Completed',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: upcoming ? _Cu.pink : _Cu.green,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _InfoRow(
            icon: Icons.calendar_month_rounded,
            label: 'Date & Time',
            value: _whenLabel,
          ),
          const SizedBox(height: 10),
          _InfoRow(
            icon: Icons.local_hospital_outlined,
            label: 'Doctor / Hospital',
            value: _checkup.hospital.isEmpty
                ? 'Not added'
                : _checkup.hospital,
          ),
          const SizedBox(height: 10),
          _InfoRow(
            icon: Icons.notes_rounded,
            label: 'Notes',
            value: _checkup.note.isEmpty ? 'No notes' : _checkup.note,
          ),
          if (upcoming) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
              decoration: BoxDecoration(
                color: _Cu.prepBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Preparation / To-Do',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: _Cu.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final item in _Checkup.defaultPrep)
                    _PrepTile(
                      label: item,
                      checked: _checkup.prepDone.contains(item),
                      onTap: () => _togglePrep(item),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: upcoming
              ? Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop(
                            _CheckupDetailResult(
                              checkup: _checkup,
                              openedEditor: true,
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _Cu.ink,
                          side: const BorderSide(color: _Cu.border),
                          backgroundColor: _Cu.card,
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _confirmDone,
                        icon: const Icon(Icons.check_rounded, size: 18),
                        label: const Text('Mark as Done'),
                        style: FilledButton.styleFrom(
                          backgroundColor: _Cu.pink,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(
                    _CheckupDetailResult(checkup: _checkup),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _Cu.ink,
                    side: const BorderSide(color: _Cu.border),
                    backgroundColor: _Cu.card,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Close'),
                ),
        ),
      ),
    ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _Cu.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _Cu.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _Cu.pink, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _Cu.muted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: _Cu.ink,
                    height: 1.3,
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

class _PrepTile extends StatelessWidget {
  const _PrepTile({
    required this.label,
    required this.checked,
    required this.onTap,
  });

  final String label;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(
              checked
                  ? Icons.check_box_rounded
                  : Icons.check_box_outline_blank_rounded,
              color: _Cu.pink,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: checked ? _Cu.muted : _Cu.ink,
                  decoration: checked ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MarkDoneDialog extends StatelessWidget {
  const _MarkDoneDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: _Cu.pink,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Colors.white,
                size: 34,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Mark this checkup as Done?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: _Cu.ink,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'This will move it to Completed and keep the details for your record.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.4,
                fontWeight: FontWeight.w500,
                color: _Cu.muted,
              ),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, true),
                style: FilledButton.styleFrom(
                  backgroundColor: _Cu.pink,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Yes, Mark as Done',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: TextButton(
                onPressed: () => Navigator.pop(context, false),
                style: TextButton.styleFrom(
                  foregroundColor: _Cu.ink,
                  backgroundColor: _Cu.segmentIdle,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Cancel',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
