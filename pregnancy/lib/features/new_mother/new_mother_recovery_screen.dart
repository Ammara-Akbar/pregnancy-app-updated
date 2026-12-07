import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_mental_wellbeing_screen.dart';
import 'new_mother_postpartum_checkup_screen.dart';
import 'new_mother_postpartum_exercises_screen.dart';
import 'nutrition/screens/nutrition_diet_screen.dart';

/// Mother Health Recovery — pink-themed hub with Firebase-backed progress.
class NewMotherRecoveryScreen extends StatefulWidget {
  const NewMotherRecoveryScreen({
    super.key,
    required this.daysPostpartum,
    this.onBack,
  });

  final int daysPostpartum;
  final VoidCallback? onBack;

  @override
  State<NewMotherRecoveryScreen> createState() =>
      _NewMotherRecoveryScreenState();
}

class _NewMotherRecoveryScreenState extends State<NewMotherRecoveryScreen> {
  static const _journeyId = 'new_mother';

  static const _physical = Color(0xFFE86B9A);
  static const _emotional = Color(0xFF9B7BB8);
  static const _energy = Color(0xFF5BA88A);

  bool _loading = false;
  bool _loadInFlight = false;
  bool _hasLoadedOnce = false;
  bool _bookmarked = false;
  int _checkupPct = 0;
  int _exercisePct = 0;
  int _nutritionPct = 0;
  int _mentalPct = 0;

  static const _tips = [
    'Rest when your baby rests. Your healing is important.',
    'Drink water each time you feed — small sips still count.',
    'A short walk outdoors can lift mood and ease stiffness.',
    'Ask for help with one task today. Support is strength.',
    'Gentle breathing for 2 minutes can settle a busy mind.',
  ];

  int get _days => widget.daysPostpartum.clamp(0, 9999);

