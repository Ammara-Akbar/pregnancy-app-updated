import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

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

      final expectedDay =
          dateOnly(deliveryDay.add(Duration(days: offset)));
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

abstract final class _Cu {
  static const bg = Color(0xFFF7F7F8);
  static const card = Color(0xFFFFFFFF);
  static const ink = Color(0xFF2C2C2E);
  static const muted = Color(0xFF8E8E93);
  static const pink = AppColors.magenta;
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
    required this.icon,
  });

  final String id;
  final String label;
  final IconData icon;
}

class _GuideItem {
  const _GuideItem({
    required this.id,
    required this.ageLabel,
    required this.detail,
    required this.typeId,
    required this.defaultTitle,
    required this.dayOffset,
  });

  final String id;
  final String ageLabel;
  final String detail;
  final String typeId;
  final String defaultTitle;
  final int dayOffset;
}

abstract final class _BabyCatalog {
  static const types = <_CheckupType>[
    _CheckupType(
      id: 'vaccination',
      label: 'Vaccination',
      icon: Icons.vaccines_outlined,
    ),
    _CheckupType(
      id: 'growth',
      label: 'Growth & Development',
      icon: Icons.show_chart_rounded,
    ),
    _CheckupType(
      id: 'well_baby',
      label: 'Well-baby Visit',
      icon: Icons.child_care_outlined,
    ),
    _CheckupType(
      id: 'newborn',
      label: 'Newborn Check',
      icon: Icons.baby_changing_station_outlined,
    ),
    _CheckupType(
      id: 'custom',
      label: 'Other / Custom',
      icon: Icons.medical_services_outlined,
    ),
  ];

  static const guide = <_GuideItem>[
    _GuideItem(
      id: 'birth',
      ageLabel: 'At Birth',
      detail: 'Newborn check',
      typeId: 'newborn',
      defaultTitle: 'At Birth – Newborn Check',
      dayOffset: 0,
    ),
    _GuideItem(
      id: 'm1',
      ageLabel: '1 Month',
      detail: 'Growth & well-baby',
      typeId: 'well_baby',
      defaultTitle: '1 Month Checkup',
      dayOffset: 30,
    ),
    _GuideItem(
      id: 'm2',
      ageLabel: '2 Months',
      detail: 'Vaccines (DTaP, IPV, Hib…)',
      typeId: 'vaccination',
      defaultTitle: '2 Month Vaccines',
      dayOffset: 60,
    ),
    _GuideItem(
      id: 'm4',
      ageLabel: '4 Months',
      detail: 'Vaccines & growth',
      typeId: 'vaccination',
      defaultTitle: '4 Month Vaccines',
      dayOffset: 120,
    ),
    _GuideItem(
      id: 'm6',
      ageLabel: '6 Months',
      detail: 'Vaccines & development',
      typeId: 'vaccination',
      defaultTitle: '6 Month Vaccines',
      dayOffset: 180,
    ),
    _GuideItem(
      id: 'm9',
      ageLabel: '9 Months',
      detail: 'Growth & milestones',
      typeId: 'growth',
      defaultTitle: '9 Month Checkup',
      dayOffset: 270,
    ),
    _GuideItem(
      id: 'm12',
      ageLabel: '12 Months',
      detail: 'Vaccines & well-baby',
      typeId: 'well_baby',
      defaultTitle: '12 Month Checkup',
      dayOffset: 365,
    ),
  ];

  static _CheckupType byId(String id) =>
      types.firstWhere((t) => t.id == id, orElse: () => types.first);

