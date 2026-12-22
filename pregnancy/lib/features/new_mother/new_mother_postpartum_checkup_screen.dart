import 'package:flutter/material.dart';

import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';

/// Shifts incomplete postpartum checkup dates when delivery date changes.
abstract final class NewMotherCheckupDeliverySync {
  static const journeyId = 'new_mother';

  static const milestoneOffsets = <String, int>{
    'week1': 7,
    'week6': 42,
    'month3': 90,
    'month6': 180,
  };

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static int? _asInt(dynamic raw) {
    if (raw == null) return null;
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw);
    try {
      final dt = (raw as dynamic).toDate() as DateTime;
      return dateOnly(dt).millisecondsSinceEpoch;
    } catch (_) {
      return null;
    }
  }

  static int? offsetForItem(Map<String, dynamic> item) {
    final id = item['id']?.toString() ?? '';
    final byId = milestoneOffsets[id];
    if (byId != null) return byId;
    final dayOffset = _asInt(item['dayOffset']);
    if (dayOffset != null && milestoneOffsets.containsValue(dayOffset)) {
      return dayOffset;
    }
    if (item['kind']?.toString() == 'postpartum_milestone' &&
        dayOffset != null) {
      return dayOffset;
    }
    return null;
  }

  /// Incomplete milestones snap to [delivery] + postpartum day offset.
  static Future<bool> realignToDelivery(DateTime delivery) async {
    final deliveryDay = dateOnly(delivery);
    final deliveryMs = deliveryDay.millisecondsSinceEpoch;
    final existing = await UserRepository.instance.getProfileToolItems(
      journeyId: journeyId,
      toolType: 'checkups',
    );

    var changed = false;
    final next = <Map<String, dynamic>>[];

    for (final raw in existing) {
      final item = Map<String, dynamic>.from(raw);
      final offset = offsetForItem(item);
      final done = item['done'] == true;
      if (offset == null || done) {
        next.add(item);
        continue;
      }

      final expectedDay = dateOnly(deliveryDay.add(Duration(days: offset)));
      final expectedMs = expectedDay.millisecondsSinceEpoch;
      final dateMs = _asInt(item['dateMs']) ?? 0;
      final basedOn = _asInt(item['basedOnDeliveryMs']);
      final hour = _asInt(item['hour']) ?? 10;
      final minute = _asInt(item['minute']) ?? 0;
      final isCustom = item['isCustom'] == true;

      if (isCustom && dateMs > 0) {
        if (basedOn != deliveryMs) {
          item['basedOnDeliveryMs'] = deliveryMs;
          item['kind'] = 'postpartum_milestone';
          item['dayOffset'] = offset;
          changed = true;
        }
        next.add(item);
        continue;
      }

      if (dateMs <= 0) {
        if (basedOn != deliveryMs) {
          item['basedOnDeliveryMs'] = deliveryMs;
          item['kind'] = 'postpartum_milestone';
          item['dayOffset'] = offset;
          changed = true;
        }
        next.add(item);
        continue;
      }

      final currentDay = dateOnly(DateTime.fromMillisecondsSinceEpoch(dateMs));
      final needsDateShift = currentDay != expectedDay;
      final needsBaseline = basedOn != deliveryMs;

      if (!needsDateShift && !needsBaseline) {
        next.add(item);
        continue;
      }

      item['dateMs'] = expectedMs;
      item['hour'] = hour;
      item['minute'] = minute;
      item['reminderHour'] = hour;
      item['reminderMinute'] = minute;
      item['reminderEnabled'] = item['reminderEnabled'] != false;
      item['basedOnDeliveryMs'] = deliveryMs;
      item['kind'] = 'postpartum_milestone';
      item['dayOffset'] = offset;
      item['isCustom'] = false;
      changed = true;
      next.add(item);
    }

    if (!changed) return false;

    await UserRepository.instance.saveProfileToolItems(
      journeyId: journeyId,
      toolType: 'checkups',
      items: next,
    );
    try {
      await UserRepository.instance.syncJourneyNotificationsInbox(
        journeyId: journeyId,
      );
    } catch (_) {}
    try {
      await ReminderNotificationService.instance.syncFromRepository(
        journeyId: journeyId,
      );
    } catch (_) {}
    return true;
  }
}

