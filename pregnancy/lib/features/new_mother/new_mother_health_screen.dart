import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../bride/bride_sleep_tracker_screen.dart';
import 'new_mother_daily_checkin_screen.dart';
import '../pregnant/pregnant_water_tracker_screen.dart';
import 'new_mother_baby_sleep_tracker_screen.dart';
import 'new_mother_diaper_tracker_screen.dart';
import 'new_mother_feeding_tracker_screen.dart';
import 'new_mother_growth_tracker_screen.dart';
import 'new_mother_postpartum_checkup_screen.dart';

enum NewMotherHealthTab { mother, baby }

/// Mother & Baby health overview — Firebase-backed metrics + delivery date.
class NewMotherHealthScreen extends StatefulWidget {
  const NewMotherHealthScreen({
    super.key,
    this.userName = 'Ayesha',
    this.babyName = 'Baby',
    this.initialTab = NewMotherHealthTab.mother,
    this.daysPostpartum = 18,
    this.onDeliveryDateChanged,
  });

  final String userName;
  final String babyName;
  final NewMotherHealthTab initialTab;
  final int daysPostpartum;
  final void Function(int daysPostpartum, DateTime deliveryDate)?
      onDeliveryDateChanged;

  @override
  State<NewMotherHealthScreen> createState() => _NewMotherHealthScreenState();
}

