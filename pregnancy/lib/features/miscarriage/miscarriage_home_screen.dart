import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../new_mother/new_mother_journal_screen.dart';
import '../pregnant/pregnant_medicine_reminder_screen.dart';
import '../pregnant/pregnant_notifications_screen.dart';
import '../pregnant/pregnant_reminders_screen.dart';
import '../pregnant/pregnant_water_tracker_screen.dart';
import 'miscarriage_checkup_screen.dart';
import 'miscarriage_daily_checkin_screen.dart';
import 'miscarriage_emergency_signs_screen.dart';
import 'miscarriage_mental_wellbeing_screen.dart';
import 'miscarriage_nutrition_guide_screen.dart';
import 'miscarriage_plan_screen.dart';
import 'miscarriage_recovery_workout_screen.dart';

class _DailyTask {
  _DailyTask({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    this.waterGlasses,
  });

  final String id;
  final String title;
  String subtitle;
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  bool done = false;
  int? waterGlasses;
  int maxGlasses = 8;
}

class _SmartTipData {
  const _SmartTipData({
    required this.title,
    required this.body,
    this.onAction,
  });

  final String title;
  final String body;
  final VoidCallback? onAction;
}

class _MoodOption {
  const _MoodOption(this.label, this.emoji);

  final String label;
  final String emoji;
}

/// Miscarriage support home — pink layout matching New Mother home.
class MiscarriageHomeScreen extends StatefulWidget {
  const MiscarriageHomeScreen({
    super.key,
    required this.userName,
    this.daysSinceLoss = 18,
    this.onSelectTab,
    this.onLossDateChanged,
  });

  final String userName;
  final int daysSinceLoss;
  final ValueChanged<int>? onSelectTab;
  final void Function(int daysSinceLoss, DateTime lossDate)? onLossDateChanged;

  @override
  State<MiscarriageHomeScreen> createState() => _MiscarriageHomeScreenState();
}