const _kBg = Color(0xFFFFF5F7);
const _kBorder = Color(0xFFF0D5DE);
const _kText = Color(0xFF2C2430);
const _kMuted = Color(0xFF8A7A84);
const _kMagenta = Color(0xFFC24D7F);
const _kHero = 'assets/images/checkup_hero.jpg';
const _kStethoscope = 'assets/images/checkup_icon_stethoscope.png';
const _kClinic = 'assets/images/checkup_icon_clinic.png';
const _kCalendar = 'assets/images/checkup_icon_calendar.png';
const _kClock = 'assets/images/checkup_icon_clock.png';
const _kNotes = 'assets/images/checkup_icon_notes.png';
const _kBell = 'assets/images/checkup_icon_bell.png';
const _kPencil = 'assets/images/checkup_icon_pencil.png';
const _kTrash = 'assets/images/checkup_icon_trash.png';
const _kDone = 'assets/images/checkup_icon_done.png';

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

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

String _formatTime(TimeOfDay t) {
  final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
  final m = t.minute.toString().padLeft(2, '0');
  final period = t.period == DayPeriod.am ? 'AM' : 'PM';
  return '$h:$m $period';
}

String _shortDate(DateTime d) => '${_months[d.month - 1]} ${d.day}';

String _weekdayDate(DateTime d) =>
    '${_weekdays[d.weekday - 1]}, ${_months[d.month - 1]} ${d.day}';

String _iconFor(String title) {
  final key = title.toLowerCase();
  if (key.contains('pediatric') ||
      key.contains('clinic') ||
      key.contains('hospital') ||
      (key.contains('visit') && !key.contains('growth'))) {
    return _kClinic;
  }
  return _kStethoscope;
}

String _typeIdFor(String title) {
  final key = title.toLowerCase();
  if (key.contains('growth')) return 'growth';
  if (key.contains('newborn')) return 'newborn';
  if (key.contains('vaccine')) return 'vaccination';
  if (key.contains('pediatric') || key.contains('visit')) return 'well_baby';
  return 'custom';
}

class _BabyCheckup {
  const _BabyCheckup({
    required this.id,
    required this.title,
    required this.typeId,
    required this.done,
    this.dateMs,
    this.hour,
    this.minute,
    this.hospital = '',
    this.note = '',
    this.guideId,
    this.prepDone = const {},
    this.reminderEnabled = true,
    this.completedAtMs,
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
  final String? guideId;
  final Set<String> prepDone;
  final bool reminderEnabled;
  final int? completedAtMs;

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
    if (guideId != null) 'guideId': guideId,
    if (completedAtMs != null) 'completedAtMs': completedAtMs,
    'kind': 'baby_checkup',
    'prepDone': prepDone.toList(),
  };

  factory _BabyCheckup.fromMap(Map<String, dynamic> map) {
    final title = map['title']?.toString() ?? 'Baby checkup';
    final prepRaw = map['prepDone'];
    final prep = <String>{};
    if (prepRaw is List) {
      for (final e in prepRaw) {
        final s = e?.toString() ?? '';
        if (s.isNotEmpty) prep.add(s);
      }
    }
    return _BabyCheckup(
      id: map['id']?.toString() ?? '',
      title: title,
      typeId: map['typeId']?.toString() ?? _typeIdFor(title),
      done: map['done'] == true,
      dateMs: (map['dateMs'] as num?)?.toInt(),
      hour: (map['hour'] as num?)?.toInt(),
      minute: (map['minute'] as num?)?.toInt(),
      hospital:
          map['hospital']?.toString() ??
          map['place']?.toString() ??
          map['doctor']?.toString() ??
          '',
      note: map['note']?.toString() ?? '',
      guideId: map['guideId']?.toString(),
      prepDone: prep,
      reminderEnabled: map['reminderEnabled'] != false,
      completedAtMs: (map['completedAtMs'] as num?)?.toInt(),
    );
  }

  _BabyCheckup copyWith({
    String? title,
    String? typeId,
    bool? done,
    int? dateMs,
    int? hour,
    int? minute,
    String? hospital,
    String? note,
    bool? reminderEnabled,
    int? completedAtMs,
    bool clearCompletedAt = false,
  }) {
    return _BabyCheckup(
      id: id,
      title: title ?? this.title,
      typeId: typeId ?? this.typeId,
      done: done ?? this.done,
      dateMs: dateMs ?? this.dateMs,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      hospital: hospital ?? this.hospital,
      note: note ?? this.note,
      guideId: guideId,
      prepDone: prepDone,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      completedAtMs: clearCompletedAt
          ? null
          : (completedAtMs ?? this.completedAtMs),
    );
  }
}

/// Baby checkup hub — Upcoming / Completed + Add / Details flow.
class NewMotherPostpartumCheckupScreen extends StatefulWidget {
  const NewMotherPostpartumCheckupScreen({
    super.key,
    required this.daysPostpartum,
  });