class _NewMotherHealthScreenState extends State<NewMotherHealthScreen>
    with WidgetsBindingObserver {
  static const _journeyId = 'new_mother';

  late NewMotherHealthTab _tab = widget.initialTab;
  late int _daysPostpartum = widget.daysPostpartum;
  late String _babyName = widget.babyName;
  DateTime? _deliveryDate;
  bool _loading = true;
  bool _savingDate = false;

  int _waterGlasses = 0;
  int _waterGoal = 8;
  Map<String, bool> _tasks = {};
  double _sleepHours = 0;
  bool _hasSleepLog = false;
  double? _babyWeightKg;
  double? _babyHeightCm;
  String _feedingType = '';

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    UserPreferences.instance.setJourneyId(_journeyId);
    _deliveryDate =
        DateTime.now().subtract(Duration(days: widget.daysPostpartum));
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final repo = UserRepository.instance;
    try {
      final results = await Future.wait([
        repo.getDailyTaskCompletion(journeyId: _journeyId),
        repo.getWaterSettings(journeyId: _journeyId),
        repo.getWaterIntake(journeyId: _journeyId),
        repo.getSleepLog(journeyId: _journeyId),
        repo.hydrateLocalFromJourney(_journeyId),
      ]);

      final tasks = results[0] as Map<String, bool>;
      final waterSettings = results[1] as Map<String, dynamic>;
      final waterIntake = results[2] as Map<String, dynamic>;
      final sleepLog = results[3] as Map<String, dynamic>?;
      final journey = results[4] as Map<String, dynamic>?;

      final goalRaw = waterSettings['goalGlasses'];
      final goal =
          goalRaw is num ? goalRaw.round().clamp(4, 20) : 8;
      final glasses =
          ((waterIntake['glasses'] as num?)?.toInt() ?? 0).clamp(0, 30);

      var sleepHours = 0.0;
      var hasSleep = false;
      if (sleepLog != null) {
        final mins = (sleepLog['durationMinutes'] as num?)?.toInt() ?? 0;
        if (mins > 0) {
          sleepHours = mins / 60.0;
          hasSleep = true;
        }
      }

      var days = _daysPostpartum;
      var babyName = _babyName;
      DateTime? delivery = _deliveryDate;
      double? weight;
      double? height;
      var feeding = _feedingType;

      if (journey != null) {
        final personalize = journey['personalize'];
        if (personalize is Map) {
          final map = Map<String, dynamic>.from(personalize);
          final bn = map['babyName']?.toString().trim();
          if (bn != null && bn.isNotEmpty) babyName = bn;
          final w = map['babyWeightKg'];
          if (w is num) weight = w.toDouble();
          final h = map['babyHeightCm'];
          if (h is num) height = h.toDouble();
          final f = map['feedingType']?.toString().trim();
          if (f != null && f.isNotEmpty) feeding = f;
          final pd = _readDate(map['deliveryDate']);
          if (pd != null) {
            delivery = pd;
            days = _daysSince(pd);
          }
        }

        final dates = journey['dates'];
        if (dates is Map) {
          final dd = _readDate(dates['deliveryDate']);
          if (dd != null) {
            delivery = dd;
            days = _daysSince(dd);
          }
        }

        final jDays = journey['daysPostpartum'];
        if (jDays is num && jDays >= 0 && delivery == null) {
          days = jDays.round();
        }
        final jBaby = journey['babyName']?.toString().trim();
        if (jBaby != null && jBaby.isNotEmpty) babyName = jBaby;
      }

      if (!mounted) return;
      setState(() {
        _tasks = tasks;
        _waterGoal = goal;
        _waterGlasses = glasses;
        _sleepHours = sleepHours;
        _hasSleepLog = hasSleep;
        _daysPostpartum = days;
        _deliveryDate = delivery;
        _babyName = babyName;
        _babyWeightKg = weight;
        _babyHeightCm = height;
        _feedingType = feeding;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  DateTime? _readDate(dynamic raw) {
    if (raw is Timestamp) return raw.toDate();
    if (raw is DateTime) return raw;
    if (raw is String) return DateTime.tryParse(raw);
    return null;
  }

  int _daysSince(DateTime date) {
    final today = DateTime.now();
    final a = DateTime(today.year, today.month, today.day);
    final b = DateTime(date.year, date.month, date.day);
    return a.difference(b).inDays.clamp(0, 9999);
  }

  Future<void> _pickDeliveryDate() async {
    final initial = _deliveryDate ??
        DateTime.now().subtract(Duration(days: _daysPostpartum));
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

    setState(() => _savingDate = true);
    final days = _daysSince(picked);
    try {
      await UserRepository.instance.saveJourneyDates(
        journeyId: _journeyId,
        deliveryDate: picked,
      );
      await UserRepository.instance.savePersonalize(
        journeyId: _journeyId,
        daysPostpartum: days,
        babyName: _babyName,
        personalize: {
          'deliveryDate': Timestamp.fromDate(picked),
          'daysPostpartum': days,
        },
      );
      if (!mounted) return;
      setState(() {
        _deliveryDate = picked;
        _daysPostpartum = days;
        _savingDate = false;
      });
      await NewMotherCheckupDeliverySync.realignToDelivery(picked);
      widget.onDeliveryDateChanged?.call(days, picked);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Saved — Day $days postpartum',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _savingDate = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save date. Try again.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => page),
    );
    if (mounted) await _load();
  }

  double get _motherScore {
    const tracked = ['water', 'meds', 'meals', 'feed', 'walk', 'pelvic', 'mood'];
    var done = 0;
    for (final id in tracked) {
      if (_tasks[id] == true) done++;
    }
    final taskRatio = done / tracked.length;
    final waterRatio = (_waterGlasses / _waterGoal).clamp(0.0, 1.0);
    final sleepRatio = _hasSleepLog
        ? (_sleepHours / 8.0).clamp(0.0, 1.0)
        : 0.35;
    final recoveryRatio = (_daysPostpartum / 84.0).clamp(0.0, 1.0);
    return (taskRatio * 0.35 +
            waterRatio * 0.25 +
            sleepRatio * 0.25 +
            recoveryRatio * 0.15)
        .clamp(0.0, 1.0);
  }

  String get _motherScoreLabel {
    final p = _motherScore;
    if (p >= 0.8) return 'Great Progress';
    if (p >= 0.55) return 'Good Progress';
    if (p >= 0.3) return 'Keep Going';
    return 'Start Today';
  }

  double get _babyScore {
    var score = 0.35;
    if (_tasks['feed'] == true) score += 0.25;
    if (_babyWeightKg != null) score += 0.2;
    if (_babyHeightCm != null) score += 0.1;
    if (_feedingType.isNotEmpty) score += 0.1;
    return score.clamp(0.0, 1.0);
  }

  String get _babyScoreLabel {
    final p = _babyScore;
    if (p >= 0.8) return 'Great';
    if (p >= 0.55) return 'On Track';
    return 'Getting Started';
  }

  String get _energyValue {
    if (!_hasSleepLog && _waterGlasses == 0) return 'Tap to log';
    final sleepOk = _hasSleepLog && _sleepHours >= 6;
    final waterOk = _waterGlasses >= (_waterGoal * 0.5);
    if (sleepOk && waterOk) return 'Good';
    if (sleepOk || waterOk) return 'Fair';
    return 'Low';
  }

  String get _sleepValue {
    if (!_hasSleepLog) return 'Tap to log';
    final h = _sleepHours.floor();
    final m = ((_sleepHours - h) * 60).round();
    if (m == 0) return '$h hrs';
    return '${h}h ${m}m';
  }

  String get _moodValue =>
      _tasks['mood'] == true ? 'Logged' : 'Check in';

  String get _waterValue => '$_waterGlasses of $_waterGoal glasses';

  String get _feedingValue {
    if (_tasks['feed'] == true) return 'On Track';
    if (_feedingType.isNotEmpty) return _feedingType;
    return 'Tap to log';
  }

  String get _growthValue {
    if (_babyWeightKg != null) {
      return '${_babyWeightKg!.toStringAsFixed(2)} kg';
    }
    return 'Tap to log';
  }

  String get _tipText {
    final week = ((_daysPostpartum - 1) ~/ 7) + 1;
    if (week <= 2) {
      return 'Rest when your baby sleeps. Early recovery needs quiet moments.';
    }
    if (week <= 6) {
      return 'Stay hydrated and eat protein-rich meals to support healing and milk supply.';
    }
    if (week <= 12) {
      return 'Gentle walks and pelvic floor work help rebuild strength — go at your pace.';
    }
    return 'You’re past the early weeks — keep logging feeds and checkups for peace of mind.';
  }

  String _formatDate(DateTime d) {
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
    return '${months[d.month - 1]} ${d.day}, ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final firstName = widget.userName.split(' ').first;

    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$_greeting, $firstName',
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _deliveryDate == null
                                  ? 'Tap calendar to set delivery date'
                                  : 'New mother since ${_formatDate(_deliveryDate!)} · Day $_daysPostpartum',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_savingDate)
                        const Padding(
                          padding: EdgeInsets.all(12),
                          child: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              color: AppColors.magenta,
                            ),
                          ),
                        )
                      else
                        IconButton(
                          tooltip: 'Date you became a new mother',
                          onPressed: _pickDeliveryDate,
                          icon: const Icon(Icons.edit_calendar_outlined, size: 24),
                          color: AppColors.textDark,
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _MotherBabyToggle(
                    selected: _tab,
                    onChanged: (tab) => setState(() => _tab = tab),
                  ),
                  const SizedBox(height: 16),
                  if (_tab == NewMotherHealthTab.mother) ...[
                    _MotherHealthCard(
                      score: _motherScore,
                      scoreLabel: _motherScoreLabel,
                      energy: _energyValue,
                      sleep: _sleepValue,
                      mood: _moodValue,
                      water: _waterValue,
                      onOpen: _open,
                    ),
                    const SizedBox(height: 14),
                    _BabyHealthCard(
                      babyName: _babyName,
                      score: _babyScore,
                      scoreLabel: _babyScoreLabel,
                      feeding: _feedingValue,
                      growth: _growthValue,
                      onOpen: _open,
                    ),
                  ] else ...[
                    _BabyHealthCard(
                      babyName: _babyName,
                      score: _babyScore,
                      scoreLabel: _babyScoreLabel,
                      feeding: _feedingValue,
                      growth: _growthValue,
                      onOpen: _open,
                    ),
                    const SizedBox(height: 14),
                    _MotherHealthCard(
                      score: _motherScore,
                      scoreLabel: _motherScoreLabel,
                      energy: _energyValue,
                      sleep: _sleepValue,
                      mood: _moodValue,
                      water: _waterValue,
                      onOpen: _open,
                    ),
                  ],
                  const SizedBox(height: 14),
                  _TipOfTheDayCard(tip: _tipText),
                ],
              ),
      ),
    );
  }
}

