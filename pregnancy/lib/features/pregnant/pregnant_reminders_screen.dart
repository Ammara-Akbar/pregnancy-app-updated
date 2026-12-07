import 'package:flutter/material.dart';

import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'pregnant_water_reminder_screen.dart';

abstract final class _Rem {
  static const bg = AppColors.softPink;
  static const line = AppColors.ringPink;
  static const ink = AppColors.textDark;
  static const muted = AppColors.textMuted;
  static const magenta = AppColors.magenta;
  static const white = AppColors.white;
}

class PregnantRemindersScreen extends StatefulWidget {
  const PregnantRemindersScreen({
    super.key,
    this.journeyId = 'pregnant',
    this.onCountChanged,
    this.weeksPregnant = 20,
  });

  final String journeyId;
  final ValueChanged<int>? onCountChanged;
  final int weeksPregnant;

  @override
  State<PregnantRemindersScreen> createState() =>
      _PregnantRemindersScreenState();
}

class _PregnantRemindersScreenState extends State<PregnantRemindersScreen> {
  bool _loadInFlight = false;
  List<_ReminderItem> _reminders = [];

  int get _activeCount => _reminders.where((e) => e.enabled).length;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_loadInFlight) return;
    _loadInFlight = true;
    if (mounted) setState(() {});
    try {
      final maps = await UserRepository.instance.getAllUserReminders(
        journeyId: widget.journeyId,
      );
      if (!mounted) return;
      setState(() {
        _reminders = maps.map(_ReminderItem.fromMap).toList()
          ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));
        _loadInFlight = false;
      });
      widget.onCountChanged?.call(_activeCount);
      // Sync phone alerts in background — don't block the screen.
      ReminderNotificationService.instance
          .syncFromRepository(journeyId: widget.journeyId)
          .catchError((_) => 0);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadInFlight = false);
    }
  }

  String _clock(int hour, int minute) {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    final m = minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  Future<void> _toggle(_ReminderItem item, bool enabled) async {
    final index = _reminders.indexWhere(
      (e) => e.id == item.id && e.source == item.source,
    );
    if (index < 0) return;
    setState(() => _reminders[index] = item.copyWith(enabled: enabled));
    widget.onCountChanged?.call(_activeCount);
    try {
      await UserRepository.instance.setUserReminderEnabled(
        journeyId: widget.journeyId,
        source: item.source,
        reminderId: item.id,
        enabled: enabled,
      );
      await ReminderNotificationService.instance.syncFromRepository(
        journeyId: widget.journeyId,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _reminders[index] = item.copyWith(enabled: !enabled));
      widget.onCountChanged?.call(_activeCount);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _pickTime(_ReminderItem item) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: item.hour, minute: item.minute),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: _Rem.magenta,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;
    await _saveSchedule(
      item,
      hour: picked.hour,
      minute: picked.minute,
      days: item.days,
    );
  }

  Future<void> _setDays(_ReminderItem item, List<int> days) async {
    if (days.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick at least one day')),
      );
      return;
    }
    await _saveSchedule(item, hour: item.hour, minute: item.minute, days: days);
  }

  Future<void> _saveSchedule(
    _ReminderItem item, {
    required int hour,
    required int minute,
    required List<int> days,
  }) async {
    final index = _reminders.indexWhere(
      (e) => e.id == item.id && e.source == item.source,
    );
    if (index < 0) return;
    final previous = _reminders[index];
    setState(() {
      _reminders[index] = previous.copyWith(
        hour: hour,
        minute: minute,
        days: days,
        enabled: true,
      );
    });
    try {
      await UserRepository.instance.updateUserReminderSchedule(
        journeyId: widget.journeyId,
        source: item.source,
        reminderId: item.id,
        hour: hour,
        minute: minute,
        days: days,
      );
      if (!previous.enabled) {
        await UserRepository.instance.setUserReminderEnabled(
          journeyId: widget.journeyId,
          source: item.source,
          reminderId: item.id,
          enabled: true,
        );
      }
      final scheduled =
          await ReminderNotificationService.instance.syncFromRepository(
        journeyId: widget.journeyId,
      );
      widget.onCountChanged?.call(_activeCount);
      if (!mounted) return;
      final err = ReminderNotificationService.instance.lastError;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            err != null && scheduled == 0
                ? err
                : 'Saved · $scheduled phone alert${scheduled == 1 ? '' : 's'} set',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _reminders[index] = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _openWaterSettings(_ReminderItem item) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => PregnantWaterReminderScreen(
          journeyId: widget.journeyId,
        ),
      ),
    );
    if (changed == true && mounted) await _load();
  }

  Future<void> _remove(_ReminderItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove reminder?'),
        content: Text('Remove “${item.title}”?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Remove',
              style: TextStyle(color: _Rem.magenta),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() {
      _reminders.removeWhere((e) => e.id == item.id && e.source == item.source);
    });
    widget.onCountChanged?.call(_activeCount);
    try {
      await UserRepository.instance.deleteUserReminder(
        journeyId: widget.journeyId,
        source: item.source,
        reminderId: item.id,
      );
      ReminderNotificationService.instance.syncFromRepository(
        journeyId: widget.journeyId,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
      await _load();
    }
  }

  Future<void> _addReminder() async {
    var hour = 9;
    var minute = 0;
    var days = <int>[1, 2, 3, 4, 5, 6, 7];
    var title = '';
    var subtitle = '';

    final saved = await showGeneralDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (context, anim, secondaryAnim) {
        return _AddReminderDialog(
          initialHour: hour,
          initialMinute: minute,
          initialDays: days,
          clockLabel: _clock,
          onChanged: (h, m, d, t, s) {
            hour = h;
            minute = m;
            days = d;
            title = t;
            subtitle = s;
          },
        );
      },
      transitionBuilder: (context, anim, secondaryAnim, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, -0.14),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );

    if (saved != true || !mounted) return;

    try {
      await UserRepository.instance.addCustomReminder(
        journeyId: widget.journeyId,
        title: title,
        subtitle: subtitle,
        hour: hour,
        minute: minute,
        days: days,
      );
      await ReminderNotificationService.instance.syncFromRepository(
        journeyId: widget.journeyId,
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reminder saved')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Rem.bg,
      appBar: AppBar(
        backgroundColor: _Rem.bg,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _Rem.ink,
          ),
        ),
        title: const Text(
          'Reminders',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: _Rem.ink,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Add reminder',
            onPressed: _addReminder,
            icon: const Icon(Icons.add_rounded, color: _Rem.ink),
          ),
        ],
      ),
      body: RefreshIndicator(
              color: _Rem.magenta,
              onRefresh: _load,
              child: _reminders.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(20, 48, 20, 32),
                      children: [
                        if (_loadInFlight) ...[
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.only(bottom: 20),
                              child: SizedBox(
                                width: 28,
                                height: 28,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: _Rem.magenta,
                                ),
                              ),
                            ),
                          ),
                        ],
                        const Icon(
                          Icons.alarm_rounded,
                          size: 48,
                          color: _Rem.magenta,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _loadInFlight ? 'Loading reminders…' : 'No reminders yet',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: _Rem.ink,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _loadInFlight
                              ? 'Fetching your alerts'
                              : 'Tap + to add a reminder with your own title and note.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            color: _Rem.muted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (!_loadInFlight) ...[
                          const SizedBox(height: 22),
                          Center(
                            child: FilledButton.icon(
                              onPressed: _addReminder,
                              style: FilledButton.styleFrom(
                                backgroundColor: _Rem.magenta,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: const Icon(Icons.add_rounded),
                              label: const Text(
                                'Add Reminder',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                        ],
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                      itemCount: _reminders.length + 1,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return Text(
                            '$_activeCount active · tap time or days to edit',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: _Rem.muted,
                            ),
                          );
                        }
                        final item = _reminders[index - 1];
                        return _SimpleReminderCard(
                          item: item,
                          clock: _clock(item.hour, item.minute),
                          daysLabel: UserRepository.instance
                              .formatReminderDaysLabel(item.days),
                          onToggle: (v) => _toggle(item, v),
                          onPickTime: item.source == 'water'
                              ? () => _openWaterSettings(item)
                              : () => _pickTime(item),
                          onDaysChanged: (days) => _setDays(item, days),
                          onDelete: item.source == 'water'
                              ? null
                              : () => _remove(item),
                          onManage: item.source == 'water'
                              ? () => _openWaterSettings(item)
                              : null,
                        );
                      },
                    ),
            ),
    );
  }
}

