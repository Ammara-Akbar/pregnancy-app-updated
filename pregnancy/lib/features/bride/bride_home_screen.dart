import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../onboarding/log_important_dates_screen.dart';
import 'bride_article_detail_screen.dart';
import 'bride_articles_screen.dart';
import 'bride_daily_tips_data.dart';
import 'bride_diet_nutrition_screen.dart';
import 'bride_featured_screen.dart';
import 'bride_guide_report_data.dart';
import 'bride_health_reports_guide_screen.dart';
import 'bride_plan_task.dart';
import 'bride_profile_tools_screen.dart';
import 'bride_task_detail_screen.dart';
import 'bride_today_tasks_screen.dart';
import 'bride_wedding_checklist_screen.dart';

/// Soft-pink home palette — matches new mother home styling.
abstract final class _BrideHome {
  static const bg = Color(0xFFFFF0F5);
  static const bgDeep = Color(0xFFF3D6E2);
  static const card = Color(0xFFFFF5F9);
  static const cardDeep = Color(0xFFFCEAF2);
  static const ink = Color(0xFF3A2A35);
  static const inkSoft = Color(0xFF6B4A5A);
  static const magenta = Color(0xFFC24D7F);
  static const plum = Color(0xFF8B4F9A);
  static const teal = Color(0xFF2F8F8A);
  static const green = Color(0xFF2E9E6F);
  static const blue = Color(0xFF4A90C8);
  static const orange = Color(0xFFE8913A);
}

class BrideHomeScreen extends StatefulWidget {
  const BrideHomeScreen({super.key, required this.userName});

  final String userName;

  @override
  State<BrideHomeScreen> createState() => _BrideHomeScreenState();
}

class _BrideHomeScreenState extends State<BrideHomeScreen> {
  static const _journeyId = 'bride';

  late List<BridePlanTask> _tasks = List.of(BridePlanTask.defaults);
  bool _tasksLoading = true;
  int _readinessPercent = 0;
  final _tipController = PageController();
  int _tipPage = 0;

  String get _displayName {
    final name = widget.userName.trim();
    return name.isEmpty ? 'Friend' : name.split(' ').first;
  }

