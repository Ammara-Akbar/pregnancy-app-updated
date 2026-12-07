import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../core/preferences/user_preferences.dart';
import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../pregnant/pregnant_fetus_view.dart';
import '../pregnant/pregnant_medicine_reminder_screen.dart';
import '../pregnant/pregnant_water_tracker_screen.dart';
import 'new_mother_baby_screen.dart';
import 'new_mother_baby_sleep_tracker_screen.dart';
import 'new_mother_daily_checkin_screen.dart';
import 'new_mother_diaper_tracker_screen.dart';
import 'new_mother_local_offers_screen.dart';
import 'new_mother_feeding_tracker_screen.dart';
import 'new_mother_health_screen.dart';
import 'new_mother_milestone_tracker_screen.dart';
import 'new_mother_notifications_screen.dart';
import 'new_mother_plan_screen.dart';
import 'new_mother_postpartum_checkup_screen.dart';
import 'new_mother_postpartum_exercises_screen.dart';
import 'new_mother_recovery_screen.dart';
import 'nutrition/screens/nutrition_diet_screen.dart';

class _DailyTask {
  _DailyTask({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    this.waterGlasses,
    this.maxGlasses = 8,
  });

  final String id;
  final String title;
  String subtitle;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  bool done = false;
  int? waterGlasses;
  int maxGlasses;
}

/// New mother home — peach hero like pregnancy, with baby-age care below.
class NewMotherHomeScreen extends StatefulWidget {
  const NewMotherHomeScreen({
    super.key,
    required this.userName,
    required this.daysPostpartum,
    this.babyName = 'Aaira',
    this.onSelectTab,
    this.onDeliveryDateChanged,
    this.refreshToken = 0,
  });

  final String userName;
  final String babyName;
  final int daysPostpartum;
  final ValueChanged<int>? onSelectTab;
  final void Function(int daysPostpartum, DateTime deliveryDate)?
      onDeliveryDateChanged;
  final int refreshToken;

  @override
  State<NewMotherHomeScreen> createState() => _NewMotherHomeScreenState();
}

