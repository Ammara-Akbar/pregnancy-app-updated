import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'pregnant_baby_growth_guide.dart';
import 'pregnant_baby_size.dart';
import 'pregnant_baby_size_guide_screen.dart';
import 'pregnant_baby_tracker_screen.dart';
import 'pregnant_breathing_screen.dart';
import 'pregnant_checkups_screen.dart';
import 'pregnant_daily_plan_data.dart';
import 'pregnant_diet_screen.dart';
import 'pregnant_fetus_stages.dart';
import 'pregnant_fetus_view.dart';
import 'pregnant_gentle_movement_screen.dart';
import 'pregnant_home_insights.dart';
import 'pregnant_hospital_bag_screen.dart';
import 'pregnant_kick_awareness_screen.dart';
import 'pregnant_kick_counter_screen.dart';
import 'pregnant_notifications_screen.dart';
import 'pregnant_reminders_screen.dart';
import 'pregnant_symptoms_health_screen.dart';
import 'pregnant_symptoms_log_screen.dart';
import 'pregnant_todays_plan_screen.dart';
import 'pregnant_update_pregnancy_date_sheet.dart';
import 'pregnant_vitamins_screen.dart';
import 'pregnant_water_tracker_screen.dart';
import 'pregnant_week_focus.dart';
import 'pregnant_home_week_bg.dart';

/// Peach womb palette — matches the animated fetus hero.
abstract final class _HomePeach {
  static const bgTop = Color(0xFFFFE8DC);
  static const bgMid = Color(0xFFFFD2C2);
  static const bgDeep = Color(0xFFF5B8A8);
  static const warm = Color(0xFFE8A090);
  static const ink = Color(0xFF4A2A24);
  static const inkSoft = Color(0xFF6B3A2E);
  static const magenta = Color(0xFFC24D7F);
  static const coral = Color(0xFFE06A45);
  static const plum = Color(0xFF8B4F9A);
  static const teal = Color(0xFF2F8F8A);
  static const green = Color(0xFF2E9E6F);
}

class PregnantHomeScreen extends StatefulWidget {
  const PregnantHomeScreen({
    super.key,
    required this.userName,
    required this.weeksPregnant,
  });

  final String userName;
  final int weeksPregnant;

  @override
  State<PregnantHomeScreen> createState() => _PregnantHomeScreenState();
}