  final int daysPostpartum;

  @override
  State<NewMotherPostpartumCheckupScreen> createState() =>
      _NewMotherPostpartumCheckupScreenState();
}

class _NewMotherPostpartumCheckupScreenState
    extends State<NewMotherPostpartumCheckupScreen> {
  static const _journeyId = 'new_mother';
  static const _toolType = 'baby_checkups';

  bool _loading = true;
  bool _showUpcoming = true;
  List<_BabyCheckup> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant NewMotherPostpartumCheckupScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.daysPostpartum != widget.daysPostpartum) _load();
  }

  Future<void> _load() async {
    try {
      final maps = await UserRepository.instance.getProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
      );
      if (!mounted) return;
      final items = <_BabyCheckup>[];
      for (final m in maps) {
        final c = _BabyCheckup.fromMap(m);
        if (c.id.isEmpty || c.title.trim().isEmpty) continue;
        items.add(c);
      }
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

  Future<bool> _persist(List<_BabyCheckup> next) async {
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
      return true;
    } catch (error) {
      if (!mounted) return false;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
      return false;
    }
  }

  List<_BabyCheckup> get _upcoming =>
      _items.where((c) => !c.done).toList()..sort((a, b) {
        final aMs = a.dateTime?.millisecondsSinceEpoch ?? 0;
        final bMs = b.dateTime?.millisecondsSinceEpoch ?? 0;
        return aMs.compareTo(bMs);
      });

  List<_BabyCheckup> get _completed =>
      _items.where((c) => c.done).toList()..sort((a, b) {
        final aMs = a.completedAtMs ?? a.dateTime?.millisecondsSinceEpoch ?? 0;
        final bMs = b.completedAtMs ?? b.dateTime?.millisecondsSinceEpoch ?? 0;
        return bMs.compareTo(aMs);
      });

  Future<void> _openAdd({_BabyCheckup? existing}) async {
    final result = await Navigator.of(context).push<_BabyCheckup>(
      MaterialPageRoute(
        builder: (_) => _AddBabyCheckupScreen(initial: existing),
      ),
    );
    if (result == null || !mounted) return;
    final next = List<_BabyCheckup>.from(_items);
    final i = next.indexWhere((e) => e.id == result.id);
    if (i >= 0) {
      next[i] = result;
    } else {
      next.add(result);
    }
    setState(() => _items = next);
    await _persist(next);
  }

  Future<void> _openDetails(_BabyCheckup item) async {
    final result = await Navigator.of(context).push<_DetailResult>(
      MaterialPageRoute(
        builder: (_) => _BabyCheckupDetailsScreen(checkup: item),
      ),
    );
    if (result == null || !mounted) return;

    var next = List<_BabyCheckup>.from(_items);
    if (result.deleted) {
      next.removeWhere((e) => e.id == result.checkup.id);
    } else {
      final i = next.indexWhere((e) => e.id == result.checkup.id);
      if (i >= 0) {
        next[i] = result.checkup;
      } else {
        next.add(result.checkup);
      }
    }

    setState(() {
      _items = next;
      if (!result.deleted && result.checkup.done) _showUpcoming = false;
    });
    final saved = await _persist(next);
    if (!saved || !mounted) return;

    if (result.openedEditor) {
      await _openAdd(existing: result.checkup);
    }
  }

  @override
  Widget build(BuildContext context) {
    final upcoming = _upcoming;
    final completed = _completed;
    final list = _showUpcoming ? upcoming : completed;
    final next = upcoming.isEmpty ? null : upcoming.first;

    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            const _CheckupHeader(title: 'Baby checkups'),
            Expanded(
              child: RefreshIndicator(
                color: _kMagenta,
                onRefresh: _load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  children: [
                    _NextCheckupCard(checkup: next),
                    const SizedBox(height: 16),
                    _SegmentTabs(
                      showUpcoming: _showUpcoming,
                      onChanged: (v) => setState(() => _showUpcoming = v),
                    ),
                    const SizedBox(height: 14),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: CircularProgressIndicator(color: _kMagenta),
                        ),
                      )
                    else if (list.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Text(
                          _showUpcoming
                              ? 'No upcoming checkups yet.'
                              : 'No completed checkups yet.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: _kMuted,
                          ),
                        ),
                      )
                    else
                      for (final item in list) ...[
                        _CheckupRow(
                          checkup: item,
                          onTap: () => _openDetails(item),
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
                    onPressed: () => _openAdd(),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text(
                      'Add checkup',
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

class _CheckupHeader extends StatelessWidget {
  const _CheckupHeader({required this.title, this.trailing});

  final String title;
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
            if (trailing != null)
              Align(alignment: Alignment.centerRight, child: trailing),
          ],
        ),
      ),
    );
  }
}

