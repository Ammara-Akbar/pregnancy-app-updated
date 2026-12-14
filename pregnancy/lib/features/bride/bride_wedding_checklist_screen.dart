import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

/// Wedding checklist hub — countdown, progress & Firebase-backed tasks.
class BrideWeddingChecklistScreen extends StatefulWidget {
  const BrideWeddingChecklistScreen({super.key, this.journeyId = 'bride'});

  final String journeyId;

  @override
  State<BrideWeddingChecklistScreen> createState() =>
      _BrideWeddingChecklistScreenState();
}

class _BrideWeddingChecklistScreenState
    extends State<BrideWeddingChecklistScreen> {
  static const _bg = Color(0xFFFFF5F7);

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  bool _loading = true;
  Map<String, bool> _completed = {};
  List<_ChecklistTask> _customTasks = [];

  late final List<_CategoryDef> _categories = _defaultCategories();

  List<_CategoryDef> _defaultCategories() => [
    _CategoryDef(
      id: 'pre_wedding',
      title: 'Pre-Wedding Tasks',
      icon: Icons.card_giftcard_rounded,
      iconColor: AppColors.magenta,
      tasks: const [
        _TaskDef(id: 'pre_wedding_photographer', title: 'Book photographer'),
        _TaskDef(id: 'pre_wedding_guest_list', title: 'Finalize guest list'),
        _TaskDef(id: 'pre_wedding_mehndi', title: 'Book mehndi artist'),
        _TaskDef(id: 'pre_wedding_shower', title: 'Plan bridal shower'),
        _TaskDef(id: 'pre_wedding_makeup_trial', title: 'Confirm makeup trial'),
        _TaskDef(id: 'pre_wedding_transport', title: 'Book transport'),
        _TaskDef(id: 'pre_wedding_save_dates', title: 'Send save-the-dates'),
        _TaskDef(id: 'pre_wedding_hashtag', title: 'Choose wedding hashtag'),
        _TaskDef(id: 'pre_wedding_honeymoon', title: 'Plan honeymoon outline'),
        _TaskDef(id: 'pre_wedding_florist', title: 'Book florist'),
        _TaskDef(id: 'pre_wedding_seating', title: 'Arrange seating draft'),
        _TaskDef(id: 'pre_wedding_hotel', title: 'Confirm hotel block'),
      ],
    ),
    _CategoryDef(
      id: 'venue',
      title: 'Venue & Decorations',
      icon: Icons.location_on_rounded,
      iconColor: AppColors.iconFamily,
      tasks: const [
        _TaskDef(id: 'venue_book', title: 'Book main venue'),
        _TaskDef(id: 'venue_theme', title: 'Confirm décor theme'),
        _TaskDef(id: 'venue_lighting', title: 'Stage lighting plan'),
        _TaskDef(id: 'venue_stage', title: 'Mandap / stage design'),
        _TaskDef(id: 'venue_centrepieces', title: 'Table centrepieces'),
        _TaskDef(id: 'venue_entrance', title: 'Entrance décor'),
        _TaskDef(id: 'venue_photobooth', title: 'Photo booth setup'),
        _TaskDef(id: 'venue_walkthrough', title: 'Vendor walkthrough'),
      ],
    ),
    _CategoryDef(
      id: 'outfits',
      title: 'Outfits & Jewelry',
      icon: Icons.checkroom_rounded,
      iconColor: const Color(0xFF9B7BB8),
      tasks: const [
        _TaskDef(id: 'outfit_bridal', title: 'Bridal lehenga / gown'),
        _TaskDef(id: 'outfit_reception', title: 'Reception outfit'),
        _TaskDef(id: 'outfit_mehndi', title: 'Mehndi outfit'),
        _TaskDef(id: 'outfit_jewelry', title: 'Bridal jewelry set'),
        _TaskDef(id: 'outfit_groom', title: 'Groom coordination'),
        _TaskDef(id: 'outfit_accessories', title: 'Accessories & dupatta'),
        _TaskDef(id: 'outfit_shoes', title: 'Shoes & clutch'),
      ],
    ),
    _CategoryDef(
      id: 'beauty',
      title: 'Beauty & Wellness',
      icon: Icons.spa_rounded,
      iconColor: AppColors.magentaBright,
      tasks: const [
        _TaskDef(id: 'beauty_skincare', title: 'Skincare routine start'),
        _TaskDef(id: 'beauty_hair', title: 'Hair trial'),
        _TaskDef(id: 'beauty_makeup', title: 'Makeup trial'),
        _TaskDef(id: 'beauty_spa', title: 'Spa / glow session'),
        _TaskDef(id: 'beauty_final', title: 'Final beauty appointments'),
      ],
    ),
    _CategoryDef(
      id: 'invites',
      title: 'Invitations & Gifts',
      icon: Icons.mail_rounded,
      iconColor: AppColors.iconCalendar,
      tasks: const [
        _TaskDef(id: 'invites_design', title: 'Design invitations'),
        _TaskDef(id: 'invites_send', title: 'Print & send invites'),
        _TaskDef(id: 'invites_favors', title: 'Guest favors'),
        _TaskDef(id: 'invites_thanks', title: 'Thank-you gifts'),
      ],
    ),
    _CategoryDef(
      id: 'other',
      title: 'Other Essentials',
      icon: Icons.apps_rounded,
      iconColor: AppColors.textMuted,
      tasks: const [
        _TaskDef(id: 'other_budget', title: 'Budget tracker update'),
        _TaskDef(id: 'other_legal', title: 'Legal / paperwork'),
        _TaskDef(id: 'other_emergency', title: 'Emergency kit'),
        _TaskDef(id: 'other_timeline', title: 'Day-of timeline'),
      ],
    ),
  ];

  List<_ChecklistTask> _tasksForCategory(String categoryId) {
    final cat = _categories.firstWhere((c) => c.id == categoryId);
    return [
      for (final t in cat.tasks)
        _ChecklistTask(
          id: t.id,
          title: t.title,
          categoryId: categoryId,
          isCustom: false,
        ),
      ..._customTasks.where((t) => t.categoryId == categoryId),
    ];
  }

  int _doneFor(String categoryId) => _tasksForCategory(
    categoryId,
  ).where((t) => _completed[t.id] == true).length;

  int _totalFor(String categoryId) => _tasksForCategory(categoryId).length;

  int get _doneTotal => _categories.fold(0, (s, c) => s + _doneFor(c.id));

  int get _taskTotal => _categories.fold(0, (s, c) => s + _totalFor(c.id));

  double get _progress => _taskTotal == 0 ? 0 : _doneTotal / _taskTotal;

  DateTime get _weddingDate {
    final w = UserPreferences.instance.weddingDate;
    if (w != null) return DateTime(w.year, w.month, w.day);
    final now = DateTime.now();
    return DateTime(
      now.year,
      now.month,
      now.day,
    ).add(const Duration(days: 150));
  }

  int get _daysToGo {
    final today = DateTime.now();
    final t = DateTime(today.year, today.month, today.day);
    final diff = _weddingDate.difference(t).inDays;
    return diff < 0 ? 0 : diff.clamp(0, 9999);
  }

  String get _weddingLabel =>
      '${_weddingDate.day} ${_months[_weddingDate.month - 1]} ${_weddingDate.year}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final repo = UserRepository.instance;
      final completed = await repo.getWeddingChecklistTasks(
        journeyId: widget.journeyId,
      );
      final customMaps = await repo.getWeddingChecklistCustomTasks(
        journeyId: widget.journeyId,
      );

      if (!mounted) return;
      setState(() {
        _completed = Map<String, bool>.from(completed);
        _customTasks = customMaps
            .map(_ChecklistTask.fromMap)
            .where((t) => t.id.isNotEmpty && t.title.isNotEmpty)
            .toList();
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _persistCustomTasks() async {
    await UserRepository.instance.saveWeddingChecklistCustomTasks(
      journeyId: widget.journeyId,
      tasks: _customTasks.map((t) => t.toMap()).toList(),
    );
  }

  Future<void> _setTaskDone(_ChecklistTask task, bool done) async {
    setState(() => _completed[task.id] = done);
    try {
      await UserRepository.instance.setWeddingChecklistTaskDone(
        journeyId: widget.journeyId,
        taskId: task.id,
        done: done,
      );
    } catch (_) {}
  }

  Future<void> _openCategory(_CategoryDef category) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _CategoryDetailScreen(
          category: category,
          journeyId: widget.journeyId,
          initialTasks: _tasksForCategory(category.id),
          initialCompleted: Map<String, bool>.from(_completed),
          onToggle: (task, done) async {
            await _setTaskDone(task, done);
          },
          onAddCustom: (title) async {
            final task = _ChecklistTask(
              id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
              title: title,
              categoryId: category.id,
              isCustom: true,
            );
            setState(() => _customTasks = [..._customTasks, task]);
            await _persistCustomTasks();
            return task;
          },
          onDeleteCustom: (task) async {
            setState(() {
              _customTasks = _customTasks
                  .where((t) => t.id != task.id)
                  .toList();
              _completed.remove(task.id);
            });
            await _persistCustomTasks();
            try {
              await UserRepository.instance.setWeddingChecklistTaskDone(
                journeyId: widget.journeyId,
                taskId: task.id,
                done: false,
              );
            } catch (_) {}
          },
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final pct = (_progress * 100).round();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        centerTitle: true,
        foregroundColor: AppColors.textDark,
        title: const Text(
          'Wedding Checklist',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.magenta,
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 12, 4, 4),
                  decoration: BoxDecoration(
                    color: AppColors.softPink,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.mistPink),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _weddingLabel,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '$_daysToGo Days to go!',
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.magenta,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Image.asset(
                        'assets/images/bride_checklist_hero.png',
                        width: 110,
                        height: 120,
                        fit: BoxFit.contain,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Overall Progress',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    Text(
                      '$pct%',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.magenta,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _taskTotal == 0 ? 0 : _progress.clamp(0.05, 1.0),
                    minHeight: 10,
                    backgroundColor: AppColors.ringPink,
                    color: AppColors.magenta,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '$_doneTotal of $_taskTotal tasks completed',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 20),
                for (final cat in _categories) ...[
                  _CategoryTile(
                    title: cat.title,
                    icon: cat.icon,
                    iconColor: cat.iconColor,
                    done: _doneFor(cat.id),
                    total: _totalFor(cat.id),
                    onTap: () => _openCategory(cat),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ),
    );
  }
}

class _CategoryDef {
  const _CategoryDef({
    required this.id,
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.tasks,
  });

  final String id;
  final String title;
  final IconData icon;
  final Color iconColor;
  final List<_TaskDef> tasks;
}

class _TaskDef {
  const _TaskDef({required this.id, required this.title});

  final String id;
  final String title;
}

class _ChecklistTask {
  const _ChecklistTask({
    required this.id,
    required this.title,
    required this.categoryId,
    this.isCustom = false,
  });

  final String id;
  final String title;
  final String categoryId;
  final bool isCustom;

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'categoryId': categoryId,
    'isCustom': isCustom,
  };

  factory _ChecklistTask.fromMap(Map<String, dynamic> map) {
    return _ChecklistTask(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? 'Task').toString(),
      categoryId: (map['categoryId'] ?? 'other').toString(),
      isCustom: map['isCustom'] != false,
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.done,
    required this.total,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final Color iconColor;
  final int done;
  final int total;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$done/$total Completed',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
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
    );
  }
}