class _AddReminderDialog extends StatefulWidget {
  const _AddReminderDialog({
    required this.initialHour,
    required this.initialMinute,
    required this.initialDays,
    required this.clockLabel,
    required this.onChanged,
  });

  final int initialHour;
  final int initialMinute;
  final List<int> initialDays;
  final String Function(int hour, int minute) clockLabel;
  final void Function(
    int hour,
    int minute,
    List<int> days,
    String title,
    String subtitle,
  ) onChanged;

  @override
  State<_AddReminderDialog> createState() => _AddReminderDialogState();
}

class _AddReminderDialogState extends State<_AddReminderDialog> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _subtitleCtrl;
  late int _hour;
  late int _minute;
  late List<int> _days;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController();
    _subtitleCtrl = TextEditingController();
    _hour = widget.initialHour;
    _minute = widget.initialMinute;
    _days = [...widget.initialDays];
    _titleCtrl.addListener(_notify);
    _subtitleCtrl.addListener(_notify);
  }

  void _notify() {
    widget.onChanged(
      _hour,
      _minute,
      _days,
      _titleCtrl.text,
      _subtitleCtrl.text,
    );
  }

  @override
  void dispose() {
    _titleCtrl.removeListener(_notify);
    _subtitleCtrl.removeListener(_notify);
    _titleCtrl.dispose();
    _subtitleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Align(
      alignment: Alignment.center,
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, 24 + bottomInset),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
              decoration: BoxDecoration(
                color: _Rem.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Add Reminder',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: _Rem.ink,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(context, false),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: _Rem.muted,
                          ),
                        ),
                      ],
                    ),
                    const Text(
                      'Choose any title and note for your alert.',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _Rem.muted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _titleCtrl,
                      autofocus: true,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: 'Title',
                        hintText: 'e.g. Take iron tablet',
                        filled: true,
                        fillColor: _Rem.bg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _subtitleCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      maxLines: 2,
                      decoration: InputDecoration(
                        labelText: 'Subtitle (optional)',
                        hintText: 'e.g. After breakfast with water',
                        filled: true,
                        fillColor: _Rem.bg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Time',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _Rem.ink,
                        ),
                      ),
                      trailing: TextButton(
                        onPressed: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: TimeOfDay(
                              hour: _hour,
                              minute: _minute,
                            ),
                            builder: (context, child) {
                              return Theme(
                                data: Theme.of(context).copyWith(
                                  colorScheme: Theme.of(context)
                                      .colorScheme
                                      .copyWith(primary: _Rem.magenta),
                                ),
                                child: child!,
                              );
                            },
                          );
                          if (picked == null) return;
                          setState(() {
                            _hour = picked.hour;
                            _minute = picked.minute;
                          });
                          _notify();
                        },
                        child: Text(
                          widget.clockLabel(_hour, _minute),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: _Rem.magenta,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const Text(
                      'Repeat on',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _Rem.ink,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _DayPicker(
                      selected: _days,
                      onChanged: (next) {
                        setState(() => _days = next);
                        _notify();
                      },
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: () {
                          if (_titleCtrl.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please enter a title'),
                              ),
                            );
                            return;
                          }
                          if (_days.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Pick at least one day'),
                              ),
                            );
                            return;
                          }
                          _notify();
                          Navigator.pop(context, true);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: _Rem.magenta,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Save Reminder',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SimpleReminderCard extends StatelessWidget {
  const _SimpleReminderCard({
    required this.item,
    required this.clock,
    required this.daysLabel,
    required this.onToggle,
    required this.onPickTime,
    required this.onDaysChanged,
    this.onDelete,
    this.onManage,
  });

  final _ReminderItem item;
  final String clock;
  final String daysLabel;
  final ValueChanged<bool> onToggle;
  final VoidCallback onPickTime;
  final ValueChanged<List<int>> onDaysChanged;
  final VoidCallback? onDelete;
  final VoidCallback? onManage;

  @override
  Widget build(BuildContext context) {
    final note = item.subtitle.trim().isNotEmpty
        ? item.subtitle.trim()
        : (item.source == 'custom' ? '' : item.sourceLabel);
    final isWater = item.source == 'water';

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        color: _Rem.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _Rem.line),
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
                      item.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _Rem.ink,
                      ),
                    ),
                    if (note.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        note,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _Rem.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Switch(
                value: item.enabled,
                activeThumbColor: _Rem.magenta,
                onChanged: onToggle,
              ),
              if (onManage != null)
                IconButton(
                  tooltip: 'Edit water schedule',
                  onPressed: onManage,
                  icon: const Icon(Icons.tune_rounded),
                  color: _Rem.magenta,
                ),
              if (onDelete != null)
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded),
                  color: _Rem.muted,
                ),
            ],
          ),
          const SizedBox(height: 8),
          InkWell(
            onTap: onPickTime,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: _Rem.bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    isWater
                        ? Icons.water_drop_rounded
                        : Icons.schedule_rounded,
                    color: _Rem.magenta,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isWater ? note : clock,
                      style: TextStyle(
                        fontSize: isWater ? 13.5 : 16,
                        fontWeight: FontWeight.w800,
                        color: _Rem.ink,
                      ),
                    ),
                  ),
                  Text(
                    isWater ? 'Edit' : 'Change',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _Rem.magenta,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          _DayPicker(
            selected: item.days,
            onChanged: onDaysChanged,
          ),
          const SizedBox(height: 6),
          Text(
            daysLabel,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _Rem.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _DayPicker extends StatelessWidget {
  const _DayPicker({
    required this.selected,
    required this.onChanged,
  });

  final List<int> selected;
  final ValueChanged<List<int>> onChanged;

  static const _labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < 7; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: InkWell(
              onTap: () {
                final day = i + 1;
                final next = [...selected];
                if (next.contains(day)) {
                  next.remove(day);
                } else {
                  next.add(day);
                }
                next.sort();
                onChanged(next);
              },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected.contains(i + 1) ? _Rem.magenta : _Rem.bg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color:
                        selected.contains(i + 1) ? _Rem.magenta : _Rem.line,
                  ),
                ),
                child: Text(
                  _labels[i],
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: selected.contains(i + 1) ? _Rem.white : _Rem.ink,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ReminderItem {
  const _ReminderItem({
    required this.id,
    required this.source,
    required this.sourceLabel,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.hour,
    required this.minute,
    required this.days,
    this.createdAtMs = 0,
  });

  final String id;
  final String source;
  final String sourceLabel;
  final String title;
  final String subtitle;
  final bool enabled;
  final int hour;
  final int minute;
  final List<int> days;
  final int createdAtMs;

  _ReminderItem copyWith({
    bool? enabled,
    int? hour,
    int? minute,
    List<int>? days,
  }) {
    return _ReminderItem(
      id: id,
      source: source,
      sourceLabel: sourceLabel,
      title: title,
      subtitle: subtitle,
      enabled: enabled ?? this.enabled,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      days: days ?? this.days,
      createdAtMs: createdAtMs,
    );
  }

  factory _ReminderItem.fromMap(Map<String, dynamic> map) {
    final rawDays = map['days'];
    final days = <int>[];
    if (rawDays is List) {
      for (final d in rawDays) {
        if (d == null) continue;
        final v = (d as num).toInt();
        if (v >= 1 && v <= 7) days.add(v);
      }
    }
    final id = map['id']?.toString() ?? '';
    var createdAtMs = (map['createdAtMs'] as num?)?.toInt() ?? 0;
    if (createdAtMs <= 0) {
      final raw = map['raw'];
      if (raw is Map) {
        createdAtMs = (raw['createdAtMs'] as num?)?.toInt() ?? 0;
      }
    }
    if (createdAtMs <= 0 && id.startsWith('custom_')) {
      createdAtMs = int.tryParse(id.substring(7)) ?? 0;
    }
    return _ReminderItem(
      id: id,
      source: map['source']?.toString() ?? 'custom',
      sourceLabel: map['sourceLabel']?.toString() ?? 'Reminder',
      title: map['title']?.toString() ?? 'Reminder',
      subtitle: map['subtitle']?.toString() ?? '',
      enabled: map['enabled'] != false,
      hour: (map['hour'] as num?)?.toInt() ?? 9,
      minute: (map['minute'] as num?)?.toInt() ?? 0,
      days: days.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : (days..sort()),
      createdAtMs: createdAtMs,
    );
  }
}