class _PregnantHomeScreenState extends State<PregnantHomeScreen>
    with WidgetsBindingObserver {
  static const _journeyId = 'pregnant';
  final _scrollController = ScrollController();

  String _displayName = '';
  List<PregnantHomeTask> _tasks = const [];
  int _unreadNotifCount = 0;
  bool _loading = true;
  String _loadedDateKey = '';

  /// Day scrubber preview on home (null = live gestational day).
  int? _browseDay;

  PregnantDailyCheckIn _checkIn = PregnantDailyCheckIn.empty;
  int _waterGlasses = 0;
  int _waterGoal = 8;
  int _vitaminsTaken = 0;
  int _vitaminsTotal = 0;
  Map<String, dynamic>? _nextCheckup;

  int get _weeks => UserPreferences.instance.weeksPregnant;

  /// 0 = top of page, 1 = scrolled enough for compact app bar.
  double get _appBarCollapse {
    if (!_scrollController.hasClients) return 0;
    return (_scrollController.offset / 88).clamp(0.0, 1.0);
  }

  String get _trimester {
    if (_weeks <= 13) return '1st Trimester';
    if (_weeks <= 27) return '2nd Trimester';
    return '3rd Trimester';
  }

  String get _name {
    final n = _displayName.trim();
    if (n.isNotEmpty) return n.split(' ').first;
    final fallback = widget.userName.trim();
    return fallback.isEmpty ? 'Friend' : fallback.split(' ').first;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    UserPreferences.instance.setJourneyId(_journeyId);
    if (UserPreferences.instance.hasPregnancyDates) {
      UserPreferences.instance.ensureWeeksPregnant(widget.weeksPregnant);
    }
    _displayName = widget.userName;
    _tasks = PregnantDailyPlanData.tasksForWeek(_weeks);
    _loadedDateKey = UserRepository.dailyTaskDateKey();
    _loadHomeData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant PregnantHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.weeksPregnant != widget.weeksPregnant &&
        UserPreferences.instance.hasPregnancyDates) {
      UserPreferences.instance.ensureWeeksPregnant(widget.weeksPregnant);
      _loadHomeData();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _ensureTodayTasks();
    }
  }

  /// New calendar day → clear yesterday's checks and load a fresh task list.
  Future<void> _ensureTodayTasks() async {
    final today = UserRepository.dailyTaskDateKey();
    if (today != _loadedDateKey) {
      await _loadHomeData();
    }
  }

  String _formatDate(DateTime date) {
    const months = [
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _loadHomeData() async {
    try {
      final repo = UserRepository.instance;
      final profile = await repo.getProfile();
      await repo.hydrateLocalFromJourney(_journeyId);

      final sync = await PregnantDailyPlanData.loadAndSyncToday(
        journeyId: _journeyId,
        weeks: UserPreferences.instance.weeksPregnant,
      );
      final dateKey = sync.dateKey;

      final checkups = await repo.getProfileToolItems(
        journeyId: _journeyId,
        toolType: 'checkups',
      );
      final checkIn = await PregnantHomeCheckInStore.load(dateKey);

      try {
        await repo.syncJourneyNotificationsInbox(journeyId: _journeyId);
      } catch (_) {}
      final unread = await repo.getUnreadNotificationCount(
        journeyId: _journeyId,
      );

      ReminderNotificationService.instance.syncFromRepository(
        journeyId: _journeyId,
      );

      final upcomingCheckups =
          checkups.where((c) {
            if (c['done'] == true) return false;
            final ms = (c['dateMs'] as num?)?.toInt() ?? 0;
            return ms > 0;
          }).toList()..sort((a, b) {
            final aMs = (a['dateMs'] as num?)?.toInt() ?? 1 << 62;
            final bMs = (b['dateMs'] as num?)?.toInt() ?? 1 << 62;
            return aMs.compareTo(bMs);
          });
      Map<String, dynamic>? nextCheckup;
      if (upcomingCheckups.isNotEmpty) {
        nextCheckup = upcomingCheckups.first;
      }

      if (!mounted) return;
      setState(() {
        if (profile != null && profile.displayName.trim().isNotEmpty) {
          _displayName = profile.displayName.trim();
        }
        _loadedDateKey = dateKey;
        _tasks = sync.tasks;
        _unreadNotifCount = unread;
        _checkIn = checkIn;
        _waterGlasses = sync.waterGlasses;
        _waterGoal = sync.waterGoal;
        _vitaminsTaken = sync.vitaminsTaken;
        _vitaminsTotal = sync.vitaminsTotal;
        _nextCheckup = nextCheckup;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _tasks = PregnantDailyPlanData.tasksForWeek(_weeks);
        _loading = false;
      });
    }
  }

  Future<void> _saveCheckIn(PregnantDailyCheckIn value) async {
    setState(() => _checkIn = value);
    await PregnantHomeCheckInStore.save(
      UserRepository.dailyTaskDateKey(),
      value,
    );
  }

  Future<void> _addWaterGlass() async {
    final next = (_waterGlasses + 1).clamp(0, 30);
    setState(() => _waterGlasses = next);
    try {
      await UserRepository.instance.saveWaterIntake(
        journeyId: _journeyId,
        glasses: next,
      );
      final shouldDone = next >= _waterGoal;
      for (final task in _tasks.where((t) => t.isWater)) {
        if (task.done != shouldDone) {
          await _setTaskDone(task, shouldDone);
        }
      }
    } catch (_) {}
  }

  Future<void> _openWaterTracker() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const PregnantWaterTrackerScreen(journeyId: 'pregnant'),
      ),
    );
    if (!mounted) return;
    await _loadHomeData();
  }

  Future<void> _openVitamins() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PregnantVitaminsScreen(weeksPregnant: _weeks),
      ),
    );
    if (!mounted) return;
    await _loadHomeData();
  }

  Future<void> _openSymptoms() async {
    try {
      final entry = await UserRepository.instance.getSymptomLogEntry(
        journeyId: _journeyId,
      );
      final selected = <String>{
        for (final e in ((entry['selected'] as Map?) ?? const {}).entries)
          if (e.value == true) e.key.toString(),
      };
      if (entry['completed'] == true && selected.isNotEmpty) {
        if (!_checkIn.symptomsLogged) {
          await _saveCheckIn(_checkIn.copyWith(symptomsLogged: true));
        }
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PregnantSymptomsHealthScreen(
              selectedIds: selected,
              weeksPregnant: _weeks,
              journeyId: _journeyId,
            ),
          ),
        );
        return;
      }
    } catch (_) {}

    if (!mounted) return;
    final logged = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PregnantSymptomsLogScreen(weeksPregnant: _weeks),
      ),
    );
    if (!mounted) return;
    if (logged == true) {
      await _saveCheckIn(_checkIn.copyWith(symptomsLogged: true));
    }
  }

  Future<void> _setTaskDone(PregnantHomeTask task, bool done) async {
    final i = _tasks.indexWhere((t) => t.id == task.id);
    if (i == -1) return;
    final updated = task.copyWith(done: done);
    setState(() => _tasks[i] = updated);
    try {
      await UserRepository.instance.setDailyTaskDone(
        journeyId: _journeyId,
        taskId: updated.id,
        done: updated.done,
        totalCount: _tasks.length,
      );
    } catch (_) {
      // Keep local UI; SharedPreferences backup still applies on reload.
    }
  }

  String _checkupSubtitle(Map<String, dynamic> checkup) {
    final dateMs = (checkup['dateMs'] as num?)?.toInt();
    if (dateMs == null) {
      return checkup['note']?.toString() ?? 'Add date in Checkups';
    }
    final d = DateTime.fromMillisecondsSinceEpoch(dateMs);
    var subtitle = _formatDate(d);
    final hour = (checkup['hour'] as num?)?.toInt();
    final minute = (checkup['minute'] as num?)?.toInt();
    if (hour != null && minute != null) {
      final t = TimeOfDay(hour: hour, minute: minute);
      final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
      final m = t.minute.toString().padLeft(2, '0');
      final period = t.period == DayPeriod.am ? 'AM' : 'PM';
      subtitle = '$subtitle · $h:$m $period';
    }
    return subtitle;
  }

  Future<void> _openTodaysPlan({int initialTab = 0}) async {
    await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => PregnantTodaysPlanScreen(
          initialTab: initialTab,
          weeksPregnant: _weeks,
        ),
      ),
    );
    if (!mounted) return;
    await _loadHomeData();
  }

  Future<void> _openReminders() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PregnantRemindersScreen(
          journeyId: _journeyId,
          weeksPregnant: _weeks,
        ),
      ),
    );
    if (mounted) await _loadHomeData();
  }

  Future<void> _openCheckups() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PregnantCheckupsScreen(weeksPregnant: _weeks),
      ),
    );
    if (mounted) await _loadHomeData();
  }

  Future<void> _updatePregnancy() async {
    await showUpdatePregnancyDateSheet(context);
    if (!mounted) return;
    setState(() {
      _browseDay = null;
      _tasks = PregnantDailyPlanData.tasksForWeek(_weeks);
    });
    await _loadHomeData();
  }

  Future<void> _openWeekFocus(
    BuildContext context,
    PregnantWeekFocusItem item,
    int weeks,
  ) async {
    final Widget page = switch (item.target) {
      PregnantWeekFocusTarget.water => const PregnantWaterTrackerScreen(
        journeyId: 'pregnant',
      ),
      PregnantWeekFocusTarget.gentleMove => PregnantGentleMovementScreen(
        weeksPregnant: weeks,
      ),
      PregnantWeekFocusTarget.kickAwareness => PregnantKickAwarenessScreen(
        weeksPregnant: weeks,
      ),
      PregnantWeekFocusTarget.kickCounter => const PregnantKickCounterScreen(),
      PregnantWeekFocusTarget.breathing => const PregnantBreathingScreen(),
      PregnantWeekFocusTarget.vitamins => PregnantTodaysPlanScreen(
        weeksPregnant: weeks,
      ),
      PregnantWeekFocusTarget.hospitalBag => const PregnantHospitalBagScreen(),
      PregnantWeekFocusTarget.diet => PregnantDietScreen(weeksPregnant: weeks),
    };

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _WeekFocusActivityScreen(
          item: item,
          weeksPregnant: weeks,
          destination: page,
        ),
      ),
    );
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PregnantNotificationsScreen()),
    );
    if (!mounted) return;
    try {
      final unread = await UserRepository.instance.getUnreadNotificationCount(
        journeyId: _journeyId,
      );
      if (!mounted) return;
      setState(() => _unreadNotifCount = unread);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: UserPreferences.instance,
      builder: (context, _) {
        final hasDates = UserPreferences.instance.hasPregnancyDates;
        final weeks = UserPreferences.instance.currentPregnancyWeek;
        final todayDay = hasDates
            ? UserPreferences.instance.gestationalDays
            : 84;
        final displayDay = (_browseDay ?? todayDay).clamp(
          PregnantFetusStages.minDay,
          PregnantFetusStages.maxDay,
        );
        final size = PregnantBabySize.forWeek(weeks);
        final growth = PregnantBabyGrowthGuide.forWeek(weeks);
        final focus = PregnantWeekFocus.forWeek(weeks);
        final notifCount = _unreadNotifCount;

        return Scaffold(
          backgroundColor: _HomePeach.bgTop,
          body: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.magenta),
                )
              : Column(
                  children: [
                    AnimatedBuilder(
                      animation: _scrollController,
                      builder: (context, _) {
                        return _PinnedHomeAppBar(
                          collapse: _appBarCollapse,
                          name: _name,
                          subtitle: !hasDates
                              ? 'Add dates to personalize'
                              : displayDay != todayDay
                              ? 'Browsing baby growth'
                              : _trimester,
                          browsing: displayDay != todayDay,
                          notifCount: notifCount,
                          onNotifications: _openNotifications,
                          onJumpToToday: () =>
                              setState(() => _browseDay = null),
                        );
                      },
                    ),
                    Expanded(
                      child: ListView(
                        controller: _scrollController,
                        padding: EdgeInsets.zero,
                        children: [
                          if (hasDates)
                            _HomeBabyHero(
                              displayDay: displayDay,
                              todayDay: todayDay,
                              onUpdateDue: _updatePregnancy,
                              onSelectDay: (day) {
                                setState(() => _browseDay = day);
                              },
                              onOpenGrowth: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => PregnantBabyTrackerScreen(
                                      weeksPregnant: weeks,
                                    ),
                                  ),
                                );
                              },
                            )
                          else
                            _NoDatesHero(onAddDates: _updatePregnancy),
                          Container(
                            width: double.infinity,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  _HomePeach.bgDeep,
                                  _HomePeach.bgMid,
                                  _HomePeach.bgTop,
                                ],
                                stops: [0.0, 0.2, 1.0],
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                20,
                                8,
                                20,
                                110,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Quick Actions',
                                    style: TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: _HomePeach.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _QuickAction(
                                          icon: Icons.checklist_rounded,
                                          label: 'Plan',
                                          color: _HomePeach.magenta,
                                          tint: const Color(0xFFFFC2D9),
                                          onTap: () => _openTodaysPlan(),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _QuickAction(
                                          icon: Icons.restaurant_rounded,
                                          label: 'Diet',
                                          color: _HomePeach.plum,
                                          tint: const Color(0xFFE8C8F2),
                                          onTap: () {
                                            Navigator.of(context).push(
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    PregnantDietScreen(
                                                      weeksPregnant: weeks,
                                                    ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _QuickAction(
                                          icon: Icons.alarm_rounded,
                                          label: 'Remind',
                                          color: _HomePeach.teal,
                                          tint: const Color(0xFFB8E8E4),
                                          onTap: _openReminders,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _QuickAction(
                                          icon: Icons.healing_outlined,
                                          label: 'Symptoms',
                                          color: _HomePeach.plum,
                                          tint: const Color(0xFFE8C8F2),
                                          onTap: _openSymptoms,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  if (hasDates) ...[
                                    HomeBabyThisWeekCard(
                                      week: weeks,
                                      fruitName: size.fruitName,
                                      sizeLabel: size.sizeLabel,
                                      imageAsset: size.imageAsset,
                                      fact: growth.highlights.isNotEmpty
                                          ? growth.highlights.first
                                          : size.blurb,
                                      forYou: growth.momTip,
                                      onOpen: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                PregnantBabySizeGuideScreen(
                                                  weeksPregnant: weeks,
                                                ),
                                          ),
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                  _TodaysPlanStrip(
                                    waterGlasses: _waterGlasses,
                                    waterGoal: _waterGoal,
                                    tabletsTaken: _vitaminsTaken,
                                    tabletsTotal: _vitaminsTotal <= 0
                                        ? 3
                                        : _vitaminsTotal,
                                    onViewAll: () => _openTodaysPlan(),
                                    onOpenWater: _openWaterTracker,
                                    onToggleWater: _addWaterGlass,
                                    onOpenTablet: _openVitamins,
                                    onToggleTablet: _openVitamins,
                                    onOpenMeal: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => PregnantDietScreen(
                                            weeksPregnant: weeks,
                                          ),
                                        ),
                                      );
                                    },
                                    onToggleMeal: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => PregnantDietScreen(
                                            weeksPregnant: weeks,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  _UpcomingCheckupCard(
                                    title: !hasDates
                                        ? 'Log your dates first'
                                        : _nextCheckup == null
                                        ? 'Prenatal Checkup'
                                        : (_nextCheckup!['title']?.toString() ??
                                              'Prenatal Checkup'),
                                    whenLabel: !hasDates
                                        ? 'Add your due date to plan checkups'
                                        : _nextCheckup == null
                                        ? 'Tap to schedule your checkup'
                                        : _checkupSubtitle(_nextCheckup!),
                                    hasAppointment:
                                        hasDates && _nextCheckup != null,
                                    onOpen: _openCheckups,
                                  ),
                                  if (hasDates) ...[
                                    const SizedBox(height: 26),
                                    _SectionHeader(
                                      title: 'This week',
                                      action: focus.weekLabel,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      focus.headline,
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        height: 1.4,
                                        fontWeight: FontWeight.w600,
                                        color: _HomePeach.inkSoft,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    Row(
                                      children: [
                                        for (
                                          var i = 0;
                                          i < focus.items.length;
                                          i++
                                        ) ...[
                                          if (i > 0) const SizedBox(width: 10),
                                          Expanded(
                                            child: _FocusCard(
                                              icon: focus.items[i].icon,
                                              imageAsset:
                                                  focus.items[i].imageAsset,
                                              title: focus.items[i].title,
                                              subtitle: focus.items[i].subtitle,
                                              color: focus.items[i].color,
                                              background:
                                                  focus.items[i].background,
                                              onTap: () => _openWeekFocus(
                                                context,
                                                focus.items[i],
                                                weeks,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

/// Flo-style empty state when pregnancy dates are not logged yet.
class _NoDatesHero extends StatefulWidget {
  const _NoDatesHero({required this.onAddDates});

  final VoidCallback onAddDates;

  @override
  State<_NoDatesHero> createState() => _NoDatesHeroState();
}

class _NoDatesHeroState extends State<_NoDatesHero>
    with TickerProviderStateMixin {
  late final AnimationController _pulse;
  late final AnimationController _orbit;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _orbit = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _pulse.dispose();
    _orbit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 420,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_HomePeach.bgTop, _HomePeach.bgMid, _HomePeach.bgDeep],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 8, 28, 24),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onAddDates,
              borderRadius: BorderRadius.circular(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedBuilder(
                    animation: Listenable.merge([_pulse, _orbit]),
                    builder: (context, _) {
                      final breathe = Curves.easeInOut.transform(_pulse.value);
                      final scale = 0.94 + (breathe * 0.06);
                      return SizedBox(
                        width: 168,
                        height: 168,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Transform.scale(
                              scale: 1.05 + breathe * 0.08,
                              child: Container(
                                width: 168,
                                height: 168,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _HomePeach.coral.withValues(
                                    alpha: 0.06 + breathe * 0.04,
                                  ),
                                ),
                              ),
                            ),
                            Transform.rotate(
                              angle: _orbit.value * math.pi * 2,
                              child: CustomPaint(
                                size: const Size(152, 152),
                                painter: _NoDatesOrbitPainter(
                                  progress: breathe,
                                ),
                              ),
                            ),
                            Transform.scale(
                              scale: scale,
                              child: Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      Color(0xFFFFF8F4),
                                      Color(0xFFFFE0EC),
                                      Color(0xFFFFD2C2),
                                    ],
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: _HomePeach.magenta.withValues(
                                        alpha: 0.18,
                                      ),
                                      blurRadius: 22,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.9),
                                    width: 3,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.calendar_month_rounded,
                                  size: 36,
                                  color: _HomePeach.coral,
                                ),
                              ),
                            ),
                            Positioned(
                              right: 22,
                              top: 26,
                              child: Transform.translate(
                                offset: Offset(0, -3 + breathe * 6),
                                child: Container(
                                  width: 11,
                                  height: 11,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _HomePeach.magenta.withValues(
                                      alpha: 0.85,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: _HomePeach.magenta.withValues(
                                          alpha: 0.35,
                                        ),
                                        blurRadius: 7,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: 28,
                              bottom: 32,
                              child: Transform.translate(
                                offset: Offset(0, 2 - breathe * 5),
                                child: Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _HomePeach.coral.withValues(
                                      alpha: 0.75,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Log your last period',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: _HomePeach.ink,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'We’ll show your baby’s week, growth, and due date once you add it.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.45,
                      fontWeight: FontWeight.w500,
                      color: _HomePeach.inkSoft,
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

class _NoDatesOrbitPainter extends CustomPainter {
  _NoDatesOrbitPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 6;

    final track = Paint()
      ..color = const Color(0xFFFFD2C2).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(center, radius, track);

    final arc = Paint()
      ..shader = SweepGradient(
        colors: [
          const Color(0xFFC24D7F).withValues(alpha: 0.05),
          const Color(0xFFC24D7F),
          const Color(0xFFE06A45),
          const Color(0xFFE06A45).withValues(alpha: 0.05),
        ],
        stops: const [0.0, 0.35, 0.55, 1.0],
        transform: GradientRotation(-math.pi / 2 + progress * math.pi),
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 1.35,
      false,
      arc,
    );
  }

  @override
  bool shouldRepaint(covariant _NoDatesOrbitPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// One merged Flo-style hero: day strip + fetus age (calendar on label tap).
class _HomeBabyHero extends StatelessWidget {
  const _HomeBabyHero({
    required this.displayDay,
    required this.todayDay,
    required this.onUpdateDue,
    required this.onSelectDay,
    required this.onOpenGrowth,
  });

  final int displayDay;
  final int todayDay;
  final VoidCallback onUpdateDue;
  final ValueChanged<int> onSelectDay;
  final VoidCallback onOpenGrowth;

  @override
  Widget build(BuildContext context) {
    const dayStripTop = 8.0;
    const dayStripBand = 52.0;

    return Stack(
      children: [
        GestureDetector(
          onHorizontalDragEnd: (details) {
            final v = details.primaryVelocity ?? 0;
            if (v < -200) {
              onSelectDay(
                (displayDay + 1).clamp(
                  PregnantFetusStages.minDay,
                  PregnantFetusStages.maxDay,
                ),
              );
            } else if (v > 200) {
              onSelectDay(
                (displayDay - 1).clamp(
                  PregnantFetusStages.minDay,
                  PregnantFetusStages.maxDay,
                ),
              );
            }
          },
          onTap: onOpenGrowth,
          // Weeks/days label opens due/LMP calendar — same as mother age label.
          child: PregnantFetusView(
            gestationalDay: displayDay,
            height: 390,
            topContentInset: dayStripTop + dayStripBand,
            bottomContentInset: 8,
            showLabel: true,
            showBlurb: false,
            borderRadius: BorderRadius.zero,
            onInfoTap: onUpdateDue,
            infoIcon: Icons.calendar_today_rounded,
          ),
        ),
        Positioned(
          top: dayStripTop,
          left: 8,
          right: 8,
          child: PregnantDayStrip(
            selectedDay: displayDay,
            anchorDay: todayDay,
            span: 9,
            onSelect: onSelectDay,
          ),
        ),
      ],
    );
  }
}

class _PinnedHomeAppBar extends StatelessWidget {
  const _PinnedHomeAppBar({
    required this.collapse,
    required this.name,
    required this.subtitle,
    required this.browsing,
    required this.notifCount,
    required this.onNotifications,
    required this.onJumpToToday,
  });

  final double collapse;
  final String name;
  final String subtitle;
  final bool browsing;
  final int notifCount;
  final VoidCallback onNotifications;
  final VoidCallback onJumpToToday;

  @override
  Widget build(BuildContext context) {
    final t = collapse;
    final topPad = MediaQuery.paddingOf(context).top;
    final titleSize = 17.0 - (t * 1.2);
    final barPad = 10.0 - (t * 2);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.fromLTRB(16, topPad + barPad, 16, barPad + 2),
      // Same peach as the fetus/womb top so bar + body read as one surface.
      color: _HomePeach.bgTop,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 120),
                  curve: Curves.easeOutCubic,
                  style: TextStyle(
                    fontSize: titleSize,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.2,
                    color: _HomePeach.ink,
                    height: 1.1,
                  ),
                  child: Text(
                    'Hi, $name',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 140),
                  opacity: (1 - t * 0.25).clamp(0.65, 1),
                  child: Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12 - (t * 0.4),
                      fontWeight: FontWeight.w600,
                      color: _HomePeach.inkSoft,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (browsing) ...[
            TextButton(
              onPressed: onJumpToToday,
              style: TextButton.styleFrom(
                foregroundColor: _HomePeach.magenta,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Today',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 4),
          ],
          Transform.scale(
            scale: 1 - (t * 0.04),
            child: _HeroGlassButton(
              icon: Icons.notifications_none_rounded,
              onTap: onNotifications,
              badge: notifCount > 0 ? '$notifCount' : null,
              solid: t > 0.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroGlassButton extends StatelessWidget {
  const _HeroGlassButton({
    required this.icon,
    required this.onTap,
    this.badge,
    this.solid = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? badge;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: solid ? Colors.white : Colors.white.withValues(alpha: 0.72),
          elevation: solid ? 1.5 : 0,
          shadowColor: _HomePeach.coral.withValues(alpha: 0.25),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 40,
              height: 40,
              child: Icon(icon, size: 20, color: const Color(0xFF6B3A2E)),
            ),
          ),
        ),
        if (badge != null)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.magenta,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                badge!,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _TodaysPlanStrip extends StatelessWidget {
  const _TodaysPlanStrip({
    required this.waterGlasses,
    required this.waterGoal,
    required this.tabletsTaken,
    required this.tabletsTotal,
    required this.onViewAll,
    required this.onOpenWater,
    required this.onToggleWater,
    required this.onOpenTablet,
    required this.onToggleTablet,
    required this.onOpenMeal,
    required this.onToggleMeal,
  });

  final int waterGlasses;
  final int waterGoal;
  final int tabletsTaken;
  final int tabletsTotal;
  final VoidCallback onViewAll;
  final VoidCallback onOpenWater;
  final VoidCallback onToggleWater;
  final VoidCallback onOpenTablet;
  final VoidCallback onToggleTablet;
  final VoidCallback onOpenMeal;
  final VoidCallback onToggleMeal;

  @override
  Widget build(BuildContext context) {
    final waterDone = waterGoal > 0 && waterGlasses >= waterGoal;
    final tabletDone = tabletsTotal > 0 && tabletsTaken >= tabletsTotal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Text(
              "Today's Plan",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: _HomePeach.ink,
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: onViewAll,
              style: TextButton.styleFrom(
                foregroundColor: _HomePeach.magenta,
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'View All',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _PregPlanCard(
                title: 'Drink Water',
                status: '$waterGlasses / $waterGoal Glasses',
                icon: Icons.water_drop_rounded,
                tint: const Color(0xFFEEF0FF),
                accent: const Color(0xFF6B7FD7),
                done: waterDone,
                onTap: onOpenWater,
                onToggle: onToggleWater,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _PregPlanCard(
                title: 'Take Tablet',
                status: '$tabletsTaken / $tabletsTotal',
                icon: Icons.local_cafe_rounded,
                tint: const Color(0xFFEEF8F1),
                accent: const Color(0xFF5BA88A),
                done: tabletDone,
                onTap: onOpenTablet,
                onToggle: onToggleTablet,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _PregPlanCard(
                title: 'Eat Healthy',
                status: 'Add Meal',
                icon: Icons.rice_bowl_rounded,
                tint: const Color(0xFFFFEEF2),
                accent: const Color(0xFFE06A6A),
                done: false,
                onTap: onOpenMeal,
                onToggle: onToggleMeal,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PregPlanCard extends StatelessWidget {
  const _PregPlanCard({
    required this.title,
    required this.status,
    required this.icon,
    required this.tint,
    required this.accent,
    required this.done,
    required this.onTap,
    required this.onToggle,
  });

  final String title;
  final String status;
  final IconData icon;
  final Color tint;
  final Color accent;
  final bool done;
  final VoidCallback onTap;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: tint,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          height: 168,
          padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white,
                      Colors.white.withValues(alpha: 0.5),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
                child: Icon(icon, size: 28, color: accent),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF2F2A3A),
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                status,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: accent,
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: onToggle,
                child: Icon(
                  done
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 24,
                  color: accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
            color: _HomePeach.ink,
          ),
        ),
        const Spacer(),
        if (action != null)
          GestureDetector(
            onTap: onAction,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: _HomePeach.magenta,
                borderRadius: BorderRadius.circular(99),
                boxShadow: [
                  BoxShadow(
                    color: _HomePeach.magenta.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Text(
                action!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ignore: unused_element
class _TodayTasksPanel extends StatelessWidget {
  const _TodayTasksPanel({
    required this.tasks,
    required this.completed,
    required this.total,
    required this.percent,
    required this.onSeeAll,
    required this.onToggle,
  });

  final List<PregnantHomeTask> tasks;
  final int completed;
  final int total;
  final int percent;
  final VoidCallback onSeeAll;
  final ValueChanged<PregnantHomeTask> onToggle;

  @override
  Widget build(BuildContext context) {
    final remaining = (total - completed).clamp(0, total);
    final value = total == 0 ? 0.0 : (completed / total).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3EB),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _HomePeach.warm, width: 1.3),
        boxShadow: [
          BoxShadow(
            color: _HomePeach.warm.withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  "Today's tasks",
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: _HomePeach.ink,
                  ),
                ),
              ),
              TextButton(
                onPressed: onSeeAll,
                style: TextButton.styleFrom(
                  foregroundColor: _HomePeach.magenta,
                  backgroundColor: const Color(0xFFFFD6E8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
                child: const Text(
                  'See all',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  remaining == 0
                      ? 'All done — nice work'
                      : '$completed of $total done · $remaining left',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _HomePeach.inkSoft,
                  ),
                ),
              ),
              Text(
                '$percent%',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: _HomePeach.magenta,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: value,
              minHeight: 8,
              backgroundColor: _HomePeach.bgMid,
              color: _HomePeach.magenta,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < tasks.length; i++) ...[
            _HomeTaskRow(task: tasks[i], onToggle: () => onToggle(tasks[i])),
            if (i < tasks.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _TodayTipCard extends StatelessWidget {
  const _TodayTipCard({required this.tip});

  final String tip;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_HomePeach.bgDeep, _HomePeach.warm, _HomePeach.coral],
        ),
        boxShadow: [
          BoxShadow(
            color: _HomePeach.coral.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Today's tip",
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white.withValues(alpha: 0.95),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tip,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(
              'assets/images/tip_salad.png',
              width: 58,
              height: 58,
              fit: BoxFit.cover,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.title,
    required this.subtitle,
    required this.meta,
    required this.onTap,
    required this.accent,
    required this.tint,
    this.image,
    this.icon,
  });

  final String title;
  final String subtitle;
  final String meta;
  final VoidCallback onTap;
  final Color accent;
  final Color tint;
  final String? image;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [tint, Color.lerp(tint, const Color(0xFFFFF1E8), 0.55)!],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: accent, width: 1.6),
            boxShadow: [
              BoxShadow(
                color: accent.withValues(alpha: 0.22),
                blurRadius: 16,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                if (image != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.asset(
                      image!,
                      width: 58,
                      height: 58,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: tint,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          icon ?? Icons.chevron_right_rounded,
                          color: accent,
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: tint,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      icon ?? Icons.chevron_right_rounded,
                      color: accent,
                    ),
                  ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w900,
                          color: _HomePeach.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _HomePeach.inkSoft,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          meta,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    size: 17,
                    color: Colors.white,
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

class _HomeTaskRow extends StatelessWidget {
  const _HomeTaskRow({required this.task, required this.onToggle});

  final PregnantHomeTask task;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final done = task.done;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            color: done
                ? const Color(0xFFE8F7EF)
                : Colors.white.withValues(alpha: 0.78),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: done ? _HomePeach.green : _HomePeach.bgDeep,
              width: 1.2,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? _HomePeach.green : Colors.transparent,
                    border: Border.all(
                      color: done ? _HomePeach.green : _HomePeach.magenta,
                      width: 1.8,
                    ),
                  ),
                  child: done
                      ? const Icon(
                          Icons.check_rounded,
                          size: 15,
                          color: Colors.white,
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: _HomePeach.ink,
                          decoration: done ? TextDecoration.lineThrough : null,
                          decorationColor: _HomePeach.inkSoft,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        task.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: _HomePeach.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: done
                        ? const Color(0xFFC8F0DC)
                        : const Color(0xFFFFE0EC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(
                    task.imageAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Icon(
                      task.icon,
                      color: done ? _HomePeach.green : _HomePeach.magenta,
                      size: 18,
                    ),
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

/// Matches mother-home upcoming checkup card.
class _UpcomingCheckupCard extends StatelessWidget {
  const _UpcomingCheckupCard({
    required this.title,
    required this.whenLabel,
    required this.hasAppointment,
    required this.onOpen,
  });

  final String title;
  final String whenLabel;
  final bool hasAppointment;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: AppColors.blush,
        border: Border.all(color: AppColors.ringPink),
        boxShadow: [
          BoxShadow(
            color: AppColors.magenta.withValues(alpha: 0.12),
            blurRadius: 10,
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
                const Row(
                  children: [
                    Icon(
                      Icons.calendar_month_rounded,
                      size: 18,
                      color: AppColors.magenta,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Upcoming Checkup',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppColors.magenta,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  whenLabel,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: onOpen,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    hasAppointment ? 'View Details' : 'Schedule',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Image.asset(
            'assets/images/new_mother_checkup_hero_doctor.png',
            height: 108,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Image.asset(
              'assets/images/new_mother_pp_doctor_girl.png',
              height: 100,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.medical_services_rounded,
                size: 56,
                color: AppColors.magenta,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.tint,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: tint,
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 2.2),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Icon(icon, color: color, size: 26),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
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

class _FocusCard extends StatelessWidget {
  const _FocusCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.background,
    required this.onTap,
    this.imageAsset,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final Color background;
  final VoidCallback onTap;
  final String? imageAsset;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: color, width: 1.6),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.22),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: color.withValues(alpha: 0.35)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: imageAsset != null
                      ? Image.asset(
                          imageAsset!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              Icon(icon, color: color, size: 22),
                        )
                      : Icon(icon, color: color, size: 22),
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    color: _HomePeach.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    color: color,
                    fontWeight: FontWeight.w800,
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

class _WeekFocusActivityScreen extends StatelessWidget {
  const _WeekFocusActivityScreen({
    required this.item,
    required this.weeksPregnant,
    required this.destination,
  });

  final PregnantWeekFocusItem item;
  final int weeksPregnant;
  final Widget destination;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      appBar: AppBar(
        backgroundColor: AppColors.softPink,
        elevation: 0,
        foregroundColor: AppColors.burgundy,
        title: Text(
          item.title,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  colors: [item.background, AppColors.white],
                ),
                border: Border.all(color: item.color.withValues(alpha: 0.22)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.asset(
                      item.imageAsset,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          Icon(item.icon, color: item.color, size: 28),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Week $weeksPregnant',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: item.color,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.subtitle,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'This week’s focus',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.ringPink),
              ),
              child: Text(
                item.detail,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.45,
                  color: AppColors.textDark,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: () {
                  Navigator.of(
                    context,
                  ).push(MaterialPageRoute(builder: (_) => destination));
                },
                style: FilledButton.styleFrom(
                  backgroundColor: item.color,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  'Start ${item.title}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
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