  int get _completedTasks => _tasks.where((t) => t.done).length;
  int get _totalTasks => _tasks.isEmpty ? 1 : _tasks.length;

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.addListener(_onPrefsChanged);
    _loadTasksFromFirebase();
    _loadReadinessPercent();
  }

  @override
  void dispose() {
    UserPreferences.instance.removeListener(_onPrefsChanged);
    _tipController.dispose();
    super.dispose();
  }

  void _onPrefsChanged() {
    if (!mounted) return;
    final doneById = {for (final t in _tasks) t.id: t.done};
    final customs = _tasks.where((t) => t.isCustom).toList();
    setState(() {
      _tasks = BridePlanTask.withCompletion(doneById, customTasks: customs);
    });
  }

  Future<void> _loadReadinessPercent() async {
    try {
      final selections = await UserRepository.instance.getReportGuideSelections(
        journeyId: _journeyId,
      );
      if (!mounted) return;
      setState(() {
        _readinessPercent = BrideGuideReportData.readinessPercent(selections);
      });
    } catch (_) {}
  }

  Future<void> _loadTasksFromFirebase() async {
    try {
      final repo = UserRepository.instance;
      final completed = await repo.getDailyTaskCompletion(journeyId: _journeyId);
      final customMaps = await repo.getPlanCustomTasks(journeyId: _journeyId);
      final customs = customMaps
          .map(
            (m) => BridePlanTask.fromCustomMap(
              m,
              done: completed[(m['id'] ?? '').toString()] ?? false,
            ),
          )
          .where((t) => t.id.isNotEmpty)
          .toList();
      if (!mounted) return;
      setState(() {
        _tasks = BridePlanTask.withCompletion(completed, customTasks: customs);
        _tasksLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _tasksLoading = false);
    }
  }

  Future<void> _persistTasks() async {
    try {
      await UserRepository.instance.saveDailyTaskCompletion(
        journeyId: _journeyId,
        completed: BridePlanTask.completionMap(_tasks),
      );
    } catch (_) {}
  }

  Future<void> _persistTask(BridePlanTask task) async {
    try {
      await UserRepository.instance.setDailyTaskDone(
        journeyId: _journeyId,
        taskId: task.id,
        done: task.done,
      );
    } catch (_) {}
  }

  Future<void> _openTodayPlan() async {
    final result = await Navigator.of(context).push<List<BridePlanTask>>(
      MaterialPageRoute(
        builder: (_) => BrideTodayTasksScreen(
          tasks: _tasks,
          journeyId: _journeyId,
        ),
      ),
    );
    if (!mounted) return;
    if (result != null) {
      setState(() => _tasks = List.of(result));
      await _persistTasks();
    } else {
      await _loadTasksFromFirebase();
    }
  }

  Future<void> _openTaskDetail(BridePlanTask task) async {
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

  Future<void> _openReminders() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const BrideProfileToolsScreen(
          type: BrideProfileToolType.reminders,
          journeyId: _journeyId,
        ),
      ),
    );
  }

  Future<void> _openDiet() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const BrideDietNutritionScreen()),
    );
  }

  Future<void> _openChecklist() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const BrideWeddingChecklistScreen()),
    );
  }

  Future<void> _openHealthReportsGuide() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const BrideHealthReportsGuideScreen(),
      ),
    );
    if (!mounted) return;
    await _loadReadinessPercent();
  }

  Future<void> _openLogDates() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const LogImportantDatesScreen(
          journeyId: 'bride',
          editMode: true,
        ),
      ),
    );
  }

  void _openTip() {
    final tip = BrideDailyTipsData.tipForDate(DateTime.now());
    final article = tip.article;
    if (article == null) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const BrideArticlesScreen()),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BrideArticleDetailScreen(article: article),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tip = BrideDailyTipsData.tipForDate(DateTime.now());
    final tipText = tip.forRegion(isDesi: UserPreferences.instance.isDesi);
    final prefs = UserPreferences.instance;
    final wedding = prefs.weddingDate;
    final weddingDays = () {
      if (wedding == null) return null;
      final today = DateTime.now();
      final a = DateTime(today.year, today.month, today.day);
      final b = DateTime(wedding.year, wedding.month, wedding.day);
      return b.difference(a).inDays.clamp(0, 9999);
    }();
    final topPad = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: _BrideHome.bg,
      body: RefreshIndicator(
        color: _BrideHome.magenta,
        backgroundColor: _BrideHome.card,
        onRefresh: () async {
          await _loadTasksFromFirebase();
          await _loadReadinessPercent();
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: EdgeInsets.fromLTRB(16, topPad + 8, 16, 110),
          children: [
            _Header(
              name: _displayName,
              subtitle: weddingDays == null
                  ? 'Your bridal wellness journey'
                  : '$weddingDays days to your wedding',
            ),
            const SizedBox(height: 14),
            _WeddingHeroCard(
              weddingDays: weddingDays,
              wedding: wedding,
              onEdit: _openLogDates,
            ),
            const SizedBox(height: 14),
            _QuickActionsCard(
              actions: [
                _QuickItem('My Plan', Icons.checklist_rounded, _BrideHome.magenta,
                    const Color(0xFFFFD6E8), _openTodayPlan),
                _QuickItem('Diet', Icons.restaurant_rounded, _BrideHome.green,
                    const Color(0xFFD8F3E4), _openDiet),
                _QuickItem(
                    'Reminders',
                    Icons.notifications_active_rounded,
                    _BrideHome.orange,
                    const Color(0xFFFFE8D2),
                    _openReminders),
                _QuickItem('Checklist', Icons.fact_check_rounded, _BrideHome.plum,
                    const Color(0xFFEDE0F8), _openChecklist),
              ],
            ),
            const SizedBox(height: 14),
            _TipCard(
              title: 'Daily Tip',
              body: tipText,
              page: _tipPage,
              controller: _tipController,
              onPage: (i) => setState(() => _tipPage = i),
              onTap: _openTip,
              tips: [
                tipText,
                'Keep skincare gentle — cleanse, moisturize, sunscreen.',
                'Share one planning task today — teamwork lowers overwhelm.',
              ],
            ),
            const SizedBox(height: 18),
            _SectionTitle(
              title: "Today's Plan",
              action: 'View All',
              onAction: _openTodayPlan,
            ),
            const SizedBox(height: 10),
            if (_tasksLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(
                  child: CircularProgressIndicator(color: _BrideHome.magenta),
                ),
              )
            else ...[
              SizedBox(
                height: 158,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _tasks.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, i) {
                    final t = _tasks[i];
                    return _PlanTaskCard(
                      task: t,
                      onTap: () => _openTaskDetail(t),
                      onToggle: () => _toggleTask(t),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              _ProgressBar(done: _completedTasks, total: _totalTasks),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _ReadinessMiniCard(
                    percent: _readinessPercent,
                    onTap: _openHealthReportsGuide,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SideActionCard(
                    title: 'Wedding checklist',
                    subtitle: 'Track prep tasks',
                    icon: Icons.fact_check_rounded,
                    tint: const Color(0xFFEDE0F8),
                    color: _BrideHome.plum,
                    onTap: _openChecklist,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _SectionTitle(
              title: 'Featured For You',
              action: 'View all',
              onAction: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const BrideFeaturedScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            const _FeaturedRow(),
          ],
        ),
      ),
    );
  }
}

class _QuickItem {
  const _QuickItem(this.label, this.icon, this.color, this.tint, this.onTap);
  final String label;
  final IconData icon;
  final Color color;
  final Color tint;
  final VoidCallback onTap;
}

class _Header extends StatelessWidget {
  const _Header({required this.name, required this.subtitle});

  final String name;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final initial = name.isEmpty ? 'B' : name[0].toUpperCase();
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: _BrideHome.bgDeep, width: 2),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            'assets/images/journey_bride.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: const Color(0xFFFFC2D9),
              alignment: Alignment.center,
              child: Text(
                initial,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: 'Hi, $name ',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: _BrideHome.ink,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const TextSpan(text: '💍', style: TextStyle(fontSize: 15)),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: _BrideHome.inkSoft,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WeddingHeroCard extends StatelessWidget {
  const _WeddingHeroCard({
    required this.weddingDays,
    required this.wedding,
    required this.onEdit,
  });

  final int? weddingDays;
  final DateTime? wedding;
  final VoidCallback onEdit;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  Widget build(BuildContext context) {
    final dateLabel = wedding == null
        ? 'Add wedding date'
        : '${wedding!.day} ${_months[wedding!.month - 1]} ${wedding!.year}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 10, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.blush,
            AppColors.mistPink,
            AppColors.ringPink,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.magenta.withValues(alpha: 0.12),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Bride to Be 💖',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _BrideHome.ink,
                  ),
                ),
                const SizedBox(height: 8),
                if (weddingDays == null)
                  const Text(
                    'Set your date',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: _BrideHome.ink,
                    ),
                  )
                else
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$weddingDays',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: _BrideHome.magenta,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const TextSpan(
                          text: ' days left',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: _BrideHome.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.calendar_month_rounded,
                        size: 16, color: _BrideHome.magenta),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        dateLabel,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _BrideHome.inkSoft,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: onEdit,
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.edit_rounded, size: 14, color: _BrideHome.magenta),
                      SizedBox(width: 4),
                      Text(
                        'Edit Date',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _BrideHome.magenta,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Image.asset(
            'assets/images/journey_bride.png',
            height: 110,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => const Icon(
              Icons.favorite_rounded,
              size: 64,
              color: _BrideHome.magenta,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionsCard extends StatelessWidget {
  const _QuickActionsCard({required this.actions});

  final List<_QuickItem> actions;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: _BrideHome.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _BrideHome.bgDeep),
      ),
      child: Row(
        children: [
          for (final a in actions)
            Expanded(
              child: InkWell(
                onTap: a.onTap,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(
                          color: a.tint,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(a.icon, color: a.color, size: 22),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        a.label,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _BrideHome.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({
    required this.title,
    required this.body,
    required this.tips,
    required this.controller,
    required this.page,
    required this.onPage,
    required this.onTap,
  });

  final String title;
  final String body;
  final List<String> tips;
  final PageController controller;
  final int page;
  final ValueChanged<int> onPage;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
      decoration: BoxDecoration(
        color: _BrideHome.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _BrideHome.bgDeep),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 86,
            child: PageView.builder(
              controller: controller,
              itemCount: tips.length,
              onPageChanged: onPage,
              itemBuilder: (context, i) {
                return GestureDetector(
                  onTap: onTap,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.lightbulb_rounded,
                                    size: 18,
                                    color: _BrideHome.plum.withValues(alpha: 0.9)),
                                const SizedBox(width: 6),
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: _BrideHome.ink,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              tips[i],
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.35,
                                fontWeight: FontWeight.w500,
                                color: _BrideHome.inkSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.spa_rounded, size: 48, color: _BrideHome.plum),
                    ],
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(tips.length, (i) {
              final active = i == page;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 14 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: active ? _BrideHome.plum : _BrideHome.bgDeep,
                  borderRadius: BorderRadius.circular(99),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    required this.action,
    required this.onAction,
  });

  final String title;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: _BrideHome.ink,
            ),
          ),
        ),
        GestureDetector(
          onTap: onAction,
          child: Text(
            action,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: _BrideHome.magenta,
            ),
          ),
        ),
      ],
    );
  }
}

