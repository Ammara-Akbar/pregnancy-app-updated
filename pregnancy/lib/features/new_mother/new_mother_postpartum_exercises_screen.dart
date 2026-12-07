import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_pp_exercise_details_screen.dart';
import 'new_mother_pp_tips_screen.dart';

class _Goal {
  const _Goal({
    required this.id,
    required this.label,
    required this.blurb,
    required this.icon,
    required this.moveIds,
    this.minDays = 0,
  });

  final String id;
  final String label;
  final String blurb;
  final IconData icon;
  final List<String> moveIds;
  final int minDays;
}

/// Guided postpartum moves by goal — tap for details, Firebase done + reminder.
class NewMotherPostpartumExercisesScreen extends StatefulWidget {
  const NewMotherPostpartumExercisesScreen({
    super.key,
    this.daysPostpartum,
  });

  final int? daysPostpartum;

  @override
  State<NewMotherPostpartumExercisesScreen> createState() =>
      _NewMotherPostpartumExercisesScreenState();
}

class _NewMotherPostpartumExercisesScreenState
    extends State<NewMotherPostpartumExercisesScreen> {
  static const _journeyId = 'new_mother';
  static const _toolType = 'pelvic_floor';
  static const _prefGoalId = 'pref_goal';

  static const _catalog = <PpExerciseItem>[
    PpExerciseItem(
      id: 'pf_breathe',
      title: 'Deep Breathing',
      subtitle: 'Calm your nervous system and soften the pelvic floor.',
      imageAsset: 'assets/images/new_mother_pp_ex1.png',
      durationLabel: '1–2 min',
      intensity: 'Very gentle',
      focus: 'Breath & calm',
      repsLabel: '6–8 breaths',
      steps: [
        'Sit tall or lie on your side with a pillow if needed.',
        'Place one hand on ribs, one on belly.',
        'Inhale softly through the nose — expand ribs sideways.',
        'Exhale slowly and let belly and pelvic floor soften.',
        'Keep jaw and shoulders relaxed the whole time.',
      ],
      benefits: [
        'Helps tension and “holding” after birth',
        'Supports healing without strain',
        'Good first step before any stronger move',
      ],
    ),
    PpExerciseItem(
      id: 'pf_activate',
      title: 'Pelvic Floor Activation',
      subtitle: 'Gentle squeeze-and-release to reconnect after birth.',
      imageAsset: 'assets/images/new_mother_pp_ex2.png',
      durationLabel: '2 min',
      intensity: 'Gentle',
      focus: 'Pelvic floor',
      repsLabel: '8 squeezes',
      steps: [
        'Sit or lie comfortably with knees soft.',
        'Imagine gently stopping pee or holding gas — light only.',
        'Hold 3–5 seconds while breathing normally.',
        'Fully let go for 5–8 seconds (release matters).',
        'Repeat 8 times. Don’t squeeze bum or hold breath.',
      ],
      benefits: [
        'Rebuilds awareness of pelvic muscles',
        'Supports bladder control over time',
        'Safe foundation before bridges or walks',
      ],
    ),
    PpExerciseItem(
      id: 'pf_catcow',
      title: 'Cat & Cow Stretch',
      subtitle: 'Easy mobility for spine, hips, and belly.',
      imageAsset: 'assets/images/new_mother_pp_ex3.png',
      durationLabel: '2 min',
      intensity: 'Gentle',
      focus: 'Mobility',
      repsLabel: '8–10 rounds',
      steps: [
        'Come to hands and knees (pad knees if tender).',
        'Inhale: soften belly, look gently forward (cow).',
        'Exhale: round spine softly, chin toward chest (cat).',
        'Move with breath — small range is perfect.',
        'Stop if wrists or belly feel strained; try seated version.',
      ],
      benefits: [
        'Eases stiff back from feeding and carrying',
        'Gently wakes the core without crunching',
        'Feels good when energy is low',
      ],
    ),
    PpExerciseItem(
      id: 'pf_bridge',
      title: 'Gentle Bridge',
      subtitle: 'Light hip lift for glutes and deep core — only if comfortable.',
      imageAsset: 'assets/images/new_mother_pp_ex4.png',
      durationLabel: '2 min',
      intensity: 'Light',
      focus: 'Glutes & core',
      repsLabel: '6–8 lifts',
      steps: [
        'Lie on your back, knees bent, feet hip-width.',
        'Exhale, lightly engage pelvic floor, press through heels.',
        'Lift hips only a little — no forcing height.',
        'Hold 2 breaths, then lower slowly.',
        'Skip if you feel heaviness, bulging, or sharp pain.',
      ],
      benefits: [
        'Supports hips and posture for walking',
        'Builds strength for daily carrying',
        'Helps “feel active” without jumping',
      ],
    ),
    PpExerciseItem(
      id: 'pf_side',
      title: 'Seated Side Stretch',
      subtitle: 'Open tight sides from nursing and phone posture.',
      imageAsset: 'assets/images/new_mother_pp_ex5.png',
      durationLabel: '1–2 min',
      intensity: 'Very gentle',
      focus: 'Stretch & energy',
      repsLabel: '3 each side',
      steps: [
        'Sit tall on a chair or floor.',
        'Reach one arm up and lean gently to the other side.',
        'Breathe into the long side of your ribs.',
        'Hold 3 soft breaths, then switch.',
        'Keep both sit bones grounded — no forcing.',
      ],
      benefits: [
        'Relieves shoulder and rib tightness',
        'Quick mood lift when you’re tired',
        'Pairs well with short walking breaks',
      ],
    ),
    PpExerciseItem(
      id: 'pf_relax',
      title: "Child's Pose",
      subtitle: 'Rest pose to release belly and pelvic floor.',
      imageAsset: 'assets/images/new_mother_pp_ex6.png',
      durationLabel: '1–3 min',
      intensity: 'Rest',
      focus: 'Recovery',
      repsLabel: 'Rest breaths',
      steps: [
        'Kneel with knees as wide as comfortable (or stay seated).',
        'Fold forward onto pillows if floor feels far.',
        'Arms forward or beside you — whatever feels easy.',
        'Soften jaw, belly, and pelvic floor on every exhale.',
        'Come up slowly; use hands to push if needed.',
      ],
      benefits: [
        'Down-regulates stress after a busy day',
        'Balances “squeeze” work with full release',
        'Supports better sleep wind-down',
      ],
    ),
    PpExerciseItem(
      id: 'pf_march',
      title: 'Seated March',
      subtitle: 'Easy activation to feel more awake and mobile.',
      imageAsset: 'assets/images/new_mother_pp_ex7.png',
      durationLabel: '2 min',
      intensity: 'Light',
      focus: 'Circulation',
      repsLabel: '20–30 marches',
      steps: [
        'Sit tall on a firm chair, feet flat.',
        'Lift one knee a little, then the other — like a slow march.',
        'Keep breathing; don’t lean back hard.',
        'Optional: swing arms gently for more energy.',
        'Stop if dizziness or pelvic pressure appears.',
      ],
      benefits: [
        'Boosts circulation after long sits',
        'Gentle step toward feeling “active” again',
        'Safe indoor option on low-energy days',
      ],
    ),
    PpExerciseItem(
      id: 'pf_wall',
      title: 'Wall Stand & Breath',
      subtitle: 'Posture reset that supports everyday strength.',
      imageAsset: 'assets/images/new_mother_pp_ex8.png',
      durationLabel: '1–2 min',
      intensity: 'Light',
      focus: 'Posture',
      repsLabel: '5 breaths',
      steps: [
        'Stand with back lightly against a wall, feet a step forward.',
        'Soften knees; lengthen through the crown of your head.',
        'Inhale wide into ribs; exhale and gently draw lower belly in.',
        'Keep shoulders easy — no pressing low back flat hard.',
        'Step away and notice how you stand with baby gear later.',
      ],
      benefits: [
        'Counters rounded feeding posture',
        'Wakes deep core without floor work',
        'Helps you feel stronger for daily tasks',
      ],
    ),
  ];

  static const _goals = <_Goal>[
    _Goal(
      id: 'heal',
      label: 'Healing',
      blurb: 'Soft reconnect after birth — breathe, squeeze gently, rest.',
      icon: Icons.favorite_outline_rounded,
      moveIds: ['pf_breathe', 'pf_activate', 'pf_catcow', 'pf_relax'],
    ),
    _Goal(
      id: 'energy',
      label: 'Energy',
      blurb: 'Lift mood and shake off fatigue with easy stretches.',
      icon: Icons.wb_sunny_outlined,
      moveIds: ['pf_breathe', 'pf_side', 'pf_catcow', 'pf_march', 'pf_relax'],
    ),
    _Goal(
      id: 'active',
      label: 'Feel active',
      blurb: 'Light movement so your body feels awake again.',
      icon: Icons.directions_walk_rounded,
      moveIds: [
        'pf_breathe',
        'pf_march',
        'pf_catcow',
        'pf_side',
        'pf_bridge',
        'pf_wall',
      ],
      minDays: 14,
    ),
    _Goal(
      id: 'weight',
      label: 'Gentle shape',
      blurb: 'Steady habits for feeling stronger — not crash workouts.',
      icon: Icons.monitor_weight_outlined,
      moveIds: [
        'pf_breathe',
        'pf_activate',
        'pf_catcow',
        'pf_bridge',
        'pf_wall',
        'pf_side',
      ],
      minDays: 21,
    ),
    _Goal(
      id: 'strength',
      label: 'Core & strength',
      blurb: 'Build support for lifting, walking, and daily life.',
      icon: Icons.fitness_center_rounded,
      moveIds: [
        'pf_activate',
        'pf_wall',
        'pf_bridge',
        'pf_catcow',
        'pf_march',
        'pf_relax',
      ],
      minDays: 42,
    ),
  ];

  bool _loading = true;
  bool _saving = false;
  int? _daysPostpartum;
  String _goalId = 'heal';
  final Set<String> _doneIds = {};
  String? _reminderId;
  int? _reminderHour;
  int? _reminderMinute;
  bool _reminderOn = false;

  String get _dateKey {
    final n = DateTime.now();
    final m = n.month.toString().padLeft(2, '0');
    final d = n.day.toString().padLeft(2, '0');
    return '${n.year}-$m-$d';
  }

  _Goal get _goal =>
      _goals.firstWhere((g) => g.id == _goalId, orElse: () => _goals.first);

  List<PpExerciseItem> get _moves {
    final byId = {for (final e in _catalog) e.id: e};
    return [
      for (final id in _goal.moveIds)
        if (byId[id] != null) byId[id]!,
    ];
  }

  int get _doneCount =>
      _moves.where((e) => _doneIds.contains(e.id)).length;

  bool get _allDone => _doneCount == _moves.length && _moves.isNotEmpty;

  bool get _goalEarlyWarning {
    final d = _daysPostpartum ?? 0;
    return d < _goal.minDays;
  }

  String get _friendlyTip {
    final d = _daysPostpartum ?? 18;
    if (d <= 14) {
      return 'Early days: stay very gentle. Soft breathing and light squeezes are enough if your clinician said it’s okay.';
    }
    if (d <= 42) {
      return 'Pick the goal that matches how you feel today. A few minutes most days beats one hard session.';
    }
    return 'You’re building a helpful habit. Stop for pain, heaviness, or bulging pressure — and ask before harder training.';
  }

  String get _goalCoachNote {
    switch (_goal.id) {
      case 'weight':
        return '“Gentle shape” means consistency + walks + rest — not intense fat-burn workouts. Pair these moves with protein, water, and sleep when you can.';
      case 'active':
        return 'Feeling active again starts with short, repeatable movement. Add a slow outdoor walk if bleeding is settling and you’ve been cleared.';
      case 'strength':
        return 'Core work after birth is about support, not crunches. Keep breath easy and stop if you see a midline bulge.';
      case 'energy':
        return 'Low energy is common. These moves wake the body without draining you — try them near a window or after a snack.';
      default:
        return 'Healing first. Release fully after every squeeze, and rest whenever you need to.';
    }
  }

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _daysPostpartum = widget.daysPostpartum;
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _daysPostpartum ??= await _resolveDays();
      final results = await Future.wait([
        UserRepository.instance.getProfileToolItems(
          journeyId: _journeyId,
          toolType: _toolType,
        ),
        UserRepository.instance.getProfileToolItems(
          journeyId: _journeyId,
          toolType: 'reminders',
        ),
      ]);

      final doneIds = <String>{};
      var goalId = 'heal';
      for (final item in results[0]) {
        final kind = item['kind']?.toString();
        if (kind == 'preference' &&
            (item['id']?.toString() == _prefGoalId ||
                (item['title'] ?? '').toString().toLowerCase().contains(
                      'goal',
                    ))) {
          final note = (item['note'] ?? '').toString();
          if (_goals.any((g) => g.id == note)) goalId = note;
          continue;
        }
        if (kind != 'exercise') continue;
        if (item['dateKey']?.toString() != _dateKey) continue;
        if (item['done'] != true) continue;
        final exId = (item['note'] ?? '').toString();
        if (exId.isNotEmpty) doneIds.add(exId);
      }

      // Soft default by recovery stage if no saved goal.
      final hadPref = results[0].any(
        (e) =>
            e['kind']?.toString() == 'preference' &&
            e['id']?.toString() == _prefGoalId,
      );
      if (!hadPref) {
        final d = _daysPostpartum ?? 0;
        if (d >= 42) {
          goalId = 'strength';
        } else if (d >= 21) {
          goalId = 'active';
        } else if (d >= 14) {
          goalId = 'energy';
        } else {
          goalId = 'heal';
        }
      }

      String? remId;
      int? hour;
      int? minute;
      var on = false;
      for (final r in results[1]) {
        final title = (r['title'] ?? '').toString().toLowerCase();
        if (!title.contains('pelvic') &&
            !title.contains('kegel') &&
            !title.contains('exercise') &&
            !title.contains('practice')) {
          continue;
        }
        remId = r['id']?.toString();
        hour = (r['hour'] as num?)?.toInt() ?? 10;
        minute = (r['minute'] as num?)?.toInt() ?? 0;
        on = r['enabled'] != false;
        break;
      }

      if (!mounted) return;
      setState(() {
        _doneIds
          ..clear()
          ..addAll(doneIds);
        _goalId = goalId;
        _reminderId = remId;
        _reminderHour = hour;
        _reminderMinute = minute;
        _reminderOn = on;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<int?> _resolveDays() async {
    try {
      final journey =
          await UserRepository.instance.hydrateLocalFromJourney(_journeyId);
      if (journey == null) return null;
      final days = journey['daysPostpartum'];
      if (days is num && days >= 0) return days.round();
      final dates = journey['dates'];
      if (dates is Map && dates['deliveryDate'] != null) {
        final raw = dates['deliveryDate'];
        DateTime? d;
        if (raw is Timestamp) {
          d = raw.toDate();
        } else if (raw is DateTime) {
          d = raw;
        } else if (raw is String) {
          d = DateTime.tryParse(raw);
        }
        if (d != null) {
          final today = DateTime.now();
          final a = DateTime(today.year, today.month, today.day);
          final b = DateTime(d.year, d.month, d.day);
          return a.difference(b).inDays.clamp(0, 9999);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<List<Map<String, dynamic>>> _baseItemsWithoutToday() async {
    final existing = await UserRepository.instance.getProfileToolItems(
      journeyId: _journeyId,
      toolType: _toolType,
    );
    return [
      for (final e in existing)
        if (!(
            (e['kind']?.toString() == 'exercise' ||
                    e['kind']?.toString() == 'session') &&
                (e['dateKey']?.toString() ?? '') == _dateKey))
          if (e['id']?.toString() != _prefGoalId)
            Map<String, dynamic>.from(e),
    ];
  }

  Future<void> _persistGoalAndToday() async {
    final keep = await _baseItemsWithoutToday();
    keep.add({
      'id': _prefGoalId,
      'title': 'Exercise goal',
      'kind': 'preference',
      'note': _goalId,
      'done': false,
      'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
    });

    for (final id in _doneIds) {
      final match = _catalog.where((e) => e.id == id);
      if (match.isEmpty) continue;
      final m = match.first;
      keep.add({
        'id': 'exercise_${m.id}_$_dateKey',
        'title': m.title,
        'kind': 'exercise',
        'note': m.id,
        'dateKey': _dateKey,
        'dateMs': DateTime.now().millisecondsSinceEpoch,
        'done': true,
        'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
      });
    }

    final todayDone = _doneCount;
    if (todayDone > 0) {
      keep.add({
        'id': 'session_$_dateKey',
        'title': '${_goal.label} session',
        'kind': 'session',
        'dateKey': _dateKey,
        'dateMs': DateTime.now().millisecondsSinceEpoch,
        'done': true,
        'reps': todayDone,
        'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
      });
    }

    await UserRepository.instance.saveProfileToolItems(
      journeyId: _journeyId,
      toolType: _toolType,
      items: keep,
    );
  }

  Future<void> _selectGoal(String id) async {
    if (id == _goalId) return;
    setState(() {
      _goalId = id;
      _saving = true;
    });
    try {
      await _persistGoalAndToday();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _toggleDone(String id) async {
    setState(() {
      if (_doneIds.contains(id)) {
        _doneIds.remove(id);
      } else {
        _doneIds.add(id);
      }
      _saving = true;
    });
    try {
      await _persistGoalAndToday();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (_doneIds.contains(id)) {
          _doneIds.remove(id);
        } else {
          _doneIds.add(id);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _markAllDone() async {
    setState(() {
      for (final m in _moves) {
        _doneIds.add(m.id);
      }
      _saving = true;
    });
    try {
      await _persistGoalAndToday();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Beautiful — today’s practice is saved'),
          behavior: SnackBarBehavior.floating,
        ),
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

  Future<void> _openDetails(int index) async {
    final list = List<PpExerciseItem>.from(_moves);
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => NewMotherPpExerciseDetailsScreen(
          exercises: list,
          initialIndex: index,
          doneIds: {..._doneIds},
          onToggleDone: _toggleDone,
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _setReminder() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _reminderHour ?? 10,
        minute: _reminderMinute ?? 0,
      ),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.magenta,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null || !mounted) return;

    setState(() => _saving = true);
    try {
      if (_reminderId != null && _reminderId!.isNotEmpty) {
        await UserRepository.instance.updateUserReminderSchedule(
          journeyId: _journeyId,
          source: 'custom',
          reminderId: _reminderId!,
          hour: picked.hour,
          minute: picked.minute,
          days: const [1, 2, 3, 4, 5, 6, 7],
          title: 'Mom exercise practice',
        );
        await UserRepository.instance.setUserReminderEnabled(
          journeyId: _journeyId,
          source: 'custom',
          reminderId: _reminderId!,
          enabled: true,
        );
      } else {
        final item = await UserRepository.instance.addCustomReminder(
          journeyId: _journeyId,
          title: 'Mom exercise practice',
          hour: picked.hour,
          minute: picked.minute,
        );
        _reminderId = item['id']?.toString();
      }
      if (!mounted) return;
      setState(() {
        _reminderHour = picked.hour;
        _reminderMinute = picked.minute;
        _reminderOn = true;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Reminder set for ${_clock(picked.hour, picked.minute)}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _toggleReminder(bool value) async {
    if (_reminderId == null) {
      if (value) await _setReminder();
      return;
    }
    try {
      await UserRepository.instance.setUserReminderEnabled(
        journeyId: _journeyId,
        source: 'custom',
        reminderId: _reminderId!,
        enabled: value,
      );
      if (!mounted) return;
      setState(() => _reminderOn = value);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  String _clock(int hour, int minute) {
    final h = hour % 12 == 0 ? 12 : hour % 12;
    final m = minute.toString().padLeft(2, '0');
    return '$h:$m ${hour >= 12 ? 'PM' : 'AM'}';
  }

  @override
  Widget build(BuildContext context) {
    final moves = _moves;

    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back_rounded),
                          color: AppColors.textDark,
                        ),
                        const Expanded(
                          child: Text(
                            'Mom Moves',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        if (_saving)
                          const Padding(
                            padding: EdgeInsets.all(12),
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.magenta,
                              ),
                            ),
                          )
                        else
                          IconButton(
                            tooltip: 'Tips',
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const NewMotherPpTipsScreen(),
                                ),
                              );
                            },
                            icon: const Icon(Icons.info_outline_rounded),
                            color: AppColors.textDark,
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      color: AppColors.magenta,
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                        children: [
                          Center(
                            child: Image.asset(
                              'assets/images/new_mother_pp_hero.png',
                              height: 110,
                              fit: BoxFit.contain,
                              errorBuilder: (_, error, stack) => const Icon(
                                Icons.self_improvement_rounded,
                                size: 64,
                                color: AppColors.magenta,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _daysPostpartum == null
                                ? 'Guided by how you feel today'
                                : 'Day $_daysPostpartum · guided for your stage',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.magenta,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'What do you want support with?',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 108,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: _goals.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (context, i) {
                                final g = _goals[i];
                                final selected = g.id == _goalId;
                                return InkWell(
                                  onTap: () => _selectGoal(g.id),
                                  borderRadius: BorderRadius.circular(16),
                                  child: Container(
                                    width: 132,
                                    padding: const EdgeInsets.fromLTRB(
                                      12,
                                      12,
                                      12,
                                      10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? AppColors.magenta
                                          : AppColors.white,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: selected
                                            ? AppColors.magenta
                                            : AppColors.mistPink,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Icon(
                                          g.icon,
                                          size: 22,
                                          color: selected
                                              ? AppColors.white
                                              : AppColors.magenta,
                                        ),
                                        const Spacer(),
                                        Text(
                                          g.label,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w800,
                                            color: selected
                                                ? AppColors.white
                                                : AppColors.textDark,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          g.blurb,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            height: 1.25,
                                            fontWeight: FontWeight.w500,
                                            color: selected
                                                ? AppColors.white
                                                    .withValues(alpha: 0.9)
                                                : AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFE8F0),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Text(
                              _friendlyTip,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.4,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                          if (_goalEarlyWarning) ...[
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF4E8),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFFFE0B8),
                                ),
                              ),
                              child: Text(
                                'You’re earlier than the usual ${_goal.minDays}+ day window for “${_goal.label}”. Keep every move tiny, or switch to Healing / Energy for now — and check with your clinician.',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  height: 1.35,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Text(
                            _goalCoachNote,
                            style: const TextStyle(
                              fontSize: 12.5,
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${_goal.label} moves',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                              Text(
                                _allDone
                                    ? 'All done'
                                    : '$_doneCount of ${moves.length}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: _allDone
                                      ? AppColors.iconHealth
                                      : AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Tap a move for steps & benefits. Use the check to mark done.',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (var i = 0; i < moves.length; i++) ...[
                            if (i > 0) const SizedBox(height: 10),
                            _MoveCard(
                              number: i + 1,
                              move: moves[i],
                              done: _doneIds.contains(moves[i].id),
                              onOpen: () => _openDetails(i),
                              onToggleDone: () => _toggleDone(moves[i].id),
                            ),
                          ],
                          if (!_allDone) ...[
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                onPressed: _saving ? null : _markAllDone,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.magenta,
                                  foregroundColor: AppColors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(24),
                                  ),
                                ),
                                child: const Text(
                                  'I finished today’s practice',
                                  style: TextStyle(fontWeight: FontWeight.w800),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.mistPink),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Remind me',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'A gentle daily nudge — optional.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: InkWell(
                                        onTap: _setReminder,
                                        borderRadius: BorderRadius.circular(12),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 12,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.softPink,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            _reminderHour == null
                                                ? 'Choose a time'
                                                : _clock(
                                                    _reminderHour!,
                                                    _reminderMinute ?? 0,
                                                  ),
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.textDark,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Switch.adaptive(
                                      value:
                                          _reminderOn && _reminderId != null,
                                      activeColor: AppColors.magenta,
                                      onChanged: _toggleReminder,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            'Stop and rest if you feel sharp pain, heaviness, bulging, or heavy bleeding. Ask your clinician before starting if you had stitches or a C-section. Weight and strength goals are supportive habits — not medical weight-loss programs.',
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textMuted,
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

class _MoveCard extends StatelessWidget {
  const _MoveCard({
    required this.number,
    required this.move,
    required this.done,
    required this.onOpen,
    required this.onToggleDone,
  });

  final int number;
  final PpExerciseItem move;
  final bool done;
  final VoidCallback onOpen;
  final VoidCallback onToggleDone;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 12, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: done
                  ? AppColors.iconHealth.withValues(alpha: 0.55)
                  : AppColors.mistPink,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.asset(
                      move.imageAsset,
                      width: 78,
                      height: 78,
                      fit: BoxFit.cover,
                      errorBuilder: (_, error, stack) => Container(
                        width: 78,
                        height: 78,
                        color: AppColors.softPink,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.self_improvement_rounded,
                          color: AppColors.magenta,
                          size: 36,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 6,
                    top: 6,
                    child: Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: done ? AppColors.iconHealth : AppColors.magenta,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$number',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ),
                ],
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
                            move.title,
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: onToggleDone,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                          icon: Icon(
                            done
                                ? Icons.check_circle_rounded
                                : Icons.circle_outlined,
                            size: 24,
                            color: done
                                ? AppColors.iconHealth
                                : AppColors.magenta,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${move.durationLabel} · ${move.intensity}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.magenta,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      move.subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'View steps →',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppColors.magenta,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
