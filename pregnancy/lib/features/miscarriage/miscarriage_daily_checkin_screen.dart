import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

class _Mood {
  const _Mood(this.label, this.emoji, this.color);

  final String label;
  final String emoji;
  final Color color;
}

class _Choice {
  const _Choice(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Physical and emotional daily check-in for miscarriage recovery.
class MiscarriageDailyCheckinScreen extends StatefulWidget {
  const MiscarriageDailyCheckinScreen({
    super.key,
    this.initialMoodIndex,
  });

  /// Optional mood preselected from Mental Wellbeing (saved on Check-in).
  final int? initialMoodIndex;

  @override
  State<MiscarriageDailyCheckinScreen> createState() =>
      _MiscarriageDailyCheckinScreenState();
}

class _MiscarriageDailyCheckinScreenState
    extends State<MiscarriageDailyCheckinScreen> {
  static const _moods = [
    _Mood('Great', '😄', AppColors.iconHealth),
    _Mood('Good', '🙂', AppColors.iconHealth),
    _Mood('Okay', '😐', AppColors.iconMedicine),
    _Mood('Sad', '☹️', AppColors.iconFamily),
    _Mood('Very Sad', '😢', AppColors.iconBaby),
  ];

  static const _bleedingOptions = [
    _Choice('None', Icons.water_drop_outlined),
    _Choice('Light', Icons.water_drop_rounded),
    _Choice('Moderate', Icons.water_drop_outlined),
    _Choice('Heavy', Icons.water_drop_outlined),
  ];

  static const _sleepOptions = [
    _Choice('Poor', Icons.bedtime_outlined),
    _Choice('Okay', Icons.bedtime_outlined),
    _Choice('Good', Icons.bedtime_rounded),
    _Choice('Great', Icons.bedtime_rounded),
  ];

  late int _moodIndex;
  double _painLevel = 4;
  int _bleedingIndex = 1;
  int _energyLevel = 3;
  int _sleepIndex = 2;

  @override
  void initState() {
    super.initState();
    _moodIndex = (widget.initialMoodIndex ?? 1).clamp(0, 4);
  }

  Future<void> _saveCheckIn() async {
    try {
      await UserRepository.instance.saveDailyMoodCheckin(
        journeyId: 'miscarriage_support',
        entry: {
          'moodIndex': _moodIndex.clamp(0, 4),
          'moodLabel': _moods[_moodIndex.clamp(0, 4)].label,
          'pain': _painLevel.round().clamp(0, 10),
          'energy': _energyLevel.clamp(1, 5),
          'sleepIndex': _sleepIndex.clamp(0, 3),
          'sleepLabel': _sleepOptions[_sleepIndex.clamp(0, 3)].label,
          'note': 'bleeding:${_bleedingOptions[_bleedingIndex].label}',
        },
      );
      await UserRepository.instance.setDailyTaskDone(
        journeyId: 'miscarriage_support',
        taskId: 'mood',
        done: true,
      );
    } catch (_) {}
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Your daily check-in has been saved'),
        backgroundColor: AppColors.magenta,
        duration: Duration(seconds: 2),
      ),
    );
    Navigator.of(context).maybePop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 5, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 19,
                    ),
                    color: AppColors.textDark,
                  ),
                  const Expanded(
                    child: Column(
                      children: [
                        Text(
                          'Daily Check-in',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Just 1 minute for you 🌸',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () async {
                      await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now().subtract(
                          const Duration(days: 365),
                        ),
                        lastDate: DateTime.now(),
                      );
                    },
                    icon: const Icon(Icons.calendar_month_outlined, size: 21),
                    color: AppColors.iconFamily,
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 26),
                children: [
                  const _SectionTitle('How are you feeling today?'),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.mistPink),
                    ),
                    child: Row(
                      children: List.generate(_moods.length, (index) {
                        final mood = _moods[index];
                        return Expanded(
                          child: _MoodChoice(
                            mood: mood,
                            selected: _moodIndex == index,
                            onTap: () => setState(() => _moodIndex = index),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const _SectionTitle('Pain Level'),
                  const SizedBox(height: 4),
                  const _SectionSubtitle('How much pain are you feeling?'),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: AppColors.magenta,
                            inactiveTrackColor: AppColors.mistPink,
                            thumbColor: AppColors.white,
                            overlayColor: AppColors.magenta.withValues(
                              alpha: 0.12,
                            ),
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 7,
                            ),
                            trackHeight: 5,
                          ),
                          child: Slider(
                            value: _painLevel,
                            min: 0,
                            max: 10,
                            divisions: 10,
                            onChanged: (value) {
                              setState(() => _painLevel = value);
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 42,
                        child: Text(
                          '${_painLevel.round()}/10',
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),
                  const _SectionTitle('Bleeding Today'),
                  const SizedBox(height: 10),
                  Row(
                    children: List.generate(_bleedingOptions.length, (index) {
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: index == _bleedingOptions.length - 1 ? 0 : 8,
                          ),
                          child: _IconChoiceCard(
                            choice: _bleedingOptions[index],
                            selected: _bleedingIndex == index,
                            selectedColor: AppColors.magenta,
                            onTap: () {
                              setState(() => _bleedingIndex = index);
                            },
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 22),
                  const _SectionTitle('Energy Level'),
                  const SizedBox(height: 4),
                  const _SectionSubtitle('How is your energy today?'),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.mistPink),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: List.generate(5, (index) {
                        final level = index + 1;
                        final active = level <= _energyLevel;
                        return InkWell(
                          onTap: () => setState(() => _energyLevel = level),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Icon(
                              active
                                  ? Icons.battery_full_rounded
                                  : Icons.battery_1_bar_rounded,
                              size: 27,
                              color: active
                                  ? AppColors.iconHealth
                                  : AppColors.iconMedicine.withValues(
                                      alpha: 0.55,
                                    ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 22),
                  const _SectionTitle('Sleep Quality (Last Night)'),
                  const SizedBox(height: 10),
                  Row(
                    children: List.generate(_sleepOptions.length, (index) {
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: index == _sleepOptions.length - 1 ? 0 : 8,
                          ),
                          child: _IconChoiceCard(
                            choice: _sleepOptions[index],
                            selected: _sleepIndex == index,
                            selectedColor: AppColors.iconFamily,
                            onTap: () => setState(() => _sleepIndex = index),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 26),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: _saveCheckIn,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.magenta,
                        foregroundColor: AppColors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Save Check-in',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: AppColors.textDark,
      ),
    );
  }
}

class _SectionSubtitle extends StatelessWidget {
  const _SectionSubtitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        color: AppColors.textMuted,
      ),
    );
  }
}

class _MoodChoice extends StatelessWidget {
  const _MoodChoice({
    required this.mood,
    required this.selected,
    required this.onTap,
  });

  final _Mood mood;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                color: mood.color.withValues(alpha: selected ? 0.22 : 0.12),
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected
                      ? mood.color
                      : mood.color.withValues(alpha: 0.5),
                  width: selected ? 2 : 1,
                ),
              ),
              alignment: Alignment.center,
              child: Text(mood.emoji, style: const TextStyle(fontSize: 20)),
            ),
            const SizedBox(height: 7),
            Text(
              mood.label,
              textAlign: TextAlign.center,
              maxLines: 1,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: selected ? mood.color : AppColors.textDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconChoiceCard extends StatelessWidget {
  const _IconChoiceCard({
    required this.choice,
    required this.selected,
    required this.selectedColor,
    required this.onTap,
  });

  final _Choice choice;
  final bool selected;
  final Color selectedColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 76,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? selectedColor : AppColors.mistPink,
              width: selected ? 1.8 : 1,
            ),
            color: selected
                ? selectedColor.withValues(alpha: 0.08)
                : AppColors.white,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                choice.icon,
                size: 24,
                color: selected ? selectedColor : AppColors.textMuted,
              ),
              const SizedBox(height: 7),
              Text(
                choice.label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: selected ? selectedColor : AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