class _NextCheckupCard extends StatelessWidget {
  const _NextCheckupCard({required this.checkup});

  final _BabyCheckup? checkup;

  @override
  Widget build(BuildContext context) {
    final date = checkup?.date;
    final time = checkup?.time;
    final when = date == null
        ? 'No upcoming checkup'
        : '${_weekdayDate(date)}${time == null ? '' : ' · ${_formatTime(time)}'}';

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 10, 14, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          Image.asset(_kHero, width: 108, height: 108, fit: BoxFit.contain),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Next checkup',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _kMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  checkup?.title ?? 'None scheduled',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: _kText,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Image.asset(_kCalendar, width: 16, height: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        when,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _kText,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentTabs extends StatelessWidget {
  const _SegmentTabs({required this.showUpcoming, required this.onChanged});

  final bool showUpcoming;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF8E8EE),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegChip(
              label: 'Upcoming',
              selected: showUpcoming,
              onTap: () => onChanged(true),
            ),
          ),
          Expanded(
            child: _SegChip(
              label: 'Completed',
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
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? _kMagenta : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: selected ? Colors.white : _kText,
          ),
        ),
      ),
    );
  }
}

class _CheckupRow extends StatelessWidget {
  const _CheckupRow({required this.checkup, required this.onTap});

  final _BabyCheckup checkup;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final date = checkup.date;
    final time = checkup.time;
    final completedAt = checkup.completedAtMs == null
        ? date
        : DateTime.fromMillisecondsSinceEpoch(checkup.completedAtMs!);
    final subtitle = checkup.done
        ? 'Completed on ${completedAt == null ? '—' : _shortDate(completedAt)}'
        : date == null
        ? 'No date set'
        : '${_shortDate(date)}${time == null ? '' : ' · ${_formatTime(time)}'}';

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
              Image.asset(_iconFor(checkup.title), width: 32, height: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      checkup.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _kText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (checkup.done)
                          Image.asset(_kDone, width: 14, height: 14)
                        else
                          Image.asset(_kCalendar, width: 14, height: 14),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            subtitle,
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
              const Icon(Icons.chevron_right_rounded, color: _kMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddBabyCheckupScreen extends StatefulWidget {
  const _AddBabyCheckupScreen({this.initial});

  final _BabyCheckup? initial;

  @override
  State<_AddBabyCheckupScreen> createState() => _AddBabyCheckupScreenState();
}

class _AddBabyCheckupScreenState extends State<_AddBabyCheckupScreen> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _clinicCtrl;
  late final TextEditingController _notesCtrl;
  late DateTime _date;
  late TimeOfDay _time;
  late bool _reminder;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _titleCtrl = TextEditingController(text: initial?.title ?? '');
    _clinicCtrl = TextEditingController(text: initial?.hospital ?? '');
    _notesCtrl = TextEditingController(text: initial?.note ?? '');
    _date = initial?.date ?? DateTime.now();
    _time = initial?.time ?? const TimeOfDay(hour: 10, minute: 0);
    _reminder = initial?.reminderEnabled ?? true;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _clinicCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (picked == null) return;
    setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked == null) return;
    setState(() => _time = picked);
  }