  static _GuideItem? guideById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final g in guide) {
      if (g.id == id) return g;
    }
    return null;
  }

  static _CheckupType? matchTitle(String title) {
    final t = title.trim().toLowerCase();
    if (t.contains('vaccine') || t.contains('vaccination')) {
      return byId('vaccination');
    }
    if (t.contains('growth') || t.contains('development')) {
      return byId('growth');
    }
    if (t.contains('newborn') || t.contains('at birth') || t.contains('birth')) {
      return byId('newborn');
    }
    if (t.contains('well')) return byId('well_baby');
    return null;
  }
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

  IconData get icon => _BabyCatalog.byId(typeId).icon;

  static const defaultPrep = [
    "Baby's health card / vaccine record",
    'Previous reports (if any)',
    'Ask about expected side effects',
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
        if (guideId != null) 'guideId': guideId,
        'kind': 'baby_checkup',
        'prepDone': prepDone.toList(),
      };

  factory _BabyCheckup.fromMap(Map<String, dynamic> map) {
    final title = map['title']?.toString() ?? 'Baby Checkup';
    final typeId = map['typeId']?.toString() ??
        _BabyCatalog.matchTitle(title)?.id ??
        'well_baby';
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
      typeId: typeId,
      done: map['done'] == true,
      dateMs: (map['dateMs'] as num?)?.toInt(),
      hour: (map['hour'] as num?)?.toInt(),
      minute: (map['minute'] as num?)?.toInt(),
      hospital: map['hospital']?.toString() ??
          map['place']?.toString() ??
          map['doctor']?.toString() ??
          '',
      note: map['note']?.toString() ?? '',
      guideId: map['guideId']?.toString(),
      prepDone: prep,
      reminderEnabled: map['reminderEnabled'] != false,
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
    String? guideId,
    Set<String>? prepDone,
    bool? reminderEnabled,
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
      guideId: guideId ?? this.guideId,
      prepDone: prepDone ?? this.prepDone,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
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
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  bool _loading = true;
  bool _showUpcoming = true;
  List<_BabyCheckup> _items = const [];

  DateTime get _deliveryDate {
    final raw = DateTime.now()
        .subtract(Duration(days: widget.daysPostpartum.clamp(0, 9999)));
    return DateTime(raw.year, raw.month, raw.day);
  }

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
    setState(() => _loading = true);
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

  _BabyCheckup? _forGuide(String guideId) {
    for (final item in _items) {
      if (item.guideId == guideId) return item;
    }
    return null;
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
      _items.where((c) => !c.done).toList()
        ..sort((a, b) {
          final aMs = a.dateTime?.millisecondsSinceEpoch ?? 0;
          final bMs = b.dateTime?.millisecondsSinceEpoch ?? 0;
          return aMs.compareTo(bMs);
        });

  List<_BabyCheckup> get _completed =>
      _items.where((c) => c.done).toList()
        ..sort((a, b) {
          final aMs = a.dateTime?.millisecondsSinceEpoch ?? 0;
          final bMs = b.dateTime?.millisecondsSinceEpoch ?? 0;
          return bMs.compareTo(aMs);
        });

  bool _guideDone(String guideId) =>
      _items.any((c) => c.done && c.guideId == guideId);

  String _formatDate(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';

  String _formatTime(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final m = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$h:$m $period';
  }

  String _cardSubtitle(_BabyCheckup c) {
    final type = _BabyCatalog.byId(c.typeId).label;
    final place = c.hospital.trim();
    final when = _whenLabel(c);
    if (place.isEmpty) return '$type · $when';
    return '$type · $place\n$when';
  }

  String _whenLabel(_BabyCheckup c) {
    if (c.date == null) return 'No date set';
    final date = _formatDate(c.date!);
    if (c.time == null) return date;
    return '$date • ${_formatTime(c.time!)}';
  }

  DateTime _suggestedDateForGuide(_GuideItem g) {
    final day = _deliveryDate.add(Duration(days: g.dayOffset));
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    if (day.isBefore(todayOnly)) return todayOnly;
    return DateTime(day.year, day.month, day.day);
  }

  Future<void> _openAdd({
    _BabyCheckup? existing,
    _GuideItem? guide,
    String? typeId,
  }) async {
    final result = await Navigator.of(context).push<_BabyCheckup>(
      MaterialPageRoute(
        builder: (_) => _AddBabyCheckupScreen(
          initial: existing,
          presetTypeId: typeId ?? guide?.typeId,
          presetTitle: guide?.defaultTitle,
          presetGuideId: guide?.id,
          suggestedDate: guide == null ? null : _suggestedDateForGuide(guide),
          formatDate: _formatDate,
          formatTime: _formatTime,
        ),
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
    final saved = await _persist(next);
    if (!mounted || !saved) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(existing != null ? 'Checkup updated' : 'Checkup saved'),
      ),
    );
  }

  Future<void> _openGuide(_GuideItem guide) async {
    final existing = _forGuide(guide.id);
    if (existing != null) {
      await _openDetails(existing);
      return;
    }
    await _openAdd(guide: guide);
  }

  Future<void> _openDetails(_BabyCheckup item) async {
    final result = await Navigator.of(context).push<_DetailResult>(
      MaterialPageRoute(
        builder: (_) => _BabyCheckupDetailsScreen(
          checkup: item,
          formatDate: _formatDate,
          formatTime: _formatTime,
        ),
      ),
    );
    if (result == null || !mounted) return;

    var next = List<_BabyCheckup>.from(_items);
    final i = next.indexWhere((e) => e.id == result.checkup.id);
    if (i >= 0) {
      next[i] = result.checkup;
    } else {
      next.add(result.checkup);
    }

    setState(() {
      _items = next;
      if (result.checkup.done) _showUpcoming = false;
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
          'Baby Checkups',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: _Cu.ink,
          ),
        ),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _Cu.pink))
          : Column(
              children: [
                if (upcoming.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      decoration: BoxDecoration(
                        color: _Cu.pink.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        'Next: ${upcoming.first.title}\n${_whenLabel(upcoming.first)}',
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.35,
                          fontWeight: FontWeight.w800,
                          color: _Cu.ink,
                        ),
                      ),
                    ),
                  ),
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
                            padding: const EdgeInsets.symmetric(vertical: 28),
                            child: Center(
                              child: Text(
                                _showUpcoming
                                    ? 'No upcoming baby checkups yet.\nTap + Add Checkup to schedule one.'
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
                              whenLabel: _cardSubtitle(item),
                              icon: item.icon,
                              completed: item.done,
                              onTap: () => _openDetails(item),
                            ),
                            const SizedBox(height: 10),
                          ],
                        if (_showUpcoming) ...[
                          const SizedBox(height: 18),
                          const Row(
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                size: 18,
                                color: _Cu.pink,
                              ),
                              SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Common Baby Checkups (0–12 Months)',
                            style: TextStyle(
                                    fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: _Cu.ink,
                            ),
                          ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          _GuideTimeline(
                            items: _BabyCatalog.guide,
                            isDone: _guideDone,
                            isSaved: (id) => _forGuide(id) != null,
                            captionFor: (g) {
                              final saved = _forGuide(g.id);
                              final when = saved?.date ?? _suggestedDateForGuide(g);
                              final state = saved == null
                                  ? 'Tap to add'
                                  : saved.done
                                      ? 'Done'
                                      : 'Saved';
                              return '$state · ${_formatDate(when)} · ${g.detail}';
                            },
                            onTap: _openGuide,
                          ),
                        ],
                      ],
                    ),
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
      ),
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
    required this.icon,
    required this.completed,
    required this.onTap,
  });

  final String title;
  final String whenLabel;
  final IconData icon;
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
                  completed ? Icons.check_rounded : icon,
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
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: _Cu.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              const Icon(Icons.chevron_right_rounded, color: _Cu.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _GuideTimeline extends StatelessWidget {
  const _GuideTimeline({
    required this.items,
    required this.isDone,
    required this.isSaved,
    required this.captionFor,
    required this.onTap,
  });

  final List<_GuideItem> items;
  final bool Function(String id) isDone;
  final bool Function(String id) isSaved;
  final String Function(_GuideItem item) captionFor;
  final ValueChanged<_GuideItem> onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 10),
      decoration: BoxDecoration(
        color: _Cu.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _Cu.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++)
            _GuideRow(
              item: items[i],
              done: isDone(items[i].id),
              saved: isSaved(items[i].id),
              caption: captionFor(items[i]),
              isLast: i == items.length - 1,
              onTap: () => onTap(items[i]),
          ),
        ],
      ),
    );
  }
}