class _PlanTaskCard extends StatelessWidget {
  const _PlanTaskCard({
    required this.task,
    required this.onTap,
    required this.onToggle,
  });

  final BridePlanTask task;
  final VoidCallback onTap;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final progress = task.done ? 1.0 : 0.0;
    return SizedBox(
      width: 118,
      child: Material(
        color: _BrideHome.card,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _BrideHome.bgDeep),
            ),
            child: Column(
              children: [
                SizedBox(
                  width: 52,
                  height: 52,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 52,
                        height: 52,
                        child: CircularProgressIndicator(
                          value: progress <= 0 ? 0.02 : progress,
                          strokeWidth: 3.5,
                          backgroundColor: _BrideHome.bgDeep,
                          color: task.color,
                        ),
                      ),
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: task.color.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(task.icon, size: 18, color: task.color),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  task.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _BrideHome.ink,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  task.done ? 'Completed' : task.duration,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: _BrideHome.inkSoft,
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: onToggle,
                  child: Icon(
                    task.done
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 22,
                    color: task.done ? _BrideHome.green : _BrideHome.bgDeep,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final p = total <= 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$done of $total tasks',
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: _BrideHome.inkSoft,
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: p,
            minHeight: 8,
            backgroundColor: _BrideHome.bgDeep,
            color: _BrideHome.plum,
          ),
        ),
      ],
    );
  }
}

