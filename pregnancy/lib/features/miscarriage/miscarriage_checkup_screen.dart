import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../bride/bride_sleep_tracker_screen.dart';
import '../pregnant/pregnant_notifications_screen.dart';
import 'miscarriage_important_reports_screen.dart';
import 'miscarriage_symptom_checker_screen.dart';

/// Shifts incomplete miscarriage checkup dates when loss date changes.
abstract final class MiscarriageCheckupLossSync {
  static const journeyId = 'miscarriage_support';

  static const milestoneOffsets = <String, int>{
    'week1': 7,
    'week2': 14,
    'week6': 42,
    'preconception': 90,
  };

  static const milestoneTitles = <String, String>{
    'week1': '1 Week Checkup',
    'week2': '2 Week Checkup',
    'week6': '6 Week Checkup',
    'preconception': 'Preconception Checkup',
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
    if (item['kind']?.toString() == 'miscarriage_milestone' &&
        dayOffset != null) {
      return dayOffset;
    }
    return null;
  }

  /// Ensures recommended milestones exist and realigns incomplete ones to [loss].
  /// Returns `seeded`, `realigned`, or `null` if nothing changed.
  static Future<String?> ensureAndRealign(DateTime loss) async {
    final lossDay = dateOnly(loss);
    final lossMs = lossDay.millisecondsSinceEpoch;
    final existing = await UserRepository.instance.getProfileToolItems(
      journeyId: journeyId,
      toolType: 'checkups',
    );

    var seeded = false;
    var realigned = false;
    final byId = <String, Map<String, dynamic>>{
      for (final raw in existing)
        if ((raw['id']?.toString() ?? '').isNotEmpty)
          raw['id'].toString(): Map<String, dynamic>.from(raw),
    };

    final next = <Map<String, dynamic>>[];

    for (final entry in milestoneOffsets.entries) {
      final id = entry.key;
      final offset = entry.value;
      final expectedDay = dateOnly(lossDay.add(Duration(days: offset)));
      final expectedMs = expectedDay.millisecondsSinceEpoch;
      final title = milestoneTitles[id] ?? 'Follow-up Checkup';
      final existingItem = byId.remove(id);

      if (existingItem == null) {
        next.add({
          'id': id,
          'title': title,
          'note': 'Miscarriage recovery checkup',
          'done': false,
          'dateMs': expectedMs,
          'hour': 10,
          'minute': 0,
          'reminderEnabled': true,
          'reminderHour': 10,
          'reminderMinute': 0,
          'isCustom': false,
          'kind': 'miscarriage_milestone',
          'dayOffset': offset,
          'basedOnLossMs': lossMs,
        });
        seeded = true;
        continue;
      }

      final item = Map<String, dynamic>.from(existingItem);
      final done = item['done'] == true;
      if (done) {
        next.add(item);
        continue;
      }

      final dateMs = _asInt(item['dateMs']) ?? 0;
      final basedOn = _asInt(item['basedOnLossMs']);
      final hour = _asInt(item['hour']) ?? 10;
      final minute = _asInt(item['minute']) ?? 0;
      final isCustom = item['isCustom'] == true;

      if (isCustom && dateMs > 0) {
        if (basedOn != lossMs ||
            item['kind']?.toString() != 'miscarriage_milestone') {
          item['basedOnLossMs'] = lossMs;
          item['kind'] = 'miscarriage_milestone';
          item['dayOffset'] = offset;
          item['title'] = title;
          realigned = true;
        }
        next.add(item);
        continue;
      }

      if (dateMs <= 0) {
        item['dateMs'] = expectedMs;
        item['hour'] = hour;
        item['minute'] = minute;
        item['reminderHour'] = hour;
        item['reminderMinute'] = minute;
        item['reminderEnabled'] = item['reminderEnabled'] != false;
        item['basedOnLossMs'] = lossMs;
        item['kind'] = 'miscarriage_milestone';
        item['dayOffset'] = offset;
        item['title'] = title;
        item['isCustom'] = false;
        realigned = true;
        next.add(item);
        continue;
      }

      final currentDay = dateOnly(DateTime.fromMillisecondsSinceEpoch(dateMs));
      final needsDateShift = currentDay != expectedDay;
      final needsBaseline = basedOn != lossMs;

      if (!needsDateShift && !needsBaseline) {
        if (item['title']?.toString() != title) {
          item['title'] = title;
          realigned = true;
        }
        next.add(item);
        continue;
      }

      item['dateMs'] = expectedMs;
      item['hour'] = hour;
      item['minute'] = minute;
      item['reminderHour'] = hour;
      item['reminderMinute'] = minute;
      item['reminderEnabled'] = item['reminderEnabled'] != false;
      item['basedOnLossMs'] = lossMs;
      item['kind'] = 'miscarriage_milestone';
      item['dayOffset'] = offset;
      item['title'] = title;
      item['isCustom'] = false;
      realigned = true;
      next.add(item);
    }

    for (final leftover in byId.values) {
      next.add(leftover);
    }

    if (!seeded && !realigned) return null;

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
    if (realigned) return 'realigned';
    return 'seeded';
  }