class _GuideRow extends StatelessWidget {
  const _GuideRow({
    required this.item,
    required this.done,
    required this.saved,
    required this.caption,
    required this.isLast,
    required this.onTap,
  });

  final _GuideItem item;
  final bool done;
  final bool saved;
  final String caption;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 22,
              child: Column(
                children: [
                  Container(
                    width: 12,
                    height: 12,
      decoration: BoxDecoration(
                      color: done ? _Cu.green : _Cu.pink,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
                          color: (done ? _Cu.green : _Cu.pink)
                              .withValues(alpha: 0.35),
                          blurRadius: 4,
          ),
        ],
      ),
                  ),
                  if (!isLast)
                    Expanded(
                      child: Container(
                        width: 2,
                        margin: const EdgeInsets.symmetric(vertical: 2),
                        color: _Cu.pink.withValues(alpha: 0.28),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 10),
              Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 4 : 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.ageLabel,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: done ? _Cu.muted : _Cu.ink,
                        decoration: done ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      caption,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: _Cu.muted,
                      ),
                    ),
                  ],
                        ),
                      ),
                    ),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                done
                    ? Icons.check_circle_rounded
                    : saved
                        ? Icons.chevron_right_rounded
                        : Icons.add_circle_outline,
                size: 18,
                color: done ? _Cu.green : _Cu.pink,
                ),
              ),
            ],
          ),
      ),
    );
  }
}

// ─── Add / Edit ─────────────────────────────────────────────────────────────

class _AddBabyCheckupScreen extends StatefulWidget {
  const _AddBabyCheckupScreen({
    required this.formatDate,
    required this.formatTime,
    this.initial,
    this.presetTypeId,
    this.presetTitle,
    this.presetGuideId,
    this.suggestedDate,
  });

  final _BabyCheckup? initial;
  final String? presetTypeId;
  final String? presetTitle;
  final String? presetGuideId;
  final DateTime? suggestedDate;
  final String Function(DateTime) formatDate;
  final String Function(TimeOfDay) formatTime;