  void _save() {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Add a checkup title to save'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final day = DateTime(_date.year, _date.month, _date.day);
    Navigator.of(context).pop(
      _BabyCheckup(
        id:
            widget.initial?.id ??
            'baby_cu_${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        typeId: _typeIdFor(title),
        done: widget.initial?.done ?? false,
        dateMs: day.millisecondsSinceEpoch,
        hour: _time.hour,
        minute: _time.minute,
        hospital: _clinicCtrl.text.trim(),
        note: _notesCtrl.text.trim(),
        guideId: widget.initial?.guideId,
        prepDone: widget.initial?.prepDone ?? {},
        reminderEnabled: _reminder,
        completedAtMs: widget.initial?.completedAtMs,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _CheckupHeader(
              title: widget.initial == null ? 'Add checkup' : 'Edit checkup',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  const _FieldLabel('Checkup title'),
                  const SizedBox(height: 8),
                  _TextBox(controller: _titleCtrl, hint: 'Growth checkup'),
                  const SizedBox(height: 16),
                  const _FieldLabel('Date'),
                  const SizedBox(height: 8),
                  _PickerTile(
                    icon: _kCalendar,
                    value: _weekdayDate(_date),
                    onTap: _pickDate,
                  ),
                  const SizedBox(height: 16),
                  const _FieldLabel('Time'),
                  const SizedBox(height: 8),
                  _PickerTile(
                    icon: _kClock,
                    value: _formatTime(_time),
                    onTap: _pickTime,
                  ),
                  const SizedBox(height: 16),
                  const _FieldLabel('Doctor or clinic (optional)'),
                  const SizedBox(height: 8),
                  _TextBox(
                    controller: _clinicCtrl,
                    hint: "E.g., Children's Clinic",
                    icon: _kClinic,
                  ),
                  const SizedBox(height: 16),
                  const _FieldLabel('Notes (optional)'),
                  const SizedBox(height: 8),
                  _TextBox(
                    controller: _notesCtrl,
                    hint: "E.g., Bring baby's records",
                    icon: _kNotes,
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _kBorder),
                    ),
                    child: Row(
                      children: [
                        Image.asset(_kBell, width: 22, height: 22),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Reminder',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _kText,
                            ),
                          ),
                        ),
                        Switch(
                          value: _reminder,
                          activeThumbColor: Colors.white,
                          activeTrackColor: _kMagenta,
                          onChanged: (v) => setState(() => _reminder = v),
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
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: _save,
                    icon: ColorFiltered(
                      colorFilter: const ColorFilter.mode(
                        Colors.white,
                        BlendMode.srcIn,
                      ),
                      child: Image.asset(_kCalendar, width: 20, height: 20),
                    ),
                    label: const Text(
                      'Save checkup',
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

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: _kText,
      ),
    );
  }
}

class _TextBox extends StatelessWidget {
  const _TextBox({required this.controller, required this.hint, this.icon});

