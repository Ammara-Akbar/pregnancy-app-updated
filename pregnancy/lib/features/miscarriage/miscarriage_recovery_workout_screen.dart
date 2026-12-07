import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

/// Gentle recovery movement — Firebase-backed completions for miscarriage journey.
class MiscarriageRecoveryWorkoutScreen extends StatefulWidget {
  const MiscarriageRecoveryWorkoutScreen({
    super.key,
    this.daysSinceLoss,
  });

  final int? daysSinceLoss;

  @override
  State<MiscarriageRecoveryWorkoutScreen> createState() =>
      _MiscarriageRecoveryWorkoutScreenState();
}

class _MiscarriageRecoveryWorkoutScreenState
    extends State<MiscarriageRecoveryWorkoutScreen> {
  static const _journeyId = 'miscarriage_support';
  static const _toolType = 'recovery_movement';

  static const _tabs = ['For You', 'Begin Gently', 'Mobility'];

  static const _catalog = <_RecoveryExercise>[
    _RecoveryExercise(
      id: 'ms_breath',
      title: 'Calming Belly Breaths',
      reps: '6 slow breaths',
      duration: '3 min',
      note: 'Settles tension and reconnects with your body',
      instructions:
          'Lie down with your knees bent or sit supported. Place one hand on your ribs and one on your belly. Breathe in slowly through your nose, then exhale without pushing or straining.',
      image: 'assets/images/miscarriage_ex_breathing.png',
      tabs: {0, 1},
    ),
    _RecoveryExercise(
      id: 'ms_walk',
      title: 'Short Recovery Walk',
      reps: 'Easy pace',
      duration: '5 min',
      note: 'Gentle circulation when your body feels ready',
      instructions:
          'Walk slowly on a flat, safe surface. Keep the pace easy enough to talk comfortably. Turn back early if you feel tired, dizzy, crampy, or notice increased bleeding.',
      image: 'assets/images/miscarriage_ex_walk.png',
      tabs: {0, 1},
    ),
    _RecoveryExercise(
      id: 'ms_shoulder',
      title: 'Seated Shoulder Release',
      reps: '5 each side',
      duration: '3 min',
      note: 'Releases upper-body stress without pressure',
      instructions:
          'Sit supported and relaxed. Bring one arm gently across your chest and hold it with the other arm. Keep your shoulders down, breathe slowly, then switch sides.',
      image: 'assets/images/miscarriage_ex_seated_stretch.png',
      tabs: {0, 1, 2},
    ),
    _RecoveryExercise(
      id: 'ms_catcow',
      title: 'Gentle Cat–Cow',
      reps: '6 slow rounds',
      duration: '4 min',
      note: 'Soft mobility for back and pelvic tension',
      instructions:
          'Only try this after your clinician says gentle exercise is okay. On hands and knees, slowly soften the chest forward, then round your back slightly. Keep the movement small and comfortable.',
      image: 'assets/images/miscarriage_ex_cat_cow.png',
      tabs: {0, 2},
    ),
  ];

  bool _loading = true;
  bool _saving = false;
  int _tab = 0;
  int? _daysSinceLoss;
  final Set<String> _doneIds = {};

  String get _dateKey => UserRepository.dailyTaskDateKey();

  List<_RecoveryExercise> get _visible =>
      _catalog.where((e) => e.tabs.contains(_tab)).toList();

  int get _doneCount =>
      _visible.where((e) => _doneIds.contains(e.id)).length;

  double get _progress =>
      _visible.isEmpty ? 0 : _doneCount / _visible.length;

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _daysSinceLoss = widget.daysSinceLoss;
    _tab = _defaultTabForDays(_daysSinceLoss);
    _load();
  }

  int _defaultTabForDays(int? days) {
    final d = days ?? 0;
    if (d <= 7) return 1; // Begin Gently
    if (d >= 28) return 2; // Mobility when later in recovery
    return 0;
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      _daysSinceLoss ??= await _resolveDays();
      final items = await UserRepository.instance.getProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
      );
      final doneIds = <String>{};
      for (final item in items) {
        if (item['kind']?.toString() != 'exercise') continue;
        if (item['dateKey']?.toString() != _dateKey) continue;
        if (item['done'] != true) continue;
        final exId = (item['note'] ?? '').toString();
        if (exId.isNotEmpty) doneIds.add(exId);
      }
      if (!mounted) return;
      setState(() {
        _doneIds
          ..clear()
          ..addAll(doneIds);
        if (widget.daysSinceLoss == null && _daysSinceLoss != null) {
          _tab = _defaultTabForDays(_daysSinceLoss);
        }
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
      final days = journey['daysSinceLoss'];
      if (days is num && days >= 0) return days.round();
      final dates = journey['dates'];
      if (dates is Map && dates['lossDate'] != null) {
        final raw = dates['lossDate'];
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
        if (!((e['kind']?.toString() == 'exercise' ||
                e['kind']?.toString() == 'session') &&
            (e['dateKey']?.toString() ?? '') == _dateKey))
          Map<String, dynamic>.from(e),
    ];
  }

  Future<void> _persistToday() async {
    final keep = await _baseItemsWithoutToday();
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

    if (_doneIds.isNotEmpty) {
      keep.add({
        'id': 'session_$_dateKey',
        'title': 'Recovery movement',
        'kind': 'session',
        'dateKey': _dateKey,
        'dateMs': DateTime.now().millisecondsSinceEpoch,
        'done': true,
        'reps': _doneIds.length,
        'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
      });
    }

    await UserRepository.instance.saveProfileToolItems(
      journeyId: _journeyId,
      toolType: _toolType,
      items: keep,
    );

    // Keep Today's Plan "walk" in sync with any gentle movement today.
    await UserRepository.instance.setDailyTaskDone(
      journeyId: _journeyId,
      taskId: 'walk',
      done: _doneIds.isNotEmpty,
    );
  }

  Future<void> _toggleDone(String id) async {
    if (_saving) return;
    setState(() {
      if (_doneIds.contains(id)) {
        _doneIds.remove(id);
      } else {
        _doneIds.add(id);
      }
      _saving = true;
    });
    try {
      await _persistToday();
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

  Future<void> _markDone(String id) async {
    if (_doneIds.contains(id)) return;
    await _toggleDone(id);
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    final minutes = visible.fold<int>(
      0,
      (total, exercise) =>
          total + (int.tryParse(exercise.duration.split(' ').first) ?? 3),
    );

    return Scaffold(
      backgroundColor: AppColors.softPink,
      appBar: AppBar(
        backgroundColor: AppColors.softPink,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Recovery Movement',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            Text(
              'Gentle movement · comfort · healing',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.magenta),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              children: [
                _WorkoutTabs(
                  tabs: _tabs,
                  selected: _tab,
                  onChanged: (value) => setState(() => _tab = value),
                ),
                const SizedBox(height: 16),
                _RecoveryProgressCard(
                  done: _doneCount,
                  total: visible.length,
                  progress: _progress,
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _tab == 0
                                ? 'Gentle Recovery Session'
                                : _tab == 1
                                    ? 'Start With Ease'
                                    : 'Soft Mobility',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'No pressure — stop whenever your body asks.',
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.35,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.blush,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '~$minutes min',
                        style: const TextStyle(
                          color: AppColors.magenta,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.mistPink),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.magenta.withValues(alpha: .07),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      const Row(
                        children: [
                          _MetaPill(
                            icon: Icons.health_and_safety_outlined,
                            label: 'Recovery-aware',
                          ),
                          SizedBox(width: 7),
                          _MetaPill(
                            icon: Icons.speed_outlined,
                            label: 'Easy pace',
                          ),
                          SizedBox(width: 7),
                          _MetaPill(
                            icon: Icons.favorite_outline,
                            label: 'Low impact',
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      for (var i = 0; i < visible.length; i++) ...[
                        _RecoveryExerciseCard(
                          exercise: visible[i],
                          number: i + 1,
                          done: _doneIds.contains(visible[i].id),
                          onOpen: () => _openExercise(visible[i]),
                          onToggle: () => _toggleDone(visible[i].id),
                        ),
                        if (i < visible.length - 1) const SizedBox(height: 10),
                      ],
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () {
                            final remaining = visible
                                .where((e) => !_doneIds.contains(e.id))
                                .toList();
                            if (remaining.isNotEmpty) {
                              _openExercise(remaining.first);
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Beautiful work — your gentle session is complete.',
                                  ),
                                ),
                              );
                            }
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.magenta,
                            foregroundColor: AppColors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          icon: Icon(
                            _progress >= 1
                                ? Icons.check_circle_outline
                                : Icons.play_arrow_rounded,
                          ),
                          label: Text(
                            _progress >= 1
                                ? 'Session complete'
                                : _doneCount == 0
                                    ? 'Start gentle session'
                                    : 'Continue session',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  void _openExercise(_RecoveryExercise exercise) {
    final done = _doneIds.contains(exercise.id);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.mistPink,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              height: 180,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.softPink,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Image.asset(
                exercise.image,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.self_improvement_rounded,
                  size: 64,
                  color: AppColors.magenta,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              exercise.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _DetailChip(label: exercise.reps),
                const SizedBox(width: 8),
                _DetailChip(label: exercise.duration),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              exercise.note,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.magenta,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              exercise.instructions,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 14,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textDark,
                      side: const BorderSide(color: AppColors.mistPink),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Close'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () async {
                      Navigator.pop(sheetContext);
                      if (!done) await _markDone(exercise.id);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.magenta,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(done ? 'Done ✓' : 'Mark done'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkoutTabs extends StatelessWidget {
  const _WorkoutTabs({
    required this.tabs,
    required this.selected,
    required this.onChanged,
  });

  final List<String> tabs;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.mistPink),
      ),
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color:
                        selected == i ? AppColors.magenta : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    tabs[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: selected == i
                          ? AppColors.white
                          : AppColors.textMuted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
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

class _RecoveryProgressCard extends StatelessWidget {
  const _RecoveryProgressCard({
    required this.done,
    required this.total,
    required this.progress,
  });

  final int done;
  final int total;
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.magentaBright, AppColors.magenta],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: AppColors.magenta.withValues(alpha: .22),
            blurRadius: 18,
            offset: const Offset(0, 8),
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
                  'Recovery Movement Progress',
                  style: TextStyle(
                    color: AppColors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '$done of $total gentle moves done today',
                  style: TextStyle(
                    color: AppColors.white.withValues(alpha: .95),
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 9,
                          backgroundColor:
                              AppColors.white.withValues(alpha: .28),
                          color: AppColors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${(progress * 100).round()}%',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Image.asset(
            'assets/images/miscarriage_workout_hero.png',
            width: 100,
            height: 112,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) =>
                const SizedBox(width: 100),
          ),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.softPink,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 13, color: AppColors.magenta),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textDark,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecoveryExerciseCard extends StatelessWidget {
  const _RecoveryExerciseCard({
    required this.exercise,
    required this.number,
    required this.done,
    required this.onOpen,
    required this.onToggle,
  });

  final _RecoveryExercise exercise;
  final int number;
  final bool done;
  final VoidCallback onOpen;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: done ? AppColors.softPink : AppColors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: done
                  ? AppColors.iconHealth.withValues(alpha: .35)
                  : AppColors.mistPink,
            ),
          ),
          child: Row(
            children: [
              Stack(
                children: [
                  Container(
                    width: 74,
                    height: 74,
                    decoration: BoxDecoration(
                      color: AppColors.softPink,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Image.asset(
                      exercise.image,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.self_improvement_rounded,
                        color: AppColors.magenta,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 5,
                    top: 5,
                    child: CircleAvatar(
                      radius: 11,
                      backgroundColor: AppColors.magenta,
                      child: Text(
                        '$number',
                        style: const TextStyle(
                          color: AppColors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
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
                    Text(
                      exercise.title,
                      style: const TextStyle(
                        color: AppColors.textDark,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      exercise.note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11.5,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 5,
                      children: [
                        _DetailChip(label: exercise.reps),
                        _DetailChip(label: exercise.duration),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              GestureDetector(
                onTap: onToggle,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? AppColors.iconHealth : Colors.transparent,
                    border: Border.all(
                      color: done ? AppColors.iconHealth : AppColors.skipGrey,
                      width: 2,
                    ),
                  ),
                  child: done
                      ? const Icon(
                          Icons.check,
                          color: AppColors.white,
                          size: 18,
                        )
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.blush,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.magenta,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _RecoveryExercise {
  const _RecoveryExercise({
    required this.id,
    required this.title,
    required this.reps,
    required this.duration,
    required this.note,
    required this.instructions,
    required this.image,
    required this.tabs,
  });

  final String id;
  final String title;
  final String reps;
  final String duration;
  final String note;
  final String instructions;
  final String image;
  final Set<int> tabs;
}