class _MotherBabyToggle extends StatelessWidget {
  const _MotherBabyToggle({
    required this.selected,
    required this.onChanged,
  });

  final NewMotherHealthTab selected;
  final ValueChanged<NewMotherHealthTab> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEDE4F2),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ToggleChip(
              label: 'Mother',
              selected: selected == NewMotherHealthTab.mother,
              selectedColor: AppColors.magenta,
              onTap: () => onChanged(NewMotherHealthTab.mother),
            ),
          ),
          Expanded(
            child: _ToggleChip(
              label: 'Baby',
              selected: selected == NewMotherHealthTab.baby,
              selectedColor: AppColors.iconBaby,
              onTap: () => onChanged(NewMotherHealthTab.baby),
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleChip extends StatelessWidget {
  const _ToggleChip({
    required this.label,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? selectedColor : Colors.transparent,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: selected ? AppColors.white : AppColors.iconBaby,
            ),
          ),
        ),
      ),
    );
  }
}

class _MotherHealthCard extends StatelessWidget {
  const _MotherHealthCard({
    required this.score,
    required this.scoreLabel,
    required this.energy,
    required this.sleep,
    required this.mood,
    required this.water,
    required this.onOpen,
  });

  final double score;
  final String scoreLabel;
  final String energy;
  final String sleep;
  final String mood;
  final String water;
  final Future<void> Function(Widget page) onOpen;