class _ReadinessMiniCard extends StatelessWidget {
  const _ReadinessMiniCard({required this.percent, required this.onTap});

  final int percent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _BrideHome.card,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _BrideHome.bgDeep),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFD6E8),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.health_and_safety_rounded,
                  color: _BrideHome.magenta,
                  size: 18,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Health readiness',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: _BrideHome.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$percent% complete',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _BrideHome.inkSoft,
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: (percent / 100).clamp(0.0, 1.0),
                  minHeight: 6,
                  backgroundColor: _BrideHome.bgDeep,
                  color: _BrideHome.magenta,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SideActionCard extends StatelessWidget {
  const _SideActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tint,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color tint;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _BrideHome.card,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _BrideHome.bgDeep),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: _BrideHome.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _BrideHome.inkSoft,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Open →',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeaturedRow extends StatelessWidget {
  const _FeaturedRow();

  @override
  Widget build(BuildContext context) {
    final cards = BrideFeaturedData.items.take(3).toList();
    final cardWidth = MediaQuery.sizeOf(context).width * 0.78;

    return SizedBox(
      height: 158,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: cards.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final card = cards[index];
          return Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => BrideFeaturedData.open(context, card),
              borderRadius: BorderRadius.circular(22),
              child: Ink(
                width: cardWidth,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  color: _BrideHome.cardDeep,
                  border: Border.all(color: _BrideHome.bgDeep),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: card.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          card.badge,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: card.accent,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        card.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: _BrideHome.ink,
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        card.subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: _BrideHome.inkSoft,
                          height: 1.3,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        'Explore →',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: card.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
