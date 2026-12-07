import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'bride_plan_task.dart';
import 'bride_task_detail_screen.dart';

class BrideTodayTasksScreen extends StatefulWidget {
  const BrideTodayTasksScreen({
    super.key,
    required this.tasks,
    this.journeyId = 'bride',
  });

  final List<BridePlanTask> tasks;
  final String journeyId;

  @override
  State<BrideTodayTasksScreen> createState() => _BrideTodayTasksScreenState();
}

class _BrideTodayTasksScreenState extends State<BrideTodayTasksScreen> {
  late List<BridePlanTask> _tasks = List.of(widget.tasks);
  List<BridePlanReminder> _reminders = [];
  bool _remindersLoading = true;

  int get _doneCount => _tasks.where((t) => t.done).length;
  int get _activeReminders => _reminders.where((r) => r.enabled).length;

  @override
  void initState() {
    super.initState();
    _loadReminders();
  }

  Future<void> _loadReminders() async {
    try {
      final maps = await UserRepository.instance.getPlanReminders(
        journeyId: widget.journeyId,
      );
      if (!mounted) return;
      setState(() {
        _reminders = maps
            .map(BridePlanReminder.fromMap)
            .where((r) => r.id.isNotEmpty)
            .toList();
        _remindersLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _remindersLoading = false);
    }
  }

  Future<void> _persistTask(BridePlanTask task) async {
    try {
      await UserRepository.instance.setDailyTaskDone(
        journeyId: widget.journeyId,
        taskId: task.id,
        done: task.done,
      );
    } catch (_) {}
  }

  Future<void> _persistCustomTasks() async {
    final customs = _tasks.where((t) => t.isCustom).map((t) => t.toCustomMap());
    await UserRepository.instance.savePlanCustomTasks(
      journeyId: widget.journeyId,
      tasks: customs.toList(),
    );
  }

  Future<void> _persistReminders() async {
    await UserRepository.instance.savePlanReminders(
      journeyId: widget.journeyId,
      reminders: _reminders.map((r) => r.toMap()).toList(),
    );
  }

  Future<void> _openDetail(BridePlanTask task) async {
    final result = await Navigator.of(context).push<BridePlanTask>(
      MaterialPageRoute(builder: (_) => BrideTaskDetailScreen(task: task)),
    );
    if (result != null && mounted) {
      setState(() {
        final i = _tasks.indexWhere((t) => t.id == result.id);
        if (i != -1) _tasks[i] = result;
      });
      await _persistTask(result);
    }
  }

  Future<void> _toggleTask(BridePlanTask task) async {
    final i = _tasks.indexWhere((t) => t.id == task.id);
    if (i == -1) return;
    final updated = _tasks[i].copyWith(done: !task.done);
    setState(() => _tasks[i] = updated);
    await _persistTask(updated);
  }

  Future<void> _deleteCustomTask(BridePlanTask task) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove plan?'),
        content: Text('Remove “${task.title}” from today’s checklist?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() {
      _tasks.removeWhere((t) => t.id == task.id);
      _reminders.removeWhere((r) => r.taskId == task.id);
    });
    try {
      await _persistCustomTasks();
      await _persistReminders();
    } catch (_) {}
  }

  static String _formatTime(TimeOfDay t) {
    final hour = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final minute = t.minute.toString().padLeft(2, '0');
    final period = t.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  InputDecoration _fieldDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.softPink,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  Future<void> _showAddPlanSheet() async {
    final titleCtrl = TextEditingController();
    final detailCtrl = TextEditingController();
    final durationCtrl = TextEditingController(text: 'Today');

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            20 + MediaQuery.viewInsetsOf(context).bottom,
          ),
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
              const SizedBox(height: 14),
              const Text(
                'Add your plan',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                textCapitalization: TextCapitalization.sentences,
                decoration: _fieldDecoration('Plan title'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: detailCtrl,
                textCapitalization: TextCapitalization.sentences,
                decoration: _fieldDecoration('Short description'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: durationCtrl,
                textCapitalization: TextCapitalization.sentences,
                decoration: _fieldDecoration('Duration (e.g. 10 minutes)'),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    if (titleCtrl.text.trim().isEmpty) return;
                    Navigator.pop(context, true);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Add to today’s plan',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (saved != true || !mounted) return;
    final task = BridePlanTask.custom(
      id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
      title: titleCtrl.text.trim(),
      subtitle: detailCtrl.text.trim(),
      duration: durationCtrl.text.trim(),
    );
    setState(() => _tasks = [..._tasks, task]);
    try {
      await _persistCustomTasks();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Plan added to today’s checklist'),
        ),
      );
    } catch (_) {}
  }

  Future<void> _showRemindersSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModal) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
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
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Plan reminders',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            await _addReminder(setModal);
                          },
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Add'),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.magenta,
                          ),
                        ),
                      ],
                    ),
                    const Text(
                      'Reminders are saved with your account.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_remindersLoading)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.magenta,
                          ),
                        ),
                      )
                    else if (_reminders.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 18),
                        child: Text(
                          'No reminders yet. Add one for water, walk, or your custom plans.',
                          style: TextStyle(
                            color: AppColors.textMuted,
                            height: 1.4,
                          ),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: _reminders.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final reminder = _reminders[index];
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.softPink,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: AppColors.mistPink),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.notifications_active_outlined,
                                    color: AppColors.magenta,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          reminder.title,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.textDark,
                                          ),
                                        ),
                                        Text(
                                          'Every day · ${reminder.timeLabel}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Switch.adaptive(
                                    value: reminder.enabled,
                                    activeThumbColor: AppColors.magenta,
                                    onChanged: (v) async {
                                      setState(() {
                                        _reminders[index] =
                                            reminder.copyWith(enabled: v);
                                      });
                                      setModal(() {});
                                      await _persistReminders();
                                    },
                                  ),
                                  IconButton(
                                    onPressed: () async {
                                      setState(() {
                                        _reminders.removeAt(index);
                                      });
                                      setModal(() {});
                                      await _persistReminders();
                                    },
                                    icon: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _addReminder(StateSetter setModal) async {
    if (_tasks.isEmpty) return;
    var selected = _tasks.first;
    var time = const TimeOfDay(hour: 9, minute: 0);

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialog) {
            return AlertDialog(
              title: const Text('Add plan reminder'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<BridePlanTask>(
                    initialValue: selected,
                    decoration: _fieldDecoration('Plan item'),
                    items: [
                      for (final task in _tasks)
                        DropdownMenuItem(
                          value: task,
                          child: Text(task.title),
                        ),
                    ],
                    onChanged: (v) {
                      if (v == null) return;
                      setDialog(() => selected = v);
                    },
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Reminder time'),
                    trailing: Text(
                      _formatTime(time),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: AppColors.magenta,
                      ),
                    ),
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: time,
                      );
                      if (picked != null) setDialog(() => time = picked);
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (ok != true || !mounted) return;
    final reminder = BridePlanReminder(
      id: 'rem_${DateTime.now().millisecondsSinceEpoch}',
      taskId: selected.id,
      title: selected.title,
      hour: time.hour,
      minute: time.minute,
    );
    setState(() => _reminders = [reminder, ..._reminders]);
    setModal(() {});
    await _persistReminders();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.of(context).pop(_tasks);
      },
      child: Scaffold(
        backgroundColor: AppColors.softPink,
        appBar: AppBar(
          backgroundColor: AppColors.softPink,
          elevation: 0,
          leading: IconButton(
            onPressed: () => Navigator.of(context).pop(_tasks),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 18,
              color: AppColors.textDark,
            ),
          ),
          title: const Text(
            'Today you will',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: 'Plan reminders',
              onPressed: _showRemindersSheet,
              icon: Badge(
                isLabelVisible: _activeReminders > 0,
                label: Text('$_activeReminders'),
                backgroundColor: AppColors.magenta,
                child: const Icon(Icons.notifications_outlined),
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _showAddPlanSheet,
          backgroundColor: AppColors.magenta,
          foregroundColor: AppColors.white,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add plan'),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  colors: [AppColors.blush, AppColors.mistPink],
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Your day at a glance',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '$_doneCount of ${_tasks.length} tasks completed. Add your own plans & reminders.',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textMuted,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 54,
                    height: 54,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: _tasks.isEmpty
                              ? 0
                              : _doneCount / _tasks.length,
                          strokeWidth: 5,
                          backgroundColor:
                              AppColors.white.withValues(alpha: 0.7),
                          color: AppColors.magenta,
                        ),
                        Text(
                          '${((_tasks.isEmpty ? 0 : _doneCount / _tasks.length) * 100).round()}%',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_activeReminders > 0) ...[
              const SizedBox(height: 12),
              Material(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: _showRemindersSheet,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.notifications_active_rounded,
                          color: AppColors.magenta,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '$_activeReminders active plan reminder${_activeReminders == 1 ? '' : 's'}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.skipGrey,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            for (final task in _tasks) ...[
              Material(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: () => _openDetail(task),
                  onLongPress:
                      task.isCustom ? () => _deleteCustomTask(task) : null,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: task.color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(task.icon, color: task.color, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      task.title,
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textDark,
                                        decoration: task.done
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                  ),
                                  if (task.isCustom)
                                    Container(
                                      margin: const EdgeInsets.only(left: 6),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.blush,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Text(
                                        'Yours',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.magenta,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                task.subtitle,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textMuted,
                                  height: 1.3,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                task.duration,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: task.color,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _toggleTask(task),
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: task.done
                                  ? AppColors.magenta
                                  : Colors.transparent,
                              border: Border.all(
                                color: task.done
                                    ? AppColors.magenta
                                    : AppColors.ringPink,
                                width: 2,
                              ),
                            ),
                            child: task.done
                                ? const Icon(
                                    Icons.check,
                                    size: 14,
                                    color: AppColors.white,
                                  )
                                : null,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.skipGrey,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}