  /// Alias used by home when loss date changes.
  static Future<bool> realignToLossDate(DateTime loss) async {
    final result = await ensureAndRealign(loss);
    return result != null;
  }
}

/// Miscarriage checkup hub — Firebase-backed schedule + pink theme.
class MiscarriageCheckupScreen extends StatefulWidget {
  const MiscarriageCheckupScreen({
    super.key,
    required this.daysSinceLoss,
  });

  final int daysSinceLoss;

  @override
  State<MiscarriageCheckupScreen> createState() =>
      _MiscarriageCheckupScreenState();
}

class _CheckupMilestone {
  const _CheckupMilestone({
    required this.id,
    required this.title,
    required this.cardTitle,
    required this.dayOffset,
  });

  final String id;
  final String title;
  final String cardTitle;
  final int dayOffset;
}

abstract final class _Cu {
  static const bg = Color(0xFFFFF0F5);
  static const bgMid = Color(0xFFF8E4EC);
  static const bgDeep = Color(0xFFF3D6E2);
  static const ink = Color(0xFF3A2A35);
  static const muted = Color(0xFF6B4A5A);
  static const pink = Color(0xFFC24D7F);
  static const green = Color(0xFF2E9E6F);
}

class _MiscarriageCheckupScreenState extends State<MiscarriageCheckupScreen> {
  static const _journeyId = 'miscarriage_support';

