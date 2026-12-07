import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'new_mother_pp_exercise_details_screen.dart';
import 'new_mother_pp_progress_screen.dart';
import 'new_mother_pp_tips_screen.dart';

/// Beginner Recovery exercise list + cool down.
class NewMotherPpBeginnerExercisesScreen extends StatelessWidget {
  const NewMotherPpBeginnerExercisesScreen({super.key});

  static const _detailExercises = <PpExerciseItem>[
    PpExerciseItem(
      id: 'pf_breathe',
      title: 'Deep Breathing',
      subtitle: 'Calm breath to soften belly and pelvic floor.',
      imageAsset: 'assets/images/new_mother_pp_ex1.png',
      durationLabel: '1 min',
      intensity: 'Very gentle',
      focus: 'Breath',
      repsLabel: '6–8 breaths',
      steps: [
        'Sit or lie comfortably.',
        'Inhale softly into the ribs.',
        'Exhale and let the belly and pelvic floor soften.',
      ],
      benefits: [
        'Reduces tension',
        'Safe starting point after birth',
      ],
    ),
    PpExerciseItem(
      id: 'pf_activate',
      title: 'Pelvic Floor Activation',
      subtitle: 'Gentle squeeze and full release.',
      imageAsset: 'assets/images/new_mother_pp_ex2.png',
      durationLabel: '2 min',
      intensity: 'Gentle',
      focus: 'Pelvic floor',
      repsLabel: '8 squeezes',
      steps: [
        'Squeeze lightly for 3–5 seconds.',
        'Fully release for several breaths.',
        'Don’t squeeze your bum or hold your breath.',
      ],
      benefits: [
        'Rebuilds awareness',
        'Supports bladder control over time',
      ],
    ),
    PpExerciseItem(
      id: 'pf_catcow',
      title: 'Cat & Cow Stretch',
      subtitle: 'Slow spine mobility with your breath.',
      imageAsset: 'assets/images/new_mother_pp_ex3.png',
      durationLabel: '2 min',
      intensity: 'Gentle',
      focus: 'Mobility',
      repsLabel: '8–10 rounds',
      steps: [
        'On hands and knees, inhale and soften the belly.',
        'Exhale and round gently.',
        'Keep the range small and comfortable.',
      ],
      benefits: [
        'Eases back stiffness',
        'Gently wakes the core',
      ],
    ),
    PpExerciseItem(
      id: 'pf_bridge',
      title: 'Bridge Pose',
      subtitle: 'Small hip lifts if comfortable.',
      imageAsset: 'assets/images/new_mother_pp_ex4.png',
      durationLabel: '2 min',
      intensity: 'Light',
      focus: 'Glutes & core',
      repsLabel: '6–8 lifts',
      steps: [
        'Knees bent, feet flat.',
        'Exhale and lift hips a little.',
        'Lower slowly. Skip if it feels heavy.',
      ],
      benefits: [
        'Supports hips for walking',
        'Builds everyday strength',
      ],
    ),
    PpExerciseItem(
      id: 'pf_side',
      title: 'Seated Side Stretch',
      subtitle: 'Open tight sides from feeding posture.',
      imageAsset: 'assets/images/new_mother_pp_ex5.png',
      durationLabel: '1 min',
      intensity: 'Very gentle',
      focus: 'Stretch',
      repsLabel: '3 each side',
      steps: [
        'Sit tall and reach one arm up.',
        'Lean gently and breathe into your side.',
        'Switch sides.',
      ],
      benefits: [
        'Relieves rib and shoulder tightness',
        'Quick energy lift',
      ],
    ),
    PpExerciseItem(
      id: 'pf_relax',
      title: "Relaxation Pose (Child's Pose)",
      subtitle: 'Rest and fully release.',
      imageAsset: 'assets/images/new_mother_pp_ex6.png',
      durationLabel: '2 min',
      intensity: 'Rest',
      focus: 'Recovery',
      repsLabel: 'Rest breaths',
      steps: [
        'Knees wide if comfortable, fold forward.',
        'Soften jaw, belly, and pelvic floor.',
        'Come up slowly.',
      ],
      benefits: [
        'Balances squeeze work with release',
        'Calms the nervous system',
      ],
    ),
  ];

  static List<(String, String, String)> get _exercises => [
        for (final e in _detailExercises)
          (e.title, e.durationLabel, e.imageAsset),
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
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
                      'Beginner Recovery',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const NewMotherPpProgressScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.bookmark_border_rounded),
                    color: AppColors.textDark,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '6 Exercises',
                          style: TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const NewMotherPpTipsScreen(),
                            ),
                          );
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.magenta,
                          padding: EdgeInsets.zero,
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Tips & Precautions',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < _exercises.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    _ExerciseCard(
                      number: i + 1,
                      title: _exercises[i].$1,
                      duration: _exercises[i].$2,
                      imageAsset: _exercises[i].$3,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => NewMotherPpExerciseDetailsScreen(
                              exercises: _detailExercises,
                              initialIndex: i,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE8F5),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFD8CFE8)),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Cool Down',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textDark,
                                ),
                              ),
                              SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.schedule_rounded,
                                    size: 14,
                                    color: AppColors.textMuted,
                                  ),
                                  SizedBox(width: 4),
                                  Text(
                                    '2 min',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Image.asset(
                          'assets/images/new_mother_pp_cooldown.png',
                          width: 64,
                          height: 64,
                          fit: BoxFit.contain,
                          errorBuilder: (_, error, stack) => const Icon(
                            Icons.self_improvement_rounded,
                            color: AppColors.iconBaby,
                            size: 40,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => NewMotherPpExerciseDetailsScreen(
                          exercises: _detailExercises,
                          initialIndex: 0,
                        ),
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 26),
                  label: const Text(
                    'Start Workout',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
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

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({
    required this.number,
    required this.title,
    required this.duration,
    required this.imageAsset,
    required this.onTap,
  });

  final int number;
  final String title;
  final String duration;
  final String imageAsset;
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
      padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.mistPink.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: AppColors.magenta.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: const BoxDecoration(
              color: AppColors.magenta,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '$number',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.white,
              ),
            ),
          ),
          const SizedBox(width: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: ColoredBox(
              color: AppColors.blush,
              child: Image.asset(
                imageAsset,
                width: 54,
                height: 54,
                fit: BoxFit.contain,
                errorBuilder: (_, error, stack) => const SizedBox(
                  width: 54,
                  height: 54,
                  child: Icon(
                    Icons.self_improvement_rounded,
                    color: AppColors.magenta,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      duration,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.skipGrey),
        ],
      ),
        ),
      ),
    );
  }
}