  final TextEditingController controller;
  final String hint;
  final String? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorder),
      ),
      child: TextField(
        controller: controller,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: _kMuted),
          prefixIcon: icon == null
              ? null
              : Padding(
                  padding: const EdgeInsets.all(12),
                  child: Image.asset(icon!, width: 20, height: 20),
                ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.value,
    required this.onTap,
  });

  final String icon;
  final String value;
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
              Image.asset(icon, width: 22, height: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14.5,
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
    );
  }
}

class _DetailResult {
  const _DetailResult({
    required this.checkup,
    this.openedEditor = false,
    this.deleted = false,
  });

  final _BabyCheckup checkup;
  final bool openedEditor;
  final bool deleted;
}

class _BabyCheckupDetailsScreen extends StatelessWidget {
  const _BabyCheckupDetailsScreen({required this.checkup});

  final _BabyCheckup checkup;

  @override
  Widget build(BuildContext context) {
    final date = checkup.date;
    final time = checkup.time;
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _CheckupHeader(
              title: 'Checkup details',
              trailing: PopupMenuButton<String>(
                icon: const Icon(Icons.more_horiz_rounded, color: _kText),
                onSelected: (value) {
                  if (value == 'edit') {
                    Navigator.of(
                      context,
                    ).pop(_DetailResult(checkup: checkup, openedEditor: true));
                  } else if (value == 'delete') {
                    Navigator.of(
                      context,
                    ).pop(_DetailResult(checkup: checkup, deleted: true));
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit checkup')),
                  PopupMenuItem(value: 'delete', child: Text('Delete checkup')),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  const SizedBox(height: 8),
                  Center(
                    child: Image.asset(
                      _iconFor(checkup.title),
                      width: 56,
                      height: 56,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    checkup.title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: _kText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: checkup.done
                            ? const Color(0xFFE8F6EF)
                            : const Color(0xFFF8E4EC),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        checkup.done ? 'Completed' : 'Upcoming',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: checkup.done
                              ? const Color(0xFF2E9E6F)
                              : _kMagenta,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: _kBorder),
                    ),
                    child: Column(
                      children: [
                        _DetailLine(
                          icon: _kCalendar,
                          label: 'Date',
                          value: date == null ? 'Not set' : _weekdayDate(date),
                        ),
                        const Divider(height: 1, color: _kBorder),
                        _DetailLine(
                          icon: _kClock,
                          label: 'Time',
                          value: time == null ? 'Not set' : _formatTime(time),
                        ),
                        const Divider(height: 1, color: _kBorder),
                        _DetailLine(
                          icon: _kClinic,
                          label: 'Clinic',
                          value: checkup.hospital.isEmpty
                              ? 'Not added'
                              : checkup.hospital,
                        ),
                        const Divider(height: 1, color: _kBorder),
                        _DetailLine(
                          icon: _kNotes,
                          label: 'Notes',
                          value: checkup.note.isEmpty
                              ? 'No notes'
                              : checkup.note,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (!checkup.done)
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop(
                            _DetailResult(
                              checkup: checkup.copyWith(
                                done: true,
                                reminderEnabled: false,
                                completedAtMs:
                                    DateTime.now().millisecondsSinceEpoch,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.check_circle_outline_rounded),
                        label: const Text(
                          'Mark as done',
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
                  const SizedBox(height: 10),
                  _OutlineAction(
                    icon: _kPencil,
                    label: 'Edit checkup',
                    color: _kText,
                    onTap: () {
                      Navigator.of(context).pop(
                        _DetailResult(checkup: checkup, openedEditor: true),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  _OutlineAction(
                    icon: _kTrash,
                    label: 'Delete checkup',
                    color: _kMagenta,
                    onTap: () {
                      Navigator.of(
                        context,
                      ).pop(_DetailResult(checkup: checkup, deleted: true));
                    },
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

class _DetailLine extends StatelessWidget {
  const _DetailLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  final String icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Row(
        children: [
          Image.asset(icon, width: 20, height: 20),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: _kText,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _kText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OutlineAction extends StatelessWidget {
  const _OutlineAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Image.asset(icon, width: 18, height: 18),
        label: Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: _kBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
          ),
        ),
      ),
    );
  }
}