  @override
  State<_AddBabyCheckupScreen> createState() => _AddBabyCheckupScreenState();
}

class _AddBabyCheckupScreenState extends State<_AddBabyCheckupScreen> {
  late String _typeId;
  late DateTime _date;
  late TimeOfDay _time;
  late final TextEditingController _hospitalCtrl;
  late final TextEditingController _notesCtrl;
  late String _title;
  String? _guideId;

  bool get _editing => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    _typeId = i?.typeId ?? widget.presetTypeId ?? 'vaccination';
    if (!_BabyCatalog.types.any((t) => t.id == _typeId)) {
      _typeId = 'vaccination';
    }
    _title = i?.title ??
        widget.presetTitle ??
        _BabyCatalog.byId(_typeId).label;
    _guideId = i?.guideId ?? widget.presetGuideId;
    final now = DateTime.now();
    _date = i?.date ??
        widget.suggestedDate ??
        DateTime(now.year, now.month, now.day);
    _time = i?.time ?? const TimeOfDay(hour: 10, minute: 0);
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
      firstDate: DateTime.now().subtract(const Duration(days: 60)),
      lastDate: DateTime.now().add(const Duration(days: 500)),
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

  void _onTypeChanged(String? v) {
    if (v == null) return;
    setState(() {
      _typeId = v;
      // Keep guide title if coming from timeline; otherwise sync label.
      if (_guideId == null || widget.initial != null) {
        if (widget.presetTitle == null || widget.initial != null) {
          if (widget.initial == null) {
            _title = _BabyCatalog.byId(v).label;
          }
        }
      }
    });
  }

  void _save() {
    final type = _BabyCatalog.byId(_typeId);
    final day = DateTime(_date.year, _date.month, _date.day);
    final title = (_title.trim().isEmpty) ? type.label : _title.trim();
    final saved = _BabyCheckup(
      id: widget.initial?.id ??
          'baby_cu_${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      typeId: _typeId,
      done: widget.initial?.done ?? false,
      dateMs: day.millisecondsSinceEpoch,
      hour: _time.hour,
      minute: _time.minute,
      hospital: _hospitalCtrl.text.trim(),
      note: _notesCtrl.text.trim(),
      guideId: _guideId,
      prepDone: widget.initial?.prepDone ?? {},
      reminderEnabled: true,
    );
    Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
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
          _editing ? 'Edit Baby Checkup' : 'Add Baby Checkup',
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
          const _FieldLabel('Checkup Type *'),
          const SizedBox(height: 8),
          _FormTile(
            icon: _BabyCatalog.byId(_typeId).icon,
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _typeId,
                isExpanded: true,
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
                items: [
                  for (final t in _BabyCatalog.types)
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
                onChanged: _onTypeChanged,
              ),
            ),
          ),
          const SizedBox(height: 16),
          const _FieldLabel('Date *'),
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
          const _FieldLabel('Time *'),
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
          const _FieldLabel('Doctor / Hospital (optional)'),
          const SizedBox(height: 8),
          _FormTile(
            icon: Icons.local_hospital_outlined,
            child: TextField(
              controller: _hospitalCtrl,
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                hintText: 'Kids Care Clinic',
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
          const _FieldLabel('Notes (optional)'),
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

class _DetailResult {
  const _DetailResult({
    required this.checkup,
    this.openedEditor = false,
  });

  final _BabyCheckup checkup;
  final bool openedEditor;
}

class _BabyCheckupDetailsScreen extends StatefulWidget {
  const _BabyCheckupDetailsScreen({
    required this.checkup,
    required this.formatDate,
    required this.formatTime,
  });

  final _BabyCheckup checkup;
  final String Function(DateTime) formatDate;
  final String Function(TimeOfDay) formatTime;

  @override
  State<_BabyCheckupDetailsScreen> createState() =>
      _BabyCheckupDetailsScreenState();
}

class _BabyCheckupDetailsScreenState extends State<_BabyCheckupDetailsScreen> {
  late _BabyCheckup _checkup;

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
      _DetailResult(checkup: _checkup.copyWith(done: true)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final upcoming = !_checkup.done;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop(_DetailResult(checkup: _checkup));
      },
      child: Scaffold(
        backgroundColor: _Cu.bg,
        appBar: AppBar(
          backgroundColor: _Cu.bg,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            onPressed: () =>
                Navigator.of(context).pop(_DetailResult(checkup: _checkup)),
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
                    child: Icon(_checkup.icon, color: _Cu.pink),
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
                      'To Take / Remember',
                              style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: _Cu.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final item in _BabyCheckup.defaultPrep)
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
                              _DetailResult(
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
                    onPressed: () => Navigator.of(context)
                        .pop(_DetailResult(checkup: _checkup)),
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
              "It will be moved to Completed and saved in your baby's health record.",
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
