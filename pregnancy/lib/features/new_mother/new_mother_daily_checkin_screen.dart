import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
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

/// New mother daily check-in — 5 moods, Firebase-backed. Saves only on button.
class NewMotherDailyCheckinScreen extends StatefulWidget {
  const NewMotherDailyCheckinScreen({
    super.key,
    this.initialMoodIndex,
  });

  /// Optional mood preselected from home strip (not saved until Check-in).
  final int? initialMoodIndex;

  /// Same 5 moods used on mother home.
  static const moods = [
    _Mood('Very low', '😢', Color(0xFF9B7BB8)),
    _Mood('Low', '😔', Color(0xFF8B6BA8)),
    _Mood('Okay', '😐', AppColors.iconMedicine),
    _Mood('Good', '🙂', AppColors.iconHealth),
    _Mood('Great', '😊', AppColors.iconHealth),
  ];

  static List<String> get emojis => [for (final m in moods) m.emoji];

  @override
  State<NewMotherDailyCheckinScreen> createState() =>
      _NewMotherDailyCheckinScreenState();
}

class _NewMotherDailyCheckinScreenState
    extends State<NewMotherDailyCheckinScreen> {
  static const _journeyId = 'new_mother';

  static const _sleepOptions = [
    _Choice('Poor', Icons.bedtime_outlined),
    _Choice('Okay', Icons.bedtime_outlined),
    _Choice('Good', Icons.bedtime_rounded),
    _Choice('Great', Icons.bedtime_rounded),
  ];

  bool _loading = true;
  bool _saving = false;
  int _moodIndex = 2;
  double _painLevel = 2;
  int _energyLevel = 3;
  int _sleepIndex = 2;
  final _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    if (widget.initialMoodIndex != null) {
      _moodIndex = widget.initialMoodIndex!.clamp(0, 4);
    }
    _load();
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await UserRepository.instance.getDailyMoodCheckin(
        journeyId: _journeyId,
      );
      if (!mounted) return;
      if (data != null) {
        setState(() {
          _moodIndex = widget.initialMoodIndex ??
              ((data['moodIndex'] as num?)?.toInt() ?? 2).clamp(0, 4);
          _painLevel =
              ((data['pain'] as num?)?.toDouble() ?? 2).clamp(0, 10);
          _energyLevel = ((data['energy'] as num?)?.toInt() ?? 3).clamp(1, 5);
          _sleepIndex =
              ((data['sleepIndex'] as num?)?.toInt() ?? 2).clamp(0, 3);
          _noteCtrl.text = (data['note'] ?? '').toString();
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _saveCheckIn() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final mood = NewMotherDailyCheckinScreen.moods[_moodIndex];
      await UserRepository.instance.saveDailyMoodCheckin(
        journeyId: _journeyId,
        entry: {
          'moodIndex': _moodIndex,
          'moodLabel': mood.label,
          'pain': _painLevel.round(),
          'energy': _energyLevel,
          'sleepIndex': _sleepIndex,
          'sleepLabel': _sleepOptions[_sleepIndex].label,
          'note': _noteCtrl.text.trim(),
        },
      );
      await UserRepository.instance.setDailyTaskDone(
        journeyId: _journeyId,
        taskId: 'mood',
        done: true,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Check-in saved'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
      Navigator.of(context).pop(_moodIndex);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                                'Just a minute for you',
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
                        const SizedBox(width: 48),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 26),
                      children: [
                        const Text(
                          'How are you feeling today?',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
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
                            children: List.generate(
                              NewMotherDailyCheckinScreen.moods.length,
                              (index) {
                                final mood =
                                    NewMotherDailyCheckinScreen.moods[index];
                                final selected = _moodIndex == index;
                                return Expanded(
                                  child: InkWell(
                                    onTap: () =>
                                        setState(() => _moodIndex = index),
                                    borderRadius: BorderRadius.circular(12),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 5,
                                      ),
                                      child: Column(
                                        children: [
                                          AnimatedContainer(
                                            duration: const Duration(
                                              milliseconds: 160,
                                            ),
                                            width: 42,
                                            height: 42,
                                            decoration: BoxDecoration(
                                              color: mood.color.withValues(
                                                alpha: selected ? 0.22 : 0.12,
                                              ),
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: selected
                                                    ? mood.color
                                                    : mood.color.withValues(
                                                        alpha: 0.45,
                                                      ),
                                                width: selected ? 2 : 1,
                                              ),
                                            ),
                                            alignment: Alignment.center,
                                            child: Text(
                                              mood.emoji,
                                              style: const TextStyle(
                                                fontSize: 22,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            mood.label,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: selected
                                                  ? FontWeight.w800
                                                  : FontWeight.w600,
                                              color: selected
                                                  ? mood.color
                                                  : AppColors.textMuted,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'Energy',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            for (var i = 1; i <= 5; i++) ...[
                              if (i > 1) const SizedBox(width: 8),
                              Expanded(
                                child: InkWell(
                                  onTap: () =>
                                      setState(() => _energyLevel = i),
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _energyLevel == i
                                          ? AppColors.magenta
                                              .withValues(alpha: 0.14)
                                          : AppColors.white,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: _energyLevel == i
                                            ? AppColors.magenta
                                            : AppColors.mistPink,
                                      ),
                                    ),
                                    child: Text(
                                      '$i',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: _energyLevel == i
                                            ? AppColors.magenta
                                            : AppColors.textDark,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'Pain level',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_painLevel.round()} / 10',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textMuted,
                          ),
                        ),
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: AppColors.magenta,
                            inactiveTrackColor: AppColors.mistPink,
                            thumbColor: AppColors.magenta,
                            overlayColor:
                                AppColors.magenta.withValues(alpha: 0.12),
                          ),
                          child: Slider(
                            value: _painLevel,
                            min: 0,
                            max: 10,
                            divisions: 10,
                            onChanged: (v) => setState(() => _painLevel = v),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Sleep last night',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: List.generate(_sleepOptions.length, (i) {
                            final c = _sleepOptions[i];
                            final selected = _sleepIndex == i;
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  left: i == 0 ? 0 : 6,
                                ),
                                child: InkWell(
                                  onTap: () => setState(() => _sleepIndex = i),
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? AppColors.blush
                                          : AppColors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: selected
                                            ? AppColors.magenta
                                            : AppColors.mistPink,
                                      ),
                                    ),
                                    child: Column(
                                      children: [
                                        Icon(
                                          c.icon,
                                          color: selected
                                              ? AppColors.magenta
                                              : AppColors.textMuted,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          c.label,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: selected
                                                ? AppColors.magenta
                                                : AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'Note (optional)',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _noteCtrl,
                          maxLines: 2,
                          decoration: InputDecoration(
                            hintText: 'Anything you want to remember…',
                            filled: true,
                            fillColor: AppColors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.mistPink,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.mistPink,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(
                                color: AppColors.magenta,
                                width: 1.4,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 26),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton(
                            onPressed: _saving ? null : _saveCheckIn,
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.magenta,
                              foregroundColor: AppColors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: _saving
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.white,
                                    ),
                                  )
                                : const Text(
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