class _CategoryDetailScreen extends StatefulWidget {
  const _CategoryDetailScreen({
    required this.category,
    required this.journeyId,
    required this.initialTasks,
    required this.initialCompleted,
    required this.onToggle,
    required this.onAddCustom,
    required this.onDeleteCustom,
  });

  final _CategoryDef category;
  final String journeyId;
  final List<_ChecklistTask> initialTasks;
  final Map<String, bool> initialCompleted;
  final Future<void> Function(_ChecklistTask task, bool done) onToggle;
  final Future<_ChecklistTask> Function(String title) onAddCustom;
  final Future<void> Function(_ChecklistTask task) onDeleteCustom;

  @override
  State<_CategoryDetailScreen> createState() => _CategoryDetailScreenState();
}

class _CategoryDetailScreenState extends State<_CategoryDetailScreen> {
  static const _bg = Color(0xFFFFF5F7);

  late List<_ChecklistTask> _tasks = List.of(widget.initialTasks);
  late final Map<String, bool> _completed = Map.of(widget.initialCompleted);

  int get _doneCount => _tasks.where((t) => _completed[t.id] == true).length;

  Future<void> _toggle(_ChecklistTask task) async {
    final next = !(_completed[task.id] ?? false);
    setState(() => _completed[task.id] = next);
    await widget.onToggle(task, next);
  }