class _NewMotherHomeScreenState extends State<NewMotherHomeScreen>
    with WidgetsBindingObserver {
  static const _journeyId = 'new_mother';

  final _scrollController = ScrollController();
  int? _browseBabyDay;
  static const _maxBabyDay = 730;

  late final List<_DailyTask> _tasks = [
    _DailyTask(
      id: 'water',
      title: 'Drink Water',
      subtitle: '8 glasses a day',
      icon: Icons.water_drop_rounded,
      iconBg: AppColors.white,
      iconColor: AppColors.iconBlue,
      waterGlasses: 0,
    ),
    _DailyTask(
      id: 'meds',
      title: 'Take Tablet',
      subtitle: 'As prescribed',
      icon: Icons.medication_rounded,
      iconBg: AppColors.white,
      iconColor: AppColors.iconHealth,
    ),
    _DailyTask(
      id: 'meals',
      title: 'Eat Protein Rich Meal',
      subtitle: 'Support healing',
      icon: Icons.restaurant_rounded,
      iconBg: AppColors.white,
      iconColor: AppColors.iconMedicine,
    ),
    _DailyTask(
      id: 'walk',
      title: 'Walk 15 Minutes',
      subtitle: 'Gentle outdoor walk',
      icon: Icons.directions_walk_rounded,
      iconBg: AppColors.white,
      iconColor: AppColors.iconFamily,
    ),
    _DailyTask(
      id: 'feed',
      title: 'Feed Baby',
      subtitle: 'Log feeds',
      icon: Icons.local_drink_rounded,
      iconBg: const Color(0xFFFFEEF4),
      iconColor: const Color(0xFFE86B9A),
      waterGlasses: 4,
      maxGlasses: 8,
    ),
    _DailyTask(
      id: 'diaper',
      title: 'Diaper Change',
      subtitle: 'Log changes',
      icon: Icons.baby_changing_station_rounded,
      iconBg: const Color(0xFFEEF6FF),
      iconColor: const Color(0xFF5B8FB8),
      waterGlasses: 2,
      maxGlasses: 6,
    ),
    _DailyTask(
      id: 'sleep',
      title: 'Sleep',
      subtitle: '8h 20m',
      icon: Icons.bedtime_rounded,
      iconBg: const Color(0xFFF3EDF8),
      iconColor: const Color(0xFF9B7BB8),
    ),
    _DailyTask(
      id: 'pelvic',
      title: 'Pelvic Floor Exercise',
      subtitle: '5–10 minutes',
      icon: Icons.self_improvement_rounded,
      iconBg: AppColors.white,
      iconColor: AppColors.iconCalendar,
    ),
    _DailyTask(
      id: 'mood',
      title: 'Mood Check-in',
      subtitle: 'How are you feeling?',
      icon: Icons.favorite_rounded,
      iconBg: AppColors.white,
      iconColor: AppColors.magenta,
    ),
  ];

  static const _planStripIds = ['feed', 'diaper', 'sleep'];

  bool _loading = false;
  bool _loadInFlight = false;
  bool _hasLoadedOnce = false;
  String _loadedDateKey = '';
  int _waterGoal = 8;
  DateTime? _appointmentAt;
  String _checkupTitle = '';
  bool _hasAppointment = false;
  int? _moodIndex;
  bool _hasMoodCheckinToday = false;
  int _unreadNotifCount = 0;

  /// Enabled medicine reminders + which are marked taken today.
  List<Map<String, dynamic>> _medicines = const [];
  Map<String, bool> _medicineTakenMap = const {};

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

  String get _name {
    final n = widget.userName.trim();
    return n.isEmpty ? 'Friend' : n.split(' ').first;
  }

  int get _todayBabyDay => widget.daysPostpartum.clamp(0, _maxBabyDay);

  int get _shownBabyDay =>
      (_browseBabyDay ?? _todayBabyDay).clamp(0, _todayBabyDay);

  double get _appBarCollapse {
    if (!_scrollController.hasClients) return 0;
    return (_scrollController.offset / 88).clamp(0.0, 1.0);
  }

  String _babyAgeLabel(int days) {
    if (days <= 0) return 'Newborn today';
    final weeks = days ~/ 7;
    final extra = days % 7;
    if (weeks == 0) return days == 1 ? '1 day old' : '$days days old';
    if (extra == 0) return weeks == 1 ? '1 week old' : '$weeks weeks old';
    return '$weeks weeks, $extra days old';
  }

  void _openBaby() {
    _open(
      NewMotherBabyScreen(
        daysPostpartum: widget.daysPostpartum,
        motherName: _name,
        babyName: widget.babyName,
      ),
    );
  }

  _DailyTask get _waterTask => _tasks.firstWhere((t) => t.id == 'water');

  _DailyTask get _medsTask => _tasks.firstWhere((t) => t.id == 'meds');

  int get _waterGlasses => _waterTask.waterGlasses ?? 0;

  int get _medicineTotal => _medicines.length.clamp(0, 99);

  int get _medicineTaken {
    if (_medicineTotal == 0) return _medsTask.done ? 1 : 0;
    var n = 0;
    for (final m in _medicines) {
      final id = m['id']?.toString() ?? '';
      if (id.isNotEmpty && _medicineTakenMap[id] == true) n++;
    }
    return n;
  }

  String? get _nextMedicineId {
    for (final m in _medicines) {
      final id = m['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      if (_medicineTakenMap[id] != true) return id;
    }
    return null;
  }

  String get _nextMedicineLabel {
    final id = _nextMedicineId;
    if (id == null) {
      if (_medicineTotal == 0) return 'Iron Tablet';
      return 'All taken';
    }
    for (final m in _medicines) {
      if (m['id']?.toString() == id) {
        return (m['name']?.toString().trim().isNotEmpty == true)
            ? m['name'].toString()
            : 'Medicine';
      }
    }
    return 'Medicine';
  }

  DateTime get _deliveryDate {
    final raw =
        DateTime.now().subtract(Duration(days: widget.daysPostpartum.clamp(0, 9999)));
    return DateTime(raw.year, raw.month, raw.day);
  }

  String get _checkupWhenLabel {
    final d = _appointmentAt;
    if (d == null) return 'Tap to schedule your checkup';
    final hour = d.hour;
    final minute = d.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final h12 = hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour);
    return '${d.day} ${_months[d.month - 1]} ${d.year} • $h12:$minute $period';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    UserPreferences.instance.setJourneyId(_journeyId);
    _loadHomeData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _ensureTodayData();
  }

  @override
  void didUpdateWidget(covariant NewMotherHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final daysChanged = oldWidget.daysPostpartum != widget.daysPostpartum;
    final refreshChanged = oldWidget.refreshToken != widget.refreshToken;
    if (daysChanged) _browseBabyDay = null;
    if (daysChanged || refreshChanged) {
      _loadHomeData();
      return;
    }
    if (oldWidget.userName != widget.userName ||
        oldWidget.babyName != widget.babyName) {
      setState(() {});
    }
  }

  void _ensureTodayData() {
    final todayKey = UserRepository.dailyTaskDateKey();
    if (_loadedDateKey.isEmpty || _loadedDateKey != todayKey) {
      _loadHomeData();
    }
  }

  Future<void> _loadHomeData() async {
    if (_loadInFlight) return;
    _loadInFlight = true;
    final todayKey = UserRepository.dailyTaskDateKey();
    try {
      final repo = UserRepository.instance;
      // Don't block UI on inbox sync.
      repo.syncJourneyNotificationsInbox(journeyId: _journeyId).catchError((_) {});

      final results = await Future.wait([
        repo.getDailyTaskCompletion(journeyId: _journeyId, dateKey: todayKey),
        repo.getWaterSettings(journeyId: _journeyId),
        repo.getWaterIntake(journeyId: _journeyId, dateKey: todayKey),
        repo.getProfileToolItems(journeyId: _journeyId, toolType: 'checkups'),
        repo.getUnreadNotificationCount(journeyId: _journeyId),
        repo.getDailyMoodCheckin(journeyId: _journeyId, dateKey: todayKey),
        repo.getMedicineReminders(journeyId: _journeyId),
        repo.getMedicineTaken(journeyId: _journeyId, dateKey: todayKey),
        repo.getProfileToolItems(
          journeyId: _journeyId,
          toolType: 'baby_checkups',
        ),
      ]);

      final completed = results[0] as Map<String, bool>;
      final waterSettings = results[1] as Map<String, dynamic>;
      final waterIntake = results[2] as Map<String, dynamic>;
      final checkups = results[3] as List<Map<String, dynamic>>;
      final unread = results[4] as int;
      final moodCheckin = results[5] as Map<String, dynamic>?;
      final medicineRaw = results[6] as List<Map<String, dynamic>>;
      final medicineTaken = results[7] as Map<String, bool>;
      final babyCheckups = results[8] as List<Map<String, dynamic>>;

      final medicines = medicineRaw
          .where((m) => m['enabled'] != false)
          .toList()
        ..sort((a, b) {
          final ah = (a['hour'] as num?)?.toInt() ?? 0;
          final bh = (b['hour'] as num?)?.toInt() ?? 0;
          final am = (a['minute'] as num?)?.toInt() ?? 0;
          final bm = (b['minute'] as num?)?.toInt() ?? 0;
          return (ah * 60 + am).compareTo(bh * 60 + bm);
        });

      final goalRaw = waterSettings['goalGlasses'];
      final goal = goalRaw is num ? goalRaw.round().clamp(4, 20) : 8;
      final glasses =
          ((waterIntake['glasses'] as num?)?.toInt() ?? 0).clamp(0, 30);

      Map<String, dynamic>? next;
      final babyUpcoming = babyCheckups.where((c) {
        if (c['done'] == true) return false;
        final ms = (c['dateMs'] as num?)?.toInt() ?? 0;
        return ms > 0;
      }).toList()
        ..sort((a, b) {
          final aMs = (a['dateMs'] as num?)?.toInt() ?? 0;
          final bMs = (b['dateMs'] as num?)?.toInt() ?? 0;
          return aMs.compareTo(bMs);
        });
      final upcoming = checkups.where((c) {
        if (c['done'] == true) return false;
        final ms = (c['dateMs'] as num?)?.toInt() ?? 0;
        return ms > 0;
      }).toList()
        ..sort((a, b) {
          final aMs = (a['dateMs'] as num?)?.toInt() ?? 0;
          final bMs = (b['dateMs'] as num?)?.toInt() ?? 0;
          return aMs.compareTo(bMs);
        });
      if (babyUpcoming.isNotEmpty) {
        next = babyUpcoming.first;
      } else {
        final milestones = upcoming
            .where((c) => _isPostpartumMilestoneId(c['id']?.toString()))
            .toList();
        if (milestones.isNotEmpty) {
          next = milestones.first;
        } else if (upcoming.isNotEmpty) {
          next = upcoming.first;
        }
      }

      DateTime? apptAt;
      var checkupTitle = '';
      var hasAppt = false;
      if (next != null) {
        final ms = (next['dateMs'] as num?)?.toInt();
        if (ms != null && ms > 0) {
          final hour = (next['hour'] as num?)?.toInt() ?? 10;
          final minute = (next['minute'] as num?)?.toInt() ?? 0;
          final id = next['id']?.toString() ?? '';
          final offset = NewMotherCheckupDeliverySync.milestoneOffsets[id];
          if (offset != null && next['kind']?.toString() != 'baby_checkup') {
            final day = _deliveryDate.add(Duration(days: offset));
            apptAt = DateTime(day.year, day.month, day.day, hour, minute);
          } else {
            final base = DateTime.fromMillisecondsSinceEpoch(ms);
            apptAt = DateTime(base.year, base.month, base.day, hour, minute);
          }
          hasAppt = true;
        }
        checkupTitle = _friendlyCheckupTitle(next);
      }

      if (!mounted) return;
      setState(() {
        _waterGoal = goal;
        _medicines = medicines;
        _medicineTakenMap = Map<String, bool>.from(medicineTaken);
        for (final task in _tasks) {
          task.done = completed[task.id] == true;
          if (task.id == 'water') {
            task.waterGlasses = glasses;
            task.maxGlasses = goal;
            task.done = glasses >= goal || task.done;
            task.subtitle = '$goal glasses a day';
          }
          if (task.id == 'meds') {
            if (medicines.isEmpty) {
              // keep completed['meds']
            } else {
              final allTaken = medicines.every((m) {
                final id = m['id']?.toString() ?? '';
                return id.isNotEmpty && medicineTaken[id] == true;
              });
              task.done = allTaken;
            }
          }
        }
        if (moodCheckin != null) {
          _moodIndex =
              ((moodCheckin['moodIndex'] as num?)?.toInt() ?? 2).clamp(0, 4);
          _hasMoodCheckinToday = true;
        } else {
          _hasMoodCheckinToday = completed['mood'] == true;
          if (_hasMoodCheckinToday) _moodIndex ??= 2;
        }
        _appointmentAt = apptAt;
        _checkupTitle = checkupTitle;
        _hasAppointment = hasAppt;
        _unreadNotifCount = unread;
        _loadedDateKey = todayKey;
        _loading = false;
        _hasLoadedOnce = true;
      });
      ReminderNotificationService.instance
          .syncFromRepository(journeyId: _journeyId)
          .catchError((_) => 0);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadedDateKey = todayKey;
        _loading = false;
        _hasLoadedOnce = true;
      });
    } finally {
      _loadInFlight = false;
    }
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NewMotherNotificationsScreen(
          daysPostpartum: widget.daysPostpartum,
        ),
      ),
    );
    if (!mounted) return;
    try {
      final unread = await UserRepository.instance.getUnreadNotificationCount(
        journeyId: _journeyId,
      );
      if (mounted) setState(() => _unreadNotifCount = unread);
    } catch (_) {}
  }

  Future<void> _persistTask(_DailyTask task) async {
    try {
      await UserRepository.instance.setDailyTaskDone(
        journeyId: _journeyId,
        taskId: task.id,
        done: task.done,
        totalCount: _tasks.length,
      );
    } catch (_) {}
  }

  Future<void> _persistWater(int glasses) async {
    try {
      await UserRepository.instance.saveWaterIntake(
        journeyId: _journeyId,
        glasses: glasses,
      );
      await UserRepository.instance.setDailyTaskDone(
        journeyId: _journeyId,
        taskId: 'water',
        done: glasses >= _waterGoal,
        totalCount: _tasks.length,
      );
    } catch (_) {}
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
    if (mounted) await _loadHomeData();
  }

  Future<void> _openCheckup() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NewMotherPostpartumCheckupScreen(
          daysPostpartum: widget.daysPostpartum,
        ),
      ),
    );
    if (mounted) await _loadHomeData();
  }

  Future<void> _openHealth(NewMotherHealthTab tab) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NewMotherHealthScreen(
          userName: widget.userName,
          babyName: widget.babyName,
          daysPostpartum: widget.daysPostpartum,
          initialTab: tab,
          onDeliveryDateChanged: widget.onDeliveryDateChanged,
        ),
      ),
    );
    if (mounted) await _loadHomeData();
  }

  void _openTask(String id) {
    switch (id) {
      case 'water':
        _open(const PregnantWaterTrackerScreen(journeyId: _journeyId));
      case 'meds':
        _open(const PregnantMedicineReminderScreen(journeyId: _journeyId));
      case 'feed':
        _open(const NewMotherFeedingTrackerScreen());
      case 'diaper':
        _open(const NewMotherDiaperTrackerScreen());
      case 'sleep':
        _open(const NewMotherBabySleepTrackerScreen());
      case 'pelvic':
      case 'walk':
        _open(const NewMotherPostpartumExercisesScreen());
      case 'mood':
        if (_hasMoodCheckinToday) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You already checked in today'),
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
        _openFullCheckIn();
      case 'meals':
        _open(const NewMotherNutritionDietScreen());
    }
  }

  List<_DailyTask> get _planStripTasks => [
        for (final id in _planStripIds)
          for (final t in _tasks)
            if (t.id == id) t,
      ];

  Future<void> _toggleTask(_DailyTask task) async {
    setState(() {
      task.done = !task.done;
      if (task.id == 'water' &&
          task.done &&
          (task.waterGlasses ?? 0) < task.maxGlasses) {
        task.waterGlasses = task.maxGlasses;
      }
    });
    if (task.id == 'water') {
      await _persistWater(task.waterGlasses ?? 0);
    } else {
      await _persistTask(task);
    }
  }

  Future<void> _addWaterGlass() async {
    final next = (_waterGlasses + 1).clamp(0, _waterGoal);
    setState(() {
      _waterTask.waterGlasses = next;
      _waterTask.done = next >= _waterGoal;
    });
    await _persistWater(next);
  }

  /// Ensures at least one medicine exists (Iron Tablet) for one-tap home use.
  Future<List<Map<String, dynamic>>> _ensureMedicines() async {
    List<Map<String, dynamic>> enabledOf(List<Map<String, dynamic>> raw) {
      final list = raw.where((m) => m['enabled'] != false).toList()
        ..sort((a, b) {
          final ah = (a['hour'] as num?)?.toInt() ?? 0;
          final bh = (b['hour'] as num?)?.toInt() ?? 0;
          final am = (a['minute'] as num?)?.toInt() ?? 0;
          final bm = (b['minute'] as num?)?.toInt() ?? 0;
          return (ah * 60 + am).compareTo(bh * 60 + bm);
        });
      return list;
    }

    if (_medicines.isNotEmpty) return _medicines;

    final existing = await UserRepository.instance.getMedicineReminders(
      journeyId: _journeyId,
    );
    final enabled = enabledOf(existing);
    if (enabled.isNotEmpty) return enabled;

    const iron = <String, dynamic>{
      'id': 'nm_iron_tablet',
      'name': 'Iron Tablet',
      'dose': '1 tablet',
      'hour': 9,
      'minute': 0,
      'enabled': true,
      'withFood': true,
      'category': 'mineral',
      'notes': 'As prescribed by doctor',
    };
    await UserRepository.instance.saveMedicineReminders(
      journeyId: _journeyId,
      reminders: [iron],
    );
    return [iron];
  }

  Future<void> _markMedicineTaken() async {
    try {
      final list = await _ensureMedicines();
      final takenMap = Map<String, bool>.from(
        await UserRepository.instance.getMedicineTaken(journeyId: _journeyId),
      );

      String? targetId;
      for (final m in list) {
        final id = m['id']?.toString() ?? '';
        if (id.isEmpty) continue;
        if (takenMap[id] != true) {
          targetId = id;
          break;
        }
      }

      if (targetId == null) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All medicines taken for today'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        setState(() {
          _medicines = list;
          _medicineTakenMap = takenMap;
          _medsTask.done = true;
        });
        await _persistTask(_medsTask);
        return;
      }

      await UserRepository.instance.setMedicineTaken(
        journeyId: _journeyId,
        medicineId: targetId,
        taken: true,
      );
      takenMap[targetId] = true;
      final allTaken = list.every((m) {
        final id = m['id']?.toString() ?? '';
        return id.isNotEmpty && takenMap[id] == true;
      });

      if (!mounted) return;
      setState(() {
        _medicines = list;
        _medicineTakenMap = takenMap;
        _medsTask.done = allTaken;
      });
      await _persistTask(_medsTask);
      if (!mounted) return;
      var name = 'Medicine';
      for (final m in list) {
        if (m['id']?.toString() == targetId) {
          final n = m['name']?.toString().trim();
          if (n != null && n.isNotEmpty) name = n;
          break;
        }
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$name marked as taken'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _openFullCheckIn({int? initialMoodIndex}) async {
    if (_hasMoodCheckinToday) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('You already checked in today'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final savedIndex = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => NewMotherDailyCheckinScreen(
          initialMoodIndex: initialMoodIndex ?? _moodIndex,
        ),
      ),
    );
    if (!mounted || savedIndex == null) return;
    final moodTask = _tasks.firstWhere((t) => t.id == 'mood');
    setState(() {
      _moodIndex = savedIndex.clamp(0, 4);
      _hasMoodCheckinToday = true;
      moodTask.done = true;
    });
    await _persistTask(moodTask);
  }

  Future<void> _pickDeliveryDate() async {
    final initial = _deliveryDate;
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(now.year - 3),
      lastDate: now,
      helpText: 'Date you became a new mother',
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.magenta,
                  onPrimary: AppColors.white,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;

    final today = DateTime.now();
    final a = DateTime(today.year, today.month, today.day);
    final b = DateTime(picked.year, picked.month, picked.day);
    final days = a.difference(b).inDays.clamp(0, 9999);

    try {
      await UserRepository.instance.saveJourneyDates(
        journeyId: _journeyId,
        deliveryDate: picked,
      );
      await UserRepository.instance.savePersonalize(
        journeyId: _journeyId,
        daysPostpartum: days,
        babyName: widget.babyName,
        personalize: {
          'deliveryDate': Timestamp.fromDate(picked),
          'daysPostpartum': days,
        },
      );
      await NewMotherCheckupDeliverySync.realignToDelivery(
        DateTime(picked.year, picked.month, picked.day),
      );
      setState(() => _browseBabyDay = null);
      widget.onDeliveryDateChanged?.call(days, picked);
      if (mounted) await _loadHomeData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved — Day $days postpartum'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save date. Try again.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  static bool _isPostpartumMilestoneId(String? id) {
    return id == 'week1' ||
        id == 'week6' ||
        id == 'month3' ||
        id == 'month6';
  }

  static String _friendlyCheckupTitle(Map<String, dynamic> item) {
    final raw = (item['title']?.toString() ?? '').trim();
    if (raw.isNotEmpty) return raw;
    final id = item['id']?.toString() ?? '';
    switch (id) {
      case 'week1':
        return '1 Week Checkup';
      case 'week6':
        return '6 Week Checkup';
      case 'month3':
        return '3 Month Checkup';
      case 'month6':
        return '6 Month Checkup';
    }
    if (item['kind']?.toString() == 'baby_checkup') return 'Baby Checkup';
    return 'Baby Checkup';
  }

  String _taskStatus(_DailyTask t) {
    if (t.id == 'water') return '$_waterGlasses / $_waterGoal Glasses';
    if (t.id == 'meds') {
      final total = _medicineTotal == 0 ? 1 : _medicineTotal;
      return '$_medicineTaken / $total Completed';
    }
    if (t.id == 'feed') {
      final n = t.waterGlasses ?? 0;
      return '$n / ${t.maxGlasses} Feeds';
    }
    if (t.id == 'diaper') {
      final n = t.waterGlasses ?? 0;
      return '$n / ${t.maxGlasses}';
    }
    if (t.id == 'sleep') return t.subtitle;
    if (t.done) return 'Completed';
    return t.subtitle;
  }

  double _taskProgress(_DailyTask t) {
    if (t.id == 'water') {
      return _waterGoal <= 0 ? 0 : (_waterGlasses / _waterGoal).clamp(0.0, 1.0);
    }
    if (t.id == 'meds') {
      final total = _medicineTotal == 0 ? 1 : _medicineTotal;
      return total <= 0 ? 0.0 : (_medicineTaken / total).clamp(0.0, 1.0);
    }
    if (t.id == 'feed' || t.id == 'diaper') {
      final n = t.waterGlasses ?? 0;
      return t.maxGlasses <= 0 ? 0 : (n / t.maxGlasses).clamp(0.0, 1.0);
    }
    return t.done ? 1 : 0;
  }

  @override
  Widget build(BuildContext context) {
    final shownDay = _shownBabyDay;
    final browsing = shownDay != _todayBabyDay;
    final babyName = widget.babyName.trim().isEmpty
        ? 'Baby'
        : widget.babyName.trim();

    return Scaffold(
      backgroundColor: _MomPeach.bgTop,
      body: Column(
        children: [
          AnimatedBuilder(
            animation: _scrollController,
            builder: (context, _) {
              return _PinnedMomAppBar(
                collapse: _appBarCollapse,
                name: _name,
                subtitle: browsing
                    ? 'Browsing $babyName’s days'
                    : _babyAgeLabel(_todayBabyDay),
                browsing: browsing,
                notifCount: _unreadNotifCount,
                onNotifications: _openNotifications,
                onJumpToToday: () => setState(() => _browseBabyDay = null),
              );
            },
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.magenta,
              backgroundColor: AppColors.white,
              onRefresh: _loadHomeData,
              child: ListView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: EdgeInsets.zero,
                children: [
                  _BabyAgeHero(
                    displayDay: shownDay,
                    todayDay: _todayBabyDay,
                    ageLabel: _babyAgeLabel(shownDay),
                    onEditBirth: _pickDeliveryDate,
                    onSelectDay: (day) => setState(
                      () => _browseBabyDay =
                          day == _todayBabyDay ? null : day,
                    ),
                  ),
                  Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          _MomPeach.bgDeep,
                          _MomPeach.bgMid,
                          _MomPeach.bgTop,
                        ],
                        stops: [0.0, 0.18, 1.0],
                      ),
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                    const _SectionTitle(title: 'Quick Actions'),
                    const SizedBox(height: 10),
                    _QuickActionsCard(
                      onBabyCare: _openBaby,
                      onMilestones: () => _open(
                        NewMotherMilestoneTrackerScreen(
                          daysPostpartum: widget.daysPostpartum,
                        ),
                      ),
                      onRecovery: () {
                        _open(
                          NewMotherRecoveryScreen(
                            daysPostpartum: widget.daysPostpartum,
                          ),
                        );
                      },
                      onFeeding: () =>
                          _open(const NewMotherFeedingTrackerScreen()),
                    ),
                    const SizedBox(height: 14),
                    _LocalOffersSupportCard(
                      onTap: () =>
                          _open(const NewMotherLocalOffersScreen()),
                    ),
                    const SizedBox(height: 16),
                    _SectionTitle(
                      title: "Today's Plan",
                      action: 'View All',
                      onAction: () => _open(
                        NewMotherPlanScreen(
                          showBack: true,
                          daysPostpartum: widget.daysPostpartum,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 168,
                      child: Row(
                        children: [
                          for (var i = 0; i < _planStripTasks.length; i++) ...[
                            if (i > 0) const SizedBox(width: 10),
                            Expanded(
                              child: _PlanTaskCard(
                                task: _planStripTasks[i],
                                status: _taskStatus(_planStripTasks[i]),
                                progress: _taskProgress(_planStripTasks[i]),
                                onTap: () =>
                                    _openTask(_planStripTasks[i].id),
                                onToggle: () =>
                                    _toggleTask(_planStripTasks[i]),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    const _SectionTitle(title: 'Mother Daily Care'),
                    const SizedBox(height: 10),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _WaterCard(
                              glasses: _waterGlasses,
                              goal: _waterGoal,
                              onAdd: _addWaterGlass,
                              onOpen: () => _open(
                                const PregnantWaterTrackerScreen(
                                  journeyId: _journeyId,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _MedicineCard(
                              taken: _medicineTaken,
                              total:
                                  _medicineTotal == 0 ? 1 : _medicineTotal,
                              nextLabel: _nextMedicineLabel,
                              allDone: _medicineTotal > 0 &&
                                  _medicineTaken >= _medicineTotal,
                              onMark: _markMedicineTaken,
                              onOpen: () => _open(
                                const PregnantMedicineReminderScreen(
                                  journeyId: _journeyId,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _UpcomingCheckupCard(
                      title: _checkupTitle.isEmpty
                          ? 'Baby Checkup'
                          : _checkupTitle,
                      whenLabel: _checkupWhenLabel,
                      hasAppointment: _hasAppointment,
                      onOpen: _openCheckup,
                    ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── UI pieces ───────────────────────────────────────────────────────────────

abstract final class _MomPeach {
  static const bgTop = Color(0xFFFFE8DC);
  static const bgMid = Color(0xFFFFD2C2);
  static const bgDeep = Color(0xFFF5B8A8);
  static const warm = Color(0xFFE8A090);
  static const ink = Color(0xFF4A2A24);
  static const inkSoft = Color(0xFF6B3A2E);
  static const magenta = Color(0xFFC24D7F);
  static const coral = Color(0xFFE06A45);
}

/// Same peach womb hero as pregnancy home, labeled for baby age.
class _BabyAgeHero extends StatelessWidget {
  const _BabyAgeHero({
    required this.displayDay,
    required this.todayDay,
    required this.ageLabel,
    required this.onEditBirth,
    required this.onSelectDay,
  });

  final int displayDay;
  final int todayDay;
  final String ageLabel;
  final VoidCallback onEditBirth;
  final ValueChanged<int> onSelectDay;

  @override
  Widget build(BuildContext context) {
    const dayStripTop = 8.0;
    const dayStripBand = 52.0;
    final maxDay = todayDay < 0 ? 0 : todayDay;

    return Stack(
      children: [
        GestureDetector(
          onHorizontalDragEnd: (details) {
            final v = details.primaryVelocity ?? 0;
            if (v < -200) {
              onSelectDay((displayDay + 1).clamp(0, maxDay));
            } else if (v > 200) {
              onSelectDay((displayDay - 1).clamp(0, maxDay));
            }
          },
          // Weeks/days label opens birth calendar — not My Baby.
          child: PregnantFetusView(
            gestationalDay: 0,
            imageAsset: 'assets/images/new_mother_home_hero_mama.png',
            labelOverride: ageLabel,
            height: 390,
            topContentInset: dayStripTop + dayStripBand,
            bottomContentInset: 8,
            showLabel: true,
            showBlurb: false,
            borderRadius: BorderRadius.zero,
            onInfoTap: onEditBirth,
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
            minDay: 0,
            maxDay: maxDay,
            onSelect: onSelectDay,
          ),
        ),
      ],
    );
  }
}

class _PinnedMomAppBar extends StatelessWidget {
  const _PinnedMomAppBar({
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
      color: _MomPeach.bgTop,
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
                    color: _MomPeach.ink,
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
                      color: _MomPeach.inkSoft,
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
                foregroundColor: _MomPeach.magenta,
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
            child: _MomGlassButton(
              icon: Icons.notifications_none_rounded,
              onTap: onNotifications,
              badge: notifCount > 0
                  ? (notifCount > 9 ? '9+' : '$notifCount')
                  : null,
              solid: t > 0.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _MomGlassButton extends StatelessWidget {
  const _MomGlassButton({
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
          shadowColor: _MomPeach.coral.withValues(alpha: 0.25),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 40,
              height: 40,
              child: Icon(icon, size: 20, color: _MomPeach.inkSoft),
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


class _LocalOffersSupportCard extends StatelessWidget {
  const _LocalOffersSupportCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFFF5F8),
                Color(0xFFFFE8F0),
                Color(0xFFF8E4EC),
              ],
            ),
            border: Border.all(
              color: AppColors.magenta.withValues(alpha: 0.22),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.magenta.withValues(alpha: 0.10),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.magentaBright,
                        AppColors.magenta,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.magenta.withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.volunteer_activism_rounded,
                    color: AppColors.white,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Local Offers & Support',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Free items, discounts & meal help from nearby stores and community',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppColors.white.withValues(alpha: 0.9),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.ringPink),
                  ),
                  child: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: AppColors.magenta,
                    size: 14,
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

class _QuickActionsCard extends StatelessWidget {
  const _QuickActionsCard({
    required this.onBabyCare,
    required this.onMilestones,
    required this.onRecovery,
    required this.onFeeding,
  });

  final VoidCallback onBabyCare;
  final VoidCallback onMilestones;
  final VoidCallback onRecovery;
  final VoidCallback onFeeding;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _MergedQuickAction(
            label: 'Baby Care',
            icon: Icons.child_care_rounded,
            tint: const Color(0xFFFFD9C8),
            accent: const Color(0xFFE07A4A),
            onTap: onBabyCare,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MergedQuickAction(
            label: 'Milestones',
            icon: Icons.bar_chart_rounded,
            tint: const Color(0xFFE8C8F2),
            accent: const Color(0xFF8B4F9A),
            onTap: onMilestones,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MergedQuickAction(
            label: 'Recovery',
            icon: Icons.favorite_rounded,
            tint: const Color(0xFFFFC2D9),
            accent: AppColors.magenta,
            onTap: onRecovery,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MergedQuickAction(
            label: 'Feeding',
            icon: Icons.local_drink_rounded,
            tint: const Color(0xFFB8E8E4),
            accent: const Color(0xFF2F8F8A),
            onTap: onFeeding,
          ),
        ),
      ],
    );
  }
}

/// Same style as pregnancy Plan / Diet / Remind / Symptoms circles.
class _MergedQuickAction extends StatelessWidget {
  const _MergedQuickAction({
    required this.label,
    required this.icon,
    required this.tint,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color tint;
  final Color accent;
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
                  border: Border.all(color: accent, width: 2.2),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Icon(icon, color: accent, size: 26),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.title,
    this.action,
    this.onAction,
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;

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
              color: AppColors.textDark,
            ),
          ),
        ),
        if (action != null && onAction != null)
          GestureDetector(
            onTap: onAction,
            child: Text(
              action!,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.magenta,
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
    required this.status,
    required this.progress,
    required this.onTap,
    required this.onToggle,
  });

  final _DailyTask task;
  final String status;
  final double progress;
  final VoidCallback onTap;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final accent = task.iconColor;
    final cardTint = Color.alphaBlend(
      accent.withValues(alpha: 0.12),
      const Color(0xFFFFF8FB),
    );
    return Material(
      color: cardTint,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 168,
          padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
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
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.white,
                        Colors.white.withValues(alpha: 0.55),
                        Colors.transparent,
                      ],
                      stops: const [0.0, 0.55, 1.0],
                    ),
                  ),
                  child: Icon(task.icon, size: 28, color: accent),
                ),
                const SizedBox(height: 10),
                Text(
                  task.title,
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
                    task.done || progress >= 1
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

class _WaterCard extends StatelessWidget {
  const _WaterCard({
    required this.glasses,
    required this.goal,
    required this.onAdd,
    required this.onOpen,
  });

  final int glasses;
  final int goal;
  final VoidCallback onAdd;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    const accent = AppColors.iconBlue;
    final tint = Color.alphaBlend(
      accent.withValues(alpha: 0.28),
      AppColors.white,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: tint,
        border: Border.all(color: accent.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.16),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onOpen,
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: accent.withValues(alpha: 0.4),
                    ),
                  ),
                  child: const Icon(
                    Icons.water_drop_rounded,
                    color: accent,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Water Intake',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$glasses / $goal Glasses',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          const SizedBox(height: 8),
          // One row only so height matches the medicine card.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(goal.clamp(1, 8), (i) {
              final filled = i < glasses;
              return Icon(
                Icons.local_drink_outlined,
                size: 13,
                color: filled ? accent : AppColors.textMuted,
              );
            }),
          ),
          const Spacer(),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 36,
            child: FilledButton(
              onPressed: onAdd,
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: AppColors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                '+ Add Water',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MedicineCard extends StatelessWidget {
  const _MedicineCard({
    required this.taken,
    required this.total,
    required this.nextLabel,
    required this.allDone,
    required this.onMark,
    required this.onOpen,
  });

  final int taken;
  final int total;
  final String nextLabel;
  final bool allDone;
  final VoidCallback onMark;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    const accent = AppColors.iconHealth;
    final tint = Color.alphaBlend(
      accent.withValues(alpha: 0.28),
      AppColors.white,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: tint,
        border: Border.all(color: accent.withValues(alpha: 0.45)),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.16),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: onOpen,
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: accent.withValues(alpha: 0.4),
                    ),
                  ),
                  child: const Icon(
                    Icons.medication_rounded,
                    color: accent,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Medicine / Tablet',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$taken / $total Completed',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            allDone ? 'All done for today' : nextLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
          ),
          const Spacer(),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 36,
            child: FilledButton(
              onPressed: onMark,
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: AppColors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                allDone ? 'Taken ✓' : '+ Mark as Taken',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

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