class _MiscarriageHomeScreenState extends State<MiscarriageHomeScreen>
    with WidgetsBindingObserver {
  static const _journeyId = 'miscarriage_support';

  final _scrollController = ScrollController();
  final _tipController = PageController();
  int _tipPage = 0;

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
      title: 'Take Medicines',
      subtitle: 'As prescribed',
      icon: Icons.medication_rounded,
      iconBg: AppColors.white,
      iconColor: AppColors.iconHealth,
    ),
    _DailyTask(
      id: 'meals',
      title: 'Eat Nutritious Meals',
      subtitle: 'Support healing',
      icon: Icons.restaurant_rounded,
      iconBg: AppColors.white,
      iconColor: AppColors.iconMedicine,
    ),
    _DailyTask(
      id: 'rest',
      title: 'Rest & Relax',
      subtitle: 'Take short breaks',
      icon: Icons.self_improvement_rounded,
      iconBg: AppColors.white,
      iconColor: AppColors.iconFamily,
    ),
    _DailyTask(
      id: 'walk',
      title: 'Light Walk',
      subtitle: 'Gentle outdoor walk',
      icon: Icons.directions_walk_rounded,
      iconBg: AppColors.white,
      iconColor: AppColors.iconCalendar,
    ),
    _DailyTask(
      id: 'journal',
      title: 'Journaling',
      subtitle: 'Write your feelings',
      icon: Icons.menu_book_rounded,
      iconBg: AppColors.white,
      iconColor: AppColors.iconBaby,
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

  bool _loadInFlight = false;
  String _loadedDateKey = '';
  int _waterGoal = 8;
  DateTime? _appointmentAt;
  String _checkupTitle = '';
  bool _hasAppointment = false;
  int? _moodIndex;
  bool _hasMoodCheckinToday = false;
  int _unreadNotifCount = 0;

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

  static const _moodOptions = [
    _MoodOption('Great', '😄'),
    _MoodOption('Good', '🙂'),
    _MoodOption('Okay', '😐'),
    _MoodOption('Sad', '☹️'),
    _MoodOption('Very Sad', '😢'),
  ];

  static final _moods = [for (final m in _moodOptions) m.emoji];

  String get _name {
    final n = widget.userName.trim();
    return n.isEmpty ? 'Friend' : n.split(' ').first;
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

  DateTime get _lossDate {
    final raw =
        DateTime.now().subtract(Duration(days: widget.daysSinceLoss.clamp(0, 9999)));
    return DateTime(raw.year, raw.month, raw.day);
  }

  String get _lossDateLabel {
    final d = _lossDate;
    return '${d.day} ${_months[d.month - 1]} ${d.year}';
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
    _tipController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _ensureTodayData();
  }

  @override
  void didUpdateWidget(covariant MiscarriageHomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.daysSinceLoss != widget.daysSinceLoss) {
      _loadHomeData();
      return;
    }
    if (oldWidget.userName != widget.userName) {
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
      repo.syncJourneyNotificationsInbox(journeyId: _journeyId).catchError((_) {});

      // Seed / refresh recommended recovery checkups for the home card.
      try {
        await MiscarriageCheckupLossSync.ensureAndRealign(_lossDate);
      } catch (_) {}

      final results = await Future.wait([
        repo.getDailyTaskCompletion(journeyId: _journeyId, dateKey: todayKey),
        repo.getWaterSettings(journeyId: _journeyId),
        repo.getWaterIntake(journeyId: _journeyId, dateKey: todayKey),
        repo.getProfileToolItems(journeyId: _journeyId, toolType: 'checkups'),
        repo.getUnreadNotificationCount(journeyId: _journeyId),
        repo.getDailyMoodCheckin(journeyId: _journeyId, dateKey: todayKey),
        repo.getMedicineReminders(journeyId: _journeyId),
        repo.getMedicineTaken(journeyId: _journeyId, dateKey: todayKey),
      ]);

      final completed = results[0] as Map<String, bool>;
      final waterSettings = results[1] as Map<String, dynamic>;
      final waterIntake = results[2] as Map<String, dynamic>;
      final checkups = results[3] as List<Map<String, dynamic>>;
      final unread = results[4] as int;
      final moodCheckin = results[5] as Map<String, dynamic>?;
      final medicineRaw = results[6] as List<Map<String, dynamic>>;
      final medicineTaken = results[7] as Map<String, bool>;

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

      Map<String, dynamic>? next;
      final milestones = upcoming
          .where((c) => _isMiscarriageMilestoneId(c['id']?.toString()))
          .toList();
      if (milestones.isNotEmpty) {
        next = milestones.first;
      } else if (upcoming.isNotEmpty) {
        next = upcoming.first;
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
          final offset = MiscarriageCheckupLossSync.milestoneOffsets[id];
          if (offset != null && next['isCustom'] != true) {
            final day = _lossDate.add(Duration(days: offset));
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
            if (medicines.isNotEmpty) {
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
      });
      ReminderNotificationService.instance
          .syncFromRepository(journeyId: _journeyId)
          .catchError((_) => 0);
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadedDateKey = todayKey);
    } finally {
      _loadInFlight = false;
    }
  }

  static bool _isMiscarriageMilestoneId(String? id) {
    return MiscarriageCheckupLossSync.milestoneOffsets.containsKey(id);
  }

  static String _friendlyCheckupTitle(Map<String, dynamic> item) {
    final id = item['id']?.toString() ?? '';
    final byId = MiscarriageCheckupLossSync.milestoneTitles[id];
    if (byId != null) return byId;
    final raw = (item['title']?.toString() ?? '').trim();
    if (raw.isEmpty) return 'Follow-up Checkup';
    return raw;
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PregnantNotificationsScreen(
          journeyId: _journeyId,
          daysSinceLoss: widget.daysSinceLoss,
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

  Future<void> _openPlan() => _open(
        MiscarriagePlanScreen(
          showBack: true,
          daysSinceLoss: widget.daysSinceLoss,
        ),
      );

  Future<void> _openCheckup() async {
    await _open(
      MiscarriageCheckupScreen(daysSinceLoss: widget.daysSinceLoss),
    );
  }

  void _openTask(String id) {
    switch (id) {
      case 'water':
        _open(const PregnantWaterTrackerScreen(journeyId: _journeyId));
      case 'meds':
        _open(const PregnantMedicineReminderScreen(journeyId: _journeyId));
      case 'meals':
        _open(const MiscarriageNutritionGuideScreen());
      case 'rest':
      case 'walk':
        _open(MiscarriageRecoveryWorkoutScreen(
          daysSinceLoss: widget.daysSinceLoss,
        ));
      case 'journal':
        _open(const NewMotherJournalScreen(journeyId: _journeyId));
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
    }
  }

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
      'id': 'ms_iron_tablet',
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

  Future<void> _pickMood(int index) async {
    if (_hasMoodCheckinToday) return;
    setState(() => _moodIndex = index);
  }

  Future<void> _saveMoodCheckIn() async {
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
    final index = _moodIndex;
    if (index == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pick how you feel first'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final mood = _moodOptions[index];
    try {
      final existing = await UserRepository.instance.getDailyMoodCheckin(
        journeyId: _journeyId,
      );
      await UserRepository.instance.saveDailyMoodCheckin(
        journeyId: _journeyId,
        entry: {
          'moodIndex': index,
          'moodLabel': mood.label,
          'pain': existing?['pain'] ?? 2,
          'energy': existing?['energy'] ?? 3,
          'sleepIndex': existing?['sleepIndex'] ?? 2,
          'sleepLabel': existing?['sleepLabel'] ?? 'Okay',
          'note': existing?['note'] ?? '',
          if (existing?['createdAtMs'] != null)
            'createdAtMs': existing!['createdAtMs'],
        },
      );
      final moodTask = _tasks.firstWhere((t) => t.id == 'mood');
      setState(() {
        _moodIndex = index;
        _hasMoodCheckinToday = true;
        moodTask.done = true;
      });
      await _persistTask(moodTask);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Checked in · ${mood.label}'),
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

  Future<void> _openFullCheckIn() async {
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
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const MiscarriageDailyCheckinScreen(),
      ),
    );
    if (!mounted || saved != true) return;
    final index = (_moodIndex ?? 2).clamp(0, 4);
    final mood = _moodOptions[index];
    try {
      await UserRepository.instance.saveDailyMoodCheckin(
        journeyId: _journeyId,
        entry: {
          'moodIndex': index,
          'moodLabel': mood.label,
          'pain': 2,
          'energy': 3,
          'sleepIndex': 2,
          'sleepLabel': 'Okay',
          'note': '',
        },
      );
    } catch (_) {}
    final moodTask = _tasks.firstWhere((t) => t.id == 'mood');
    setState(() {
      _moodIndex = index;
      _hasMoodCheckinToday = true;
      moodTask.done = true;
    });
    await _persistTask(moodTask);
  }

  Future<void> _pickLossDate() async {
    final initial = _lossDate;
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(now) ? now : initial,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      helpText: 'Date of miscarriage',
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
        miscarriageDate: picked,
      );
      await UserRepository.instance.savePersonalize(
        journeyId: _journeyId,
        personalize: {
          'miscarriageDate': Timestamp.fromDate(picked),
          'daysSinceLoss': days,
        },
      );
      await MiscarriageCheckupLossSync.realignToLossDate(
        DateTime(picked.year, picked.month, picked.day),
      );
      widget.onLossDateChanged?.call(days, picked);
      if (mounted) await _loadHomeData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved — Day $days of healing'),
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

  List<_SmartTipData> get _tips {
    return [
      _SmartTipData(
        title: 'Daily Tip',
        body: 'Healing is not linear. Rest is productive today.',
        onAction: () => _open(const MiscarriageMentalWellbeingScreen()),
      ),
      if (_waterGlasses < (_waterGoal * 0.5).ceil())
        _SmartTipData(
          title: 'Hydration check',
          body:
              'You are at $_waterGlasses of $_waterGoal glasses. Small sips support recovery.',
          onAction: _addWaterGlass,
        ),
      _SmartTipData(
        title: 'Be gentle',
        body:
            'You are allowed to feel everything. Asking for support is strength.',
        onAction: () => _open(const MiscarriageMentalWellbeingScreen()),
      ),
      _SmartTipData(
        title: 'Nourish gently',
        body: 'Warm, iron-rich meals can help your body rebuild energy.',
        onAction: () => _open(const MiscarriageNutritionGuideScreen()),
      ),
    ];
  }

  String _taskStatus(_DailyTask t) {
    if (t.id == 'water') return '$_waterGlasses / $_waterGoal Glasses';
    if (t.id == 'meds') {
      final total = _medicineTotal == 0 ? 1 : _medicineTotal;
      return '$_medicineTaken / $total Completed';
    }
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
    return t.done ? 1 : 0;
  }

  @override
  Widget build(BuildContext context) {
    final tips = _tips;

    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: _HomeHeader(
                name: _name,
                notifCount: _unreadNotifCount,
                onNotifications: _openNotifications,
              ),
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
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                  children: [
                    _HealingHeroCard(
                      dateLabel: _lossDateLabel,
                      daysSinceLoss: widget.daysSinceLoss,
                      onEdit: _pickLossDate,
                    ),
                    const SizedBox(height: 14),
                    const _SectionTitle(title: 'Quick Actions'),
                    const SizedBox(height: 10),
                    _QuickActionsCard(
                      onPlan: _openPlan,
                      onNutrition: () =>
                          _open(const MiscarriageNutritionGuideScreen()),
                      onReminders: () => _open(
                        const PregnantRemindersScreen(journeyId: _journeyId),
                      ),
                      onWorkout: () => _open(
                        MiscarriageRecoveryWorkoutScreen(
                          daysSinceLoss: widget.daysSinceLoss,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _DailyTipCard(
                      tips: tips,
                      controller: _tipController,
                      page: _tipPage,
                      onPage: (i) => setState(() => _tipPage = i),
                    ),
                    const SizedBox(height: 14),
                    if (!_hasMoodCheckinToday) ...[
                      _CheckInCard(
                        moods: _moods,
                        selected: _moodIndex,
                        onPick: _pickMood,
                        onCheckIn: _saveMoodCheckIn,
                      ),
                      const SizedBox(height: 18),
                    ],
                    _SectionTitle(
                      title: "Today's Plan",
                      action: 'View All',
                      onAction: _openPlan,
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 158,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _tasks.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(width: 10),
                        itemBuilder: (context, i) {
                          final t = _tasks[i];
                          return _PlanTaskCard(
                            task: t,
                            status: _taskStatus(t),
                            progress: _taskProgress(t),
                            onTap: () => _openTask(t.id),
                            onToggle: () => _toggleTask(t),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),
                    const _SectionTitle(title: 'Daily Care'),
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
                          ? 'Follow-up Checkup'
                          : _checkupTitle,
                      whenLabel: _checkupWhenLabel,
                      hasAppointment: _hasAppointment,
                      onOpen: _openCheckup,
                    ),
                    const SizedBox(height: 14),
                    _EmergencyCard(
                      onTap: () => _open(
                        const MiscarriageEmergencySignsScreen(),
                      ),
                    ),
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

// ─── UI pieces ───────────────────────────────────────────────────────────────

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.name,
    required this.notifCount,
    required this.onNotifications,
  });

  final String name;
  final int notifCount;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    final initial = name.isEmpty ? 'M' : name[0].toUpperCase();
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.magenta,
            border: Border.all(color: AppColors.ringPink, width: 2),
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: const TextStyle(
              color: AppColors.white,
              fontWeight: FontWeight.w800,
              fontSize: 18,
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
                        color: AppColors.textDark,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const TextSpan(
                      text: '🌸',
                      style: TextStyle(fontSize: 15),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'You are healing — and that is progress.',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: AppColors.blush,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onNotifications,
                child: const SizedBox(
                  width: 42,
                  height: 42,
                  child: Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.magenta,
                  ),
                ),
              ),
            ),
            if (notifCount > 0)
              Positioned(
                right: -2,
                top: -2,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.magenta,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    notifCount > 9 ? '9+' : '$notifCount',
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _HealingHeroCard extends StatelessWidget {
  const _HealingHeroCard({
    required this.dateLabel,
    required this.daysSinceLoss,
    required this.onEdit,
  });

  final String dateLabel;
  final int daysSinceLoss;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 10, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: AppColors.magenta,
        boxShadow: [
          BoxShadow(
            color: AppColors.magenta.withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 6),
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
                  'Healing Journey',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        dateLabel,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.white,
                          letterSpacing: -0.4,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Icon(
                      Icons.calendar_month_rounded,
                      color: AppColors.white,
                      size: 22,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Day $daysSinceLoss of healing',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.white.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: onEdit,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: AppColors.white.withValues(alpha: 0.45),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.edit_rounded,
                          size: 14,
                          color: AppColors.white,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Edit Date',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Image.asset(
            'assets/images/miscarriage_home_hero.png',
            height: 118,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Icon(
              Icons.favorite_rounded,
              size: 64,
              color: AppColors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionsCard extends StatelessWidget {
  const _QuickActionsCard({
    required this.onPlan,
    required this.onNutrition,
    required this.onReminders,
    required this.onWorkout,
  });

  final VoidCallback onPlan;
  final VoidCallback onNutrition;
  final VoidCallback onReminders;
  final VoidCallback onWorkout;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _QuickChip(
            label: 'My Plan',
            icon: Icons.calendar_month_rounded,
            color: AppColors.iconCalendar,
            onTap: onPlan,
          ),
        ),
        Expanded(
          child: _QuickChip(
            label: 'Nutrition',
            icon: Icons.restaurant_rounded,
            color: AppColors.iconHealth,
            onTap: onNutrition,
          ),
        ),
        Expanded(
          child: _QuickChip(
            label: 'Reminders',
            icon: Icons.notifications_active_rounded,
            color: AppColors.iconMedicine,
            onTap: onReminders,
          ),
        ),
        Expanded(
          child: _QuickChip(
            label: 'Workout',
            icon: Icons.self_improvement_rounded,
            color: AppColors.iconBaby,
            onTap: onWorkout,
          ),
        ),
      ],
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tint = Color.alphaBlend(
      color.withValues(alpha: 0.22),
      AppColors.white,
    );
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: tint,
                shape: BoxShape.circle,
                border: Border.all(
                  color: color.withValues(alpha: 0.28),
                ),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyTipCard extends StatelessWidget {
  const _DailyTipCard({
    required this.tips,
    required this.controller,
    required this.page,
    required this.onPage,
  });

  final List<_SmartTipData> tips;
  final PageController controller;
  final int page;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: AppColors.blush,
        border: Border.all(color: AppColors.iconFamily.withValues(alpha: 0.28)),
        boxShadow: [
          BoxShadow(
            color: AppColors.iconFamily.withValues(alpha: 0.10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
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
                final tip = tips[i];
                return GestureDetector(
                  onTap: tip.onAction,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Icon(
                                  Icons.lightbulb_rounded,
                                  size: 18,
                                  color: AppColors.iconFamily,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  tip.title,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              tip.body,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.35,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.spa_rounded,
                        size: 48,
                        color: AppColors.iconFamily,
                      ),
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
                  color: active ? AppColors.magenta : AppColors.mistPink,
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

class _CheckInCard extends StatelessWidget {
  const _CheckInCard({
    required this.moods,
    required this.selected,
    required this.onPick,
    required this.onCheckIn,
  });

  final List<String> moods;
  final int? selected;
  final ValueChanged<int> onPick;
  final VoidCallback onCheckIn;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        color: AppColors.blush,
        border: Border.all(color: AppColors.ringPink),
        boxShadow: [
          BoxShadow(
            color: AppColors.magenta.withValues(alpha: 0.10),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Daily Check-in',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'How are you feeling today?',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(moods.length, (i) {
              final on = selected == i;
              return GestureDetector(
                onTap: () => onPick(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: on
                        ? AppColors.magenta.withValues(alpha: 0.18)
                        : AppColors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: on ? AppColors.magenta : AppColors.ringPink,
                      width: on ? 2.2 : 1.2,
                    ),
                  ),
                  child: Text(moods[i], style: const TextStyle(fontSize: 22)),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: FilledButton(
              onPressed: onCheckIn,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.magenta,
                foregroundColor: AppColors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Check-in',
                style: TextStyle(
                  fontSize: 14.5,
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
      accent.withValues(alpha: 0.22),
      AppColors.white,
    );
    return SizedBox(
      width: 118,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: cardTint,
              border: Border.all(color: accent.withValues(alpha: 0.4)),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.14),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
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
                          backgroundColor: accent.withValues(alpha: 0.2),
                          color: accent,
                        ),
                      ),
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: accent.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Icon(task.icon, size: 18, color: accent),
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
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  status,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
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
                    color: task.done ? AppColors.iconHealth : accent,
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
            errorBuilder: (context, error, stackTrace) => Image.asset(
              'assets/images/miscarriage_tool_guidance.png',
              height: 100,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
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

class _EmergencyCard extends StatelessWidget {
  const _EmergencyCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.blush,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.ringPink),
          ),
          child: const Row(
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    color: AppColors.magenta,
                    size: 24,
                  ),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Emergency Signs',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Heavy bleeding, severe pain, fever & more — seek care if needed.',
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
              Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