  @override
  Widget build(BuildContext context) {
    final metrics = [
      (Icons.eco_rounded, 'Energy Level', energy, AppColors.iconHealth),
      (Icons.nightlight_round, 'Sleep Quality', sleep, AppColors.iconBaby),
      (
        Icons.sentiment_satisfied_alt_rounded,
        'Mood',
        mood,
        AppColors.magenta,
      ),
      (
        Icons.water_drop_rounded,
        'Water Intake',
        water,
        AppColors.iconFamily,
      ),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 12, 10),
      decoration: BoxDecoration(
        color: AppColors.blush,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.mistPink, width: 1.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Mother Health',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.magenta,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 72,
                height: 72,
                child: CustomPaint(
                  painter: _ScoreRingPainter(
                    progress: score,
                    trackColor: AppColors.ringPink,
                    progressColor: AppColors.magenta,
                  ),
                  child: Center(
                    child: Text(
                      '${(score * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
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
                    const Text(
                      'Recovery Score',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      scoreLabel,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.iconHealth,
                      ),
                    ),
                  ],
                ),
              ),
              Image.asset(
                'assets/images/new_mother_health_mother.png',
                width: 88,
                height: 100,
                fit: BoxFit.contain,
                errorBuilder: (_, error, stack) => const Icon(
                  Icons.favorite_rounded,
                  size: 56,
                  color: AppColors.magenta,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < metrics.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                color: AppColors.mistPink.withValues(alpha: 0.85),
              ),
            _MetricRow(
              icon: metrics[i].$1,
              label: metrics[i].$2,
              value: metrics[i].$3,
              iconColor: metrics[i].$4,
              onTap: () {
                final label = metrics[i].$2;
                Widget? page;
                if (label == 'Water Intake') {
                  page = const PregnantWaterTrackerScreen(
                    journeyId: 'new_mother',
                  );
                } else if (label == 'Sleep Quality' ||
                    label == 'Energy Level') {
                  page = const BrideSleepTrackerScreen(
                    journeyId: 'new_mother',
                  );
                } else if (label == 'Mood') {
                  page = const NewMotherDailyCheckinScreen();
                }
                if (page != null) onOpen(page);
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _BabyHealthCard extends StatelessWidget {
  const _BabyHealthCard({
    required this.babyName,
    required this.score,
    required this.scoreLabel,
    required this.feeding,
    required this.growth,
    required this.onOpen,
  });

  final String babyName;
  final double score;
  final String scoreLabel;
  final String feeding;
  final String growth;
  final Future<void> Function(Widget page) onOpen;

  static const _lavender = Color(0xFFEDE8F5);
  static const _lavenderBorder = Color(0xFFD8CFE8);
  static const _purple = Color(0xFF8B6BB8);

  @override
  Widget build(BuildContext context) {
    final metrics = [
      (Icons.local_drink_rounded, 'Feeding', feeding, _purple),
      (Icons.nightlight_round, 'Sleep', 'Tap to log', AppColors.iconBaby),
      (
        Icons.baby_changing_station_rounded,
        'Diaper',
        'Tap to log',
        AppColors.iconBlue,
      ),
      (Icons.show_chart_rounded, 'Growth', growth, AppColors.iconHealth),
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 12, 10),
      decoration: BoxDecoration(
        color: _lavender,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _lavenderBorder, width: 1.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            babyName.trim().isEmpty ? 'Baby Health' : '$babyName’s Health',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: _purple,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 72,
                height: 72,
                child: CustomPaint(
                  painter: _ScoreRingPainter(
                    progress: score,
                    trackColor: const Color(0xFFD9CDEA),
                    progressColor: _purple,
                  ),
                  child: Center(
                    child: Text(
                      '${(score * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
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
                    const Text(
                      'Health Score',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      scoreLabel,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.iconHealth,
                      ),
                    ),
                  ],
                ),
              ),
              Image.asset(
                'assets/images/new_mother_health_baby.png',
                width: 88,
                height: 100,
                fit: BoxFit.contain,
                errorBuilder: (_, error, stack) => const Icon(
                  Icons.child_care_rounded,
                  size: 56,
                  color: _purple,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < metrics.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                color: _lavenderBorder.withValues(alpha: 0.9),
              ),
            _MetricRow(
              icon: metrics[i].$1,
              label: metrics[i].$2,
              value: metrics[i].$3,
              iconColor: metrics[i].$4,
              onTap: () {
                final label = metrics[i].$2;
                final Widget page;
                switch (label) {
                  case 'Feeding':
                    page = const NewMotherFeedingTrackerScreen();
                  case 'Sleep':
                    page = NewMotherBabySleepTrackerScreen(babyName: babyName);
                  case 'Diaper':
                    page = const NewMotherDiaperTrackerScreen();
                  default:
                    page = NewMotherGrowthTrackerScreen(babyName: babyName);
                }
                onOpen(page);
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.iconColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: AppColors.skipGrey,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TipOfTheDayCard extends StatelessWidget {
  const _TipOfTheDayCard({required this.tip});

  final String tip;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: AppColors.softPink,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.magenta, width: 1.4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.lightbulb_outline_rounded,
            color: AppColors.magenta,
            size: 26,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Tip of the Day',
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.magenta,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  tip,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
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

class _ScoreRingPainter extends CustomPainter {
  const _ScoreRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 8.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.shortestSide - stroke) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * 3.141592653589793, false, track);

    final fill = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      rect,
      -1.5707963267948966,
      2 * 3.141592653589793 * progress.clamp(0.0, 1.0),
      false,
      fill,
    );
  }

  @override
  bool shouldRepaint(covariant _ScoreRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}