  static const _months = [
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

  static const _milestones = [
    _CheckupMilestone(
      id: 'week1',
      title: '1 Week Checkup',
      cardTitle: '1 Week Recovery Checkup',
      dayOffset: 7,
    ),
    _CheckupMilestone(
      id: 'week2',
      title: '2 Week Checkup',
      cardTitle: '2 Week Recovery Checkup',
      dayOffset: 14,
    ),
    _CheckupMilestone(
      id: 'week6',
      title: '6 Week Checkup',
      cardTitle: '6 Week Recovery Checkup',
      dayOffset: 42,
    ),
    _CheckupMilestone(
      id: 'preconception',
      title: 'Preconception Checkup',
      cardTitle: 'Preconception Checkup',
      dayOffset: 90,
    ),
  ];

  bool _loading = true;
  bool _saving = false;
  DateTime _lossDate = DateTime.now();
  Map<String, Map<String, dynamic>> _savedById = {};
  bool _showedLossRealignSnack = false;

  int get _days => widget.daysSinceLoss.clamp(0, 9999);

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  @override
  void didUpdateWidget(covariant MiscarriageCheckupScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.daysSinceLoss != widget.daysSinceLoss) {
      _showedLossRealignSnack = false;
      _load();
    }
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime _milestoneDate(_CheckupMilestone m) =>
      _dateOnly(_lossDate.add(Duration(days: m.dayOffset)));

  DateTime? _parseLossRaw(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return _dateOnly(raw);
    try {
      return _dateOnly((raw as dynamic).toDate() as DateTime);
    } catch (_) {
      if (raw is num) {
        return _dateOnly(DateTime.fromMillisecondsSinceEpoch(raw.toInt()));
      }
    }
    return null;
  }

  Future<DateTime> _resolveLossDate() async {
    final fromDays =
        _dateOnly(DateTime.now().subtract(Duration(days: _days)));

    try {
      final journey = await UserRepository.instance.getJourney(_journeyId);
      if (journey != null) {
        final dates = journey['dates'];
        if (dates is Map) {
          final parsed = _parseLossRaw(
            dates['miscarriageDate'] ?? dates['lossDate'],
          );
          if (parsed != null) {
            final gap = parsed.difference(fromDays).inDays.abs();
            if (gap <= 1) return parsed;
          }
        }
        final personalize = journey['personalize'];
        if (personalize is Map) {
          final parsed = _parseLossRaw(
            personalize['miscarriageDate'] ?? personalize['lossDate'],
          );
          if (parsed != null) {
            final gap = parsed.difference(fromDays).inDays.abs();
            if (gap <= 1) return parsed;
          }
        }
      }
    } catch (_) {}

    return fromDays;
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final loss = await _resolveLossDate();

      var syncResult = '';
      try {
        syncResult =
            await MiscarriageCheckupLossSync.ensureAndRealign(loss) ?? '';
      } catch (_) {}

      final items = await UserRepository.instance.getProfileToolItems(
        journeyId: _journeyId,
        toolType: 'checkups',
      );

      if (syncResult == 'realigned' && mounted && !_showedLossRealignSnack) {
        _showedLossRealignSnack = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Checkup dates updated for your recovery timeline',
              ),
              duration: Duration(seconds: 3),
            ),
          );
        });
      }

      final byId = <String, Map<String, dynamic>>{};
      for (final e in items) {
        final id = e['id']?.toString() ?? '';
        if (id.isNotEmpty) byId[id] = e;
      }

      if (!mounted) return;
      setState(() {
        _lossDate = loss;
        _savedById = byId;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _lossDate =
            _dateOnly(DateTime.now().subtract(Duration(days: _days)));
        _loading = false;
      });
    }
  }

  bool _isDone(_CheckupMilestone m) {
    final saved = _savedById[m.id];
    return saved != null && saved['done'] == true;
  }

  bool _isScheduled(_CheckupMilestone m) {
    final saved = _savedById[m.id];
    if (saved == null || saved['done'] == true) return false;
    final ms = (saved['dateMs'] as num?)?.toInt() ?? 0;
    return ms > 0;
  }

  DateTime get _today => _dateOnly(DateTime.now());

  DateTime _effectiveDay(_CheckupMilestone m) {
    final saved = _savedById[m.id];
    if (saved != null &&
        saved['done'] != true &&
        saved['isCustom'] == true) {
      final dateMs = MiscarriageCheckupLossSync._asInt(saved['dateMs']);
      if (dateMs != null && dateMs > 0) {
        return _dateOnly(DateTime.fromMillisecondsSinceEpoch(dateMs));
      }
    }
    return _milestoneDate(m);
  }

  bool _isOverdue(_CheckupMilestone m) {
    if (_isDone(m)) return false;
    return _effectiveDay(m).isBefore(_today);
  }

  DateTime? _scheduledAt(_CheckupMilestone m) {
    final saved = _savedById[m.id];
    if (saved == null) return null;
    final dateMs = MiscarriageCheckupLossSync._asInt(saved['dateMs']);
    if (dateMs == null || dateMs <= 0) return null;
    final hour = MiscarriageCheckupLossSync._asInt(saved['hour']) ?? 10;
    final minute = MiscarriageCheckupLossSync._asInt(saved['minute']) ?? 0;
    if (saved['done'] == true || saved['isCustom'] == true) {
      final d = DateTime.fromMillisecondsSinceEpoch(dateMs);
      return DateTime(d.year, d.month, d.day, hour, minute);
    }
    final day = _milestoneDate(m);
    return DateTime(day.year, day.month, day.day, hour, minute);
  }

  _CheckupMilestone get _nextMilestone {
    _CheckupMilestone? bestOverdue;
    DateTime? bestOverdueDay;
    for (final m in _milestones) {
      if (_isDone(m) || !_isOverdue(m)) continue;
      final day = _effectiveDay(m);
      if (bestOverdueDay == null || day.isBefore(bestOverdueDay)) {
        bestOverdueDay = day;
        bestOverdue = m;
      }
    }
    if (bestOverdue != null) return bestOverdue;

    _CheckupMilestone? bestScheduled;
    DateTime? bestAt;
    for (final m in _milestones) {
      if (_isDone(m)) continue;
      final at = _scheduledAt(m);
      if (at == null) continue;
      if (bestAt == null || at.isBefore(bestAt)) {
        bestAt = at;
        bestScheduled = m;
      }
    }
    if (bestScheduled != null) return bestScheduled;

    for (final m in _milestones) {
      if (!_isDone(m)) return m;
    }
    return _milestones.last;
  }

  bool get _allDone => _milestones.every(_isDone);

  DateTime _nextDateTime() {
    final m = _nextMilestone;
    if (_isOverdue(m)) {
      final scheduled = _scheduledAt(m);
      final hour = scheduled?.hour ?? 10;
      final minute = scheduled?.minute ?? 0;
      return DateTime(_today.year, _today.month, _today.day, hour, minute);
    }
    final scheduled = _scheduledAt(m);
    if (scheduled != null) return scheduled;
    final d = _milestoneDate(m);
    return DateTime(d.year, d.month, d.day, 10, 0);
  }

  bool _isUpcoming(_CheckupMilestone m) =>
      !_isDone(m) && m.id == _nextMilestone.id;

  String _formatDate(DateTime d) =>
      '${_months[d.month - 1]} ${d.day}, ${d.year}';

  String _formatTime(DateTime d) {
    final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    final period = d.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
    if (mounted) await _load();
  }

  Future<void> _syncReminders() async {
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
  }

  Future<void> _persistMilestone({
    required _CheckupMilestone m,
    required DateTime at,
    bool done = false,
    bool snack = true,
    String? snackMessage,
  }) async {
    final existing = await UserRepository.instance.getProfileToolItems(
      journeyId: _journeyId,
      toolType: 'checkups',
    );
    final day = _dateOnly(at);
    final suggested = _milestoneDate(m);
    final isCustom = day != suggested;
    final item = <String, dynamic>{
      'id': m.id,
      'title': m.title,
      'note': 'Miscarriage recovery checkup',
      'done': done,
      'dateMs': day.millisecondsSinceEpoch,
      'hour': at.hour,
      'minute': at.minute,
      'reminderEnabled': !done,
      'reminderHour': at.hour,
      'reminderMinute': at.minute,
      'isCustom': isCustom,
      'kind': 'miscarriage_milestone',
      'dayOffset': m.dayOffset,
      'basedOnLossMs': _lossDate.millisecondsSinceEpoch,
    };
    final next = [
      item,
      ...existing.where((e) => e['id']?.toString() != m.id),
    ];
    await UserRepository.instance.saveProfileToolItems(
      journeyId: _journeyId,
      toolType: 'checkups',
      items: next,
    );
    await _syncReminders();
    if (!mounted) return;
    await _load();
    if (snack) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            snackMessage ??
                (done
                    ? '${m.title} marked complete'
                    : '${m.title} saved — reminder set for that date'),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<DateTime?> _pickDateTime({DateTime? initial}) async {
    var selected = initial ?? _nextDateTime();
    final minDay = _lossDate.isAfter(_today) ? _lossDate : _today;
    var start = _dateOnly(selected);
    if (start.isBefore(minDay)) start = minDay;
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: start,
      firstDate: _lossDate,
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
    if (pickedDate == null || !mounted) return null;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(selected),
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
    if (pickedTime == null || !mounted) return null;
    return DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );
  }

  Future<void> _addToCalendar() async {
    if (_saving || _allDone) return;
    final m = _nextMilestone;
    final initial = _scheduledAt(m) ??
        DateTime(
          _milestoneDate(m).year,
          _milestoneDate(m).month,
          _milestoneDate(m).day,
          10,
        );
    final at = await _pickDateTime(initial: initial);
    if (at == null || !mounted) return;

    setState(() => _saving = true);
    try {
      HapticFeedback.mediumImpact();
      await _persistMilestone(m: m, at: at);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _editNextCheckup() async {
    if (_saving || _allDone) return;
    final m = _nextMilestone;
    final at = await _pickDateTime(initial: _nextDateTime());
    if (at == null || !mounted) return;
    setState(() => _saving = true);
    try {
      await _persistMilestone(
        m: m,
        at: at,
        snackMessage: '${m.title} date updated',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _markDone(_CheckupMilestone m) async {
    if (_saving) return;
    final at = _scheduledAt(m) ??
        DateTime(
          _milestoneDate(m).year,
          _milestoneDate(m).month,
          _milestoneDate(m).day,
          10,
        );
    setState(() => _saving = true);
    try {
      HapticFeedback.lightImpact();
      await _persistMilestone(
        m: m,
        at: at,
        done: true,
        snackMessage: '${m.title} marked complete',
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _scheduleMilestone(_CheckupMilestone m) async {
    if (_saving || _isDone(m)) return;
    final initial = _scheduledAt(m) ??
        DateTime(
          _milestoneDate(m).year,
          _milestoneDate(m).month,
          _milestoneDate(m).day,
          10,
        );
    final at = await _pickDateTime(initial: initial);
    if (at == null || !mounted) return;
    setState(() => _saving = true);
    try {
      await _persistMilestone(m: m, at: at);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final next = _nextMilestone;
    final nextAt = _loading ? DateTime.now() : _nextDateTime();
    final nextScheduled = !_loading && _isScheduled(next);
    final allDone = !_loading && _allDone;

    return Scaffold(
      backgroundColor: _Cu.bg,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: _Cu.pink),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(6, 4, 6, 0),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back_ios_new_rounded),
                          color: _Cu.ink,
                          iconSize: 18,
                        ),
                        const Expanded(
                          child: Text(
                            'Recovery Checkups',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: _Cu.ink,
                              letterSpacing: -0.2,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => _open(
                            PregnantNotificationsScreen(
                              journeyId: _journeyId,
                              daysSinceLoss: _days,
                            ),
                          ),
                          icon: const Icon(Icons.notifications_none_rounded),
                          color: _Cu.ink,
                        ),
                      ],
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
                        padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                        children: [
                          const _HeroHeader(),
                          const SizedBox(height: 20),
                          _NextCheckupCard(
                            title: allDone
                                ? 'All checkups complete'
                                : next.cardTitle,
                            dateLine: allDone
                                ? 'Great job staying on top of your recovery'
                                : _isOverdue(next)
                                    ? (nextScheduled
                                        ? 'Overdue — was ${_formatDate(_effectiveDay(next))} • ${_formatTime(nextAt)}'
                                        : 'Overdue — schedule as soon as you can')
                                    : '${_formatDate(nextAt)} • ${_formatTime(nextAt)}',
                            saving: _saving,
                            scheduled: nextScheduled,
                            allDone: allDone,
                            overdue: !allDone && _isOverdue(next),
                            onEditDate: allDone ? null : _editNextCheckup,
                            onAdd: allDone ? null : _addToCalendar,
                            onMarkDone: (!allDone && nextScheduled)
                                ? () => _markDone(next)
                                : null,
                          ),
                          const SizedBox(height: 26),
                          const Text(
                            'Recommended Checkups',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: _Cu.ink,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _RecommendedTimeline(
                            children: List.generate(_milestones.length, (i) {
                              final m = _milestones[i];
                              final done = _isDone(m);
                              final upcoming = _isUpcoming(m);
                              final scheduled = _isScheduled(m);
                              final overdue = _isOverdue(m);
                              final at = _scheduledAt(m);
                              final date = _effectiveDay(m);
                              final String subtitle;
                              if (done) {
                                subtitle =
                                    'Completed on ${_formatDate(at ?? date)}';
                              } else if (overdue && scheduled) {
                                subtitle =
                                    'Overdue — ${_formatDate(date)} • ${_formatTime(at!)}';
                              } else if (overdue) {
                                subtitle =
                                    'Overdue — was due ${_formatDate(date)}';
                              } else if (scheduled) {
                                subtitle =
                                    '${_formatDate(date)} • ${_formatTime(at!)}';
                              } else {
                                subtitle =
                                    'Suggested ${_formatDate(_milestoneDate(m))}';
                              }
                              return _TimelineItemData(
                                title: m.title,
                                subtitle: subtitle,
                                done: done,
                                upcoming: upcoming,
                                scheduled: scheduled,
                                overdue: overdue,
                                isLast: i == _milestones.length - 1,
                                onTap: done
                                    ? null
                                    : () => _scheduleMilestone(m),
                                onMarkDone: (!done && scheduled)
                                    ? () => _markDone(m)
                                    : null,
                              );
                            }),
                          ),
                          const SizedBox(height: 26),
                          const Text(
                            'Track Your Recovery',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: _Cu.ink,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _TrackChip(
                                label: 'Symptoms',
                                icon: Icons.monitor_heart_outlined,
                                bg: const Color(0xFFFFE8EF),
                                fg: const Color(0xFFE45A7A),
                                onTap: () => _open(
                                  const MiscarriageSymptomCheckerScreen(),
                                ),
                              ),
                              _TrackChip(
                                label: 'Reports',
                                icon: Icons.description_outlined,
                                bg: const Color(0xFFFFF0E4),
                                fg: const Color(0xFFE8913A),
                                onTap: () => _open(
                                  const MiscarriageImportantReportsScreen(),
                                ),
                              ),
                              _TrackChip(
                                label: 'Sleep',
                                icon: Icons.nightlight_round,
                                bg: const Color(0xFFFFE8F2),
                                fg: _Cu.pink,
                                onTap: () => _open(
                                  const BrideSleepTrackerScreen(
                                    journeyId: _journeyId,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          const _TipBanner(),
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

class _HeroHeader extends StatelessWidget {
  const _HeroHeader();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 148,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -8,
            top: 4,
            child: Container(
              width: 150,
              height: 140,
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFFFFD6E8).withValues(alpha: 0.85),
                    _Cu.bgMid.withValues(alpha: 0.5),
                    _Cu.bg.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Expanded(
                flex: 11,
                child: Padding(
                  padding: EdgeInsets.only(right: 8, top: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Your Health Matters',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: _Cu.ink,
                          height: 1.15,
                          letterSpacing: -0.4,
                        ),
                      ),
                      SizedBox(height: 10),
                      Text(
                        'Follow-up visits help your body heal safely after miscarriage.',
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.45,
                          fontWeight: FontWeight.w500,
                          color: _Cu.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: 10,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Image.asset(
                    'assets/images/new_mother_checkup_hero_doctor.png',
                    height: 148,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Image.asset(
                      'assets/images/miscarriage_tool_guidance.png',
                      height: 140,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.medical_services_rounded,
                        size: 72,
                        color: _Cu.pink,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NextCheckupCard extends StatelessWidget {
  const _NextCheckupCard({
    required this.title,
    required this.dateLine,
    required this.saving,
    required this.scheduled,
    required this.allDone,
    this.overdue = false,
    this.onEditDate,
    this.onAdd,
    this.onMarkDone,
  });

  final String title;
  final String dateLine;
  final bool saving;
  final bool scheduled;
  final bool allDone;
  final bool overdue;
  final VoidCallback? onEditDate;
  final VoidCallback? onAdd;
  final VoidCallback? onMarkDone;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE4EE),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  allDone
                      ? Icons.check_circle_rounded
                      : Icons.calendar_month_rounded,
                  color: allDone ? _Cu.green : const Color(0xFFC24D7F),
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      allDone
                          ? 'Checkups'
                          : overdue
                              ? 'Overdue checkup'
                              : (scheduled
                                  ? 'On your calendar'
                                  : 'Next Checkup'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: overdue
                            ? const Color(0xFFC45C2A)
                            : const Color(0xFF8A7A84),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      title,
                      softWrap: true,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2C2430),
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    GestureDetector(
                      onTap: onEditDate,
                      child: Text(
                        dateLine,
                        softWrap: true,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: overdue
                              ? const Color(0xFFC45C2A)
                              : const Color(0xFF8A7A84),
                          decoration: onEditDate != null
                              ? TextDecoration.underline
                              : null,
                          decorationColor: overdue
                              ? const Color(0xFFC45C2A)
                              : const Color(0xFF8A7A84),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (!allDone) ...[
            const SizedBox(height: 14),
            if (scheduled && onMarkDone != null) ...[
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: OutlinedButton(
                        onPressed: saving ? null : onAdd,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _Cu.pink,
                          side: const BorderSide(color: Color(0xFFF0C8D8)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          saving ? 'Saving…' : 'Reschedule',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: ElevatedButton(
                        onPressed: saving ? null : onMarkDone,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _Cu.green,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor:
                              _Cu.green.withValues(alpha: 0.45),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Mark done',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ] else
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: saving ? null : onAdd,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFC24D7F),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor:
                        const Color(0xFFC24D7F).withValues(alpha: 0.45),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    saving ? 'Saving…' : 'Add to Calendar',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _TimelineItemData {
  const _TimelineItemData({
    required this.title,
    required this.subtitle,
    required this.done,
    required this.upcoming,
    required this.scheduled,
    required this.isLast,
    this.overdue = false,
    this.onTap,
    this.onMarkDone,
  });

  final String title;
  final String subtitle;
  final bool done;
  final bool upcoming;
  final bool scheduled;
  final bool overdue;
  final bool isLast;
  final VoidCallback? onTap;
  final VoidCallback? onMarkDone;
}

class _RecommendedTimeline extends StatelessWidget {
  const _RecommendedTimeline({required this.children});

  final List<_TimelineItemData> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          for (final item in children) _TimelineRow(item: item),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.item});

  final _TimelineItemData item;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 26,
            child: Column(
              children: [
                const SizedBox(height: 12),
                if (item.done)
                  Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      color: Color(0xFF2E9E6F),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 14,
                    ),
                  )
                else if (item.upcoming)
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: item.overdue
                            ? const Color(0xFFC45C2A)
                            : const Color(0xFFC24D7F),
                        width: 3,
                      ),
                      color: Colors.white,
                    ),
                  )
                else
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: item.scheduled
                            ? const Color(0xFFC24D7F).withValues(alpha: 0.5)
                            : const Color(0xFFD8D0D4),
                        width: 2.2,
                      ),
                      color: Colors.white,
                    ),
                  ),
                if (!item.isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.only(top: 4),
                      color: item.done
                          ? const Color(0xFFC24D7F).withValues(alpha: 0.45)
                          : const Color(0xFFE8E0E4),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: item.onTap,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  margin: EdgeInsets.only(bottom: item.isLast ? 4 : 6),
                  padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                  decoration: BoxDecoration(
                    color: item.upcoming
                        ? (item.overdue
                            ? const Color(0xFFFFF3E8)
                            : const Color(0xFFFFF0F5))
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              softWrap: true,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: item.done
                                    ? const Color(0xFF8A7A84)
                                    : const Color(0xFF2C2430),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.subtitle,
                              softWrap: true,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: item.overdue && !item.done
                                    ? const Color(0xFFC45C2A)
                                    : const Color(0xFF8A7A84),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (item.upcoming && !item.done) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: item.overdue
                                ? const Color(0xFFFFE0C8)
                                : const Color(0xFFFFE4EE),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            item.overdue
                                ? 'Overdue'
                                : (item.scheduled ? 'Next' : 'Upcoming'),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: item.overdue
                                  ? const Color(0xFFC45C2A)
                                  : const Color(0xFFC24D7F),
                            ),
                          ),
                        ),
                      ] else if (item.scheduled && !item.done) ...[
                        const SizedBox(width: 8),
                        GestureDetector(
                          onTap: item.onMarkDone,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE7F6EC),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'Done?',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF2E9E6F),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackChip extends StatelessWidget {
  const _TrackChip({
    required this.label,
    required this.icon,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(40),
      child: SizedBox(
        width: 60,
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: bg,
                shape: BoxShape.circle,
                border: Border.all(color: _Cu.bgDeep, width: 1),
              ),
              child: Icon(icon, color: fg, size: 26),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: _Cu.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TipBanner extends StatelessWidget {
  const _TipBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _Cu.bgDeep, width: 1.2),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Tip: Keep follow-up visits and tell your clinician about heavy bleeding, fever, or worsening pain.',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: _Cu.ink,
              ),
            ),
          ),
          Image.asset(
            'assets/images/new_mother_checkup_tip_heart.png',
            width: 72,
            height: 72,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const Icon(
              Icons.favorite_rounded,
              size: 40,
              color: _Cu.pink,
            ),
          ),
        ],
      ),
    );
  }
}