  String get _tip {
    final i = DateTime.now().difference(DateTime(2020)).inDays % _tips.length;
    return _tips[i];
  }

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  @override
  void didUpdateWidget(covariant NewMotherRecoveryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.daysPostpartum != widget.daysPostpartum) {
      _load(silent: true);
    }
  }

  Future<void> _load({bool silent = false}) async {
    if (_loadInFlight) return;
    _loadInFlight = true;
    try {
      final repo = UserRepository.instance;
      final todayKey = UserRepository.dailyTaskDateKey();
      final results = await Future.wait([
        repo.getDailyMoodCheckin(journeyId: _journeyId, dateKey: todayKey),
        repo.getProfileToolItems(
          journeyId: _journeyId,
          toolType: 'mother_recovery',
        ),
        repo.getRecoverySettings(journeyId: _journeyId),
        repo.getDailyTaskCompletion(journeyId: _journeyId),
        repo.getMealPlanCompletion(
          journeyId: _journeyId,
          planId: 'nutrition',
          dateKey: todayKey,
        ),
        repo.getProfileToolItems(journeyId: _journeyId, toolType: 'checkups'),
        repo.getProfileToolItems(
          journeyId: _journeyId,
          toolType: 'pelvic_floor',
        ),
      ]);

      final mood = results[0] as Map<String, dynamic>?;
      final recoveryItems = results[1] as List<Map<String, dynamic>>;
      final settings = results[2] as Map<String, dynamic>;
      final tasks = results[3] as Map<String, bool>;
      final meals = results[4] as Map<String, bool>;
      final checkups = results[5] as List<Map<String, dynamic>>;
      final exerciseItems = results[6] as List<Map<String, dynamic>>;

      const checkupIds = ['week1', 'week6', 'month3', 'month6'];
      var checkupDone = 0;
      for (final id in checkupIds) {
        if (checkups.any(
          (c) => c['id']?.toString() == id && c['done'] == true,
        )) {
          checkupDone++;
        }
      }
      final checkupPct =
          ((checkupDone / checkupIds.length) * 100).round().clamp(0, 100);

      final exerciseDoneToday = exerciseItems.where((e) {
        return e['kind']?.toString() == 'exercise' &&
            e['dateKey']?.toString() == todayKey &&
            e['done'] == true;
      }).length;
      final exerciseTaskBoost =
          (tasks['pelvic'] == true || tasks['walk'] == true) ? 1 : 0;
      final exerciseScore =
          (exerciseDoneToday + exerciseTaskBoost).clamp(0, 4);
      final exercisePct = ((exerciseScore / 4) * 100).round().clamp(0, 100);

      final mealsTotal = meals.isEmpty ? 5 : meals.length;
      final mealsDone = meals.values.where((v) => v).length;
      final nutritionPct = meals.isEmpty
          ? 0
          : ((mealsDone / mealsTotal) * 100).round().clamp(0, 100);

      final hasMood = mood != null || tasks['mood'] == true;
      var mentalScore = 0;
      if (hasMood) mentalScore += 60;
      if (tasks['mood'] == true) mentalScore += 20;
      final todayCheckins = recoveryItems.where((e) {
        final id = e['id']?.toString() ?? '';
        return id == 'checkin_$todayKey' ||
            (e['kind']?.toString() == 'checkin' &&
                e['dateKey']?.toString() == todayKey);
      });
      if (todayCheckins.isNotEmpty) mentalScore += 20;
      final mentalPct = mentalScore.clamp(0, 100);

      await repo.saveRecoverySettings(
        journeyId: _journeyId,
        patch: {
          'bookmarked': settings['bookmarked'] == true,
          'checkupPct': checkupPct,
          'exercisePct': exercisePct,
          'nutritionPct': nutritionPct,
          'mentalPct': mentalPct,
          'lastLoadedAt': DateTime.now().toIso8601String(),
          'daysPostpartum': _days,
          if (settings['completedMilestones'] is List)
            'completedMilestones': settings['completedMilestones'],
        },
      );

      if (!mounted) return;
      setState(() {
        _bookmarked = settings['bookmarked'] == true;
        _checkupPct = checkupPct;
        _exercisePct = exercisePct;
        _nutritionPct = nutritionPct;
        _mentalPct = mentalPct;
        _loading = false;
        _hasLoadedOnce = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _hasLoadedOnce = true;
      });
    } finally {
      _loadInFlight = false;
    }
  }

  Future<void> _toggleBookmark() async {
    final next = !_bookmarked;
    setState(() => _bookmarked = next);
    try {
      await UserRepository.instance.saveRecoverySettings(
        journeyId: _journeyId,
        patch: {'bookmarked': next},
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _bookmarked = !next);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
    if (mounted) await _load(silent: true);
  }

  void _showInfo() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(28),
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
              const SizedBox(height: 16),
              const Text(
                'About these scores',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Each Recovery Essential shows progress from your checkups, exercises, meals, and mental check-in. These are gentle guides — not a medical score.',
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Text(
                    'Got it',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: RefreshIndicator(
                color: AppColors.magenta,
                onRefresh: () => _load(silent: true),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                  children: [
                    Row(
                      children: [
                        if (widget.onBack != null)
                          IconButton(
                            onPressed: widget.onBack,
                            icon: const Icon(Icons.arrow_back_ios_new_rounded),
                            color: AppColors.textDark,
                            iconSize: 20,
                          )
                        else
                          const SizedBox(width: 48),
                        const Expanded(
                          child: Text(
                            'Mother Health Recovery',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF3A2A55),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _toggleBookmark,
                          icon: Icon(
                            _bookmarked
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                          ),
                          color: AppColors.magenta,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Hero
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(18, 16, 10, 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE4EE),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'You’ve Got This, Mama!',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF6B3A6E),
                                    height: 1.2,
                                  ),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Recovery takes time. Small steps every day lead to a stronger you.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    height: 1.4,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF6B4A5A),
                                  ),
                                ),
                                SizedBox(height: 10),
                                Icon(
                                  Icons.favorite_rounded,
                                  color: AppColors.magenta,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                          Image.asset(
                            'assets/images/new_mother_recovery_hero_mama.png',
                            width: 118,
                            height: 118,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Image.asset(
                              'assets/images/new_mother_pp_tips_girl.png',
                              width: 100,
                              height: 100,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.volunteer_activism_rounded,
                                size: 64,
                                color: AppColors.magenta,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Essentials
                    const Text(
                      'Recovery Essentials',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          _EssentialTile(
                            icon: Icons.calendar_month_rounded,
                            iconBg: const Color(0xFFFDEAF1),
                            iconColor: _physical,
                            title: 'Postpartum Checkup',
                            subtitle:
                                'Track your recovery and follow doctor’s advice.',
                            percent: _checkupPct,
                            onTap: () => _open(
                              NewMotherPostpartumCheckupScreen(
                                daysPostpartum: _days,
                              ),
                            ),
                          ),
                          const Divider(height: 1, color: AppColors.mistPink),
                          _EssentialTile(
                            icon: Icons.self_improvement_rounded,
                            iconBg: const Color(0xFFEFEBFB),
                            iconColor: _emotional,
                            title: 'Gentle Exercises',
                            subtitle:
                                'Safe and simple exercises for new moms.',
                            percent: _exercisePct,
                            onTap: () => _open(
                              const NewMotherPostpartumExercisesScreen(),
                            ),
                          ),
                          const Divider(height: 1, color: AppColors.mistPink),
                          _EssentialTile(
                            icon: Icons.restaurant_rounded,
                            iconBg: const Color(0xFFFFF2E3),
                            iconColor: const Color(0xFFE8913A),
                            title: 'Nutrition & Diet',
                            subtitle:
                                'Eat right to heal faster and boost energy.',
                            percent: _nutritionPct,
                            onTap: () => _open(
                              const NewMotherNutritionDietScreen(),
                            ),
                          ),
                          const Divider(height: 1, color: AppColors.mistPink),
                          _EssentialTile(
                            icon: Icons.psychology_alt_rounded,
                            iconBg: const Color(0xFFE4F6F4),
                            iconColor: _energy,
                            title: 'Mental Wellbeing',
                            subtitle:
                                'Relax your mind and take care of your emotions.',
                            percent: _mentalPct,
                            onTap: () => _open(
                              const NewMotherMentalWellbeingScreen(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Daily tip
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(16, 16, 10, 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0E8F8),
                        borderRadius: BorderRadius.circular(20),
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
                                      Icons.format_quote_rounded,
                                      color: Color(0xFF8B4F9A),
                                      size: 22,
                                    ),
                                    SizedBox(width: 4),
                                    Text(
                                      'Daily Self Care Tip',
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF6B3A6E),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _tip,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    height: 1.4,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF5A4A5A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Image.asset(
                            'assets/images/new_mother_recovery_selfcare_tip.png',
                            width: 88,
                            height: 88,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.spa_rounded,
                              size: 48,
                              color: Color(0xFF8B4F9A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: _showInfo,
                        icon: const Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: AppColors.textMuted,
                        ),
                        label: const Text(
                          'About these scores',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _EssentialTile extends StatelessWidget {
  const _EssentialTile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.percent,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final int percent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pct = percent.clamp(0, 100);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 16, 8, 16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _EssentialProgressRing(percent: pct, color: iconColor),
              const SizedBox(width: 2),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted.withValues(alpha: 0.7),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EssentialProgressRing extends StatelessWidget {
  const _EssentialProgressRing({
    required this.percent,
    required this.color,
  });

  final int percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final value = (percent.clamp(0, 100)) / 100;
    return SizedBox(
      width: 52,
      height: 52,
      child: CustomPaint(
        painter: _EssentialRingPainter(
          progress: value,
          trackColor: color.withValues(alpha: 0.14),
          progressColor: color,
        ),
        child: Center(
          child: Text(
            '$percent%',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              height: 1,
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}

class _EssentialRingPainter extends CustomPainter {
  _EssentialRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const stroke = 5.0;
    final radius = (size.shortestSide - stroke) / 2;

    final track = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    final prog = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, track);
    if (progress <= 0) return;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      prog,
    );
  }

  @override
  bool shouldRepaint(covariant _EssentialRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.progressColor != progressColor;
}