  Future<void> _addTask() async {
    final title = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const _AddChecklistTaskSheet(),
    );
    if (title == null || title.isEmpty || !mounted) return;
    final task = await widget.onAddCustom(title);
    if (!mounted) return;
    setState(() => _tasks = [..._tasks, task]);
  }

  Future<void> _deleteCustom(_ChecklistTask task) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove task?'),
        content: Text('Remove “${task.title}” from this checklist?'),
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
      _tasks = _tasks.where((t) => t.id != task.id).toList();
      _completed.remove(task.id);
    });
    await widget.onDeleteCustom(task);
  }

  @override
  Widget build(BuildContext context) {
    final cat = widget.category;
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        title: Text(
          cat.title,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addTask,
        backgroundColor: AppColors.magenta,
        foregroundColor: AppColors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add task',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '$_doneCount of ${_tasks.length} completed · long-press custom to remove',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
              itemCount: _tasks.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final task = _tasks[i];
                final done = _completed[task.id] ?? false;
                return Material(
                  color: done ? AppColors.softPink : AppColors.white,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => _toggle(task),
                    onLongPress: task.isCustom
                        ? () => _deleteCustom(task)
                        : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.mistPink),
                      ),
                      child: Row(
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: done
                                  ? AppColors.iconHealth
                                  : Colors.transparent,
                              border: Border.all(
                                color: done
                                    ? AppColors.iconHealth
                                    : AppColors.skipGrey,
                                width: 2,
                              ),
                            ),
                            child: done
                                ? const Icon(
                                    Icons.check,
                                    size: 15,
                                    color: AppColors.white,
                                  )
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              task.title,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                                decoration: done
                                    ? TextDecoration.lineThrough
                                    : null,
                                decorationColor: AppColors.textMuted,
                              ),
                            ),
                          ),
                          if (task.isCustom)
                            const Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: AppColors.magenta,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _AddChecklistTaskSheet extends StatefulWidget {
  const _AddChecklistTaskSheet();

  @override
  State<_AddChecklistTaskSheet> createState() => _AddChecklistTaskSheetState();
}

class _AddChecklistTaskSheetState extends State<_AddChecklistTaskSheet> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.85;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, 12 + bottomInset),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Material(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(24),
            clipBehavior: Clip.antiAlias,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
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
                    'Add checklist item',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _ctrl,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'e.g. Confirm DJ playlist',
                      filled: true,
                      fillColor: AppColors.softPink,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        final title = _ctrl.text.trim();
                        if (title.isEmpty) return;
                        Navigator.pop(context, title);
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.magenta,
                        foregroundColor: AppColors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Add task',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
