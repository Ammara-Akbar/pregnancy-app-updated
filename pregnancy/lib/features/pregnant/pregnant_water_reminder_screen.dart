import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/reminder_notification_service.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

class PregnantWaterReminderScreen extends StatefulWidget {
  const PregnantWaterReminderScreen({
    super.key,
    this.journeyId,
  });

  final String? journeyId;

  @override
  State<PregnantWaterReminderScreen> createState() =>
      _PregnantWaterReminderScreenState();
}

class _PregnantWaterReminderScreenState
    extends State<PregnantWaterReminderScreen> {
  bool _loading = true;
  bool _saving = false;

  int _glasses = 8;
  TimeOfDay _startTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 22, minute: 0);
  String _frequency = '1 Hour';
  String _glassSize = '250 ml (1 cup)';
  bool _remindersEnabled = true;
  List<int> _days = const [1, 2, 3, 4, 5, 6, 7];

  static const _frequencies = [
    '30 Minutes',
    '1 Hour',
    '2 Hours',
    '3 Hours',
  ];

  static const _glassSizes = [
    '200 ml',
    '250 ml (1 cup)',
    '300 ml',
    '500 ml (bottle)',
  ];

  String get _journeyId =>
      widget.journeyId ??
      UserPreferences.instance.journeyId ??
      'bride';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final settings = await UserRepository.instance.getWaterSettings(
        journeyId: _journeyId,
      );
      if (!mounted) return;
      setState(() {
        _glasses = (settings['goalGlasses'] as num?)?.toInt() ?? 8;
        _startTime = TimeOfDay(
          hour: (settings['startHour'] as num?)?.toInt() ?? 8,
          minute: (settings['startMinute'] as num?)?.toInt() ?? 0,
        );
        _endTime = TimeOfDay(
          hour: (settings['endHour'] as num?)?.toInt() ?? 22,
          minute: (settings['endMinute'] as num?)?.toInt() ?? 0,
        );
        _frequency = settings['frequency']?.toString() ?? '1 Hour';
        _glassSize = settings['glassSize']?.toString() ?? '250 ml (1 cup)';
        _remindersEnabled = settings['remindersEnabled'] != false;
        final rawDays = settings['days'];
        if (rawDays is List && rawDays.isNotEmpty) {
          _days = [
            for (final d in rawDays)
              if (d is num && d >= 1 && d <= 7) d.toInt(),
          ];
          if (_days.isEmpty) _days = const [1, 2, 3, 4, 5, 6, 7];
        } else {
          _days = const [1, 2, 3, 4, 5, 6, 7];
        }
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _pickTime({required bool isStart}) async {
    final initial = isStart ? _startTime : _endTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startTime = picked;
      } else {
        _endTime = picked;
      }
    });
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  void _showOptionSheet({
    required String title,
    required List<String> options,
    required String selected,
    required ValueChanged<String> onSelected,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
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
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 10),
                for (final option in options)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      option,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: option == selected
                            ? AppColors.magenta
                            : AppColors.textDark,
                      ),
                    ),
                    trailing: option == selected
                        ? const Icon(
                            Icons.check_rounded,
                            color: AppColors.magenta,
                          )
                        : null,
                    onTap: () {
                      onSelected(option);
                      Navigator.pop(context);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await UserRepository.instance.saveWaterSettings(
        journeyId: _journeyId,
        settings: {
          'goalGlasses': _glasses,
          'startHour': _startTime.hour,
          'startMinute': _startTime.minute,
          'endHour': _endTime.hour,
          'endMinute': _endTime.minute,
          'frequency': _frequency,
          'glassSize': _glassSize,
          'remindersEnabled': _remindersEnabled,
          'days': _days,
          'updatedAtMs': DateTime.now().millisecondsSinceEpoch,
        },
      );
      final scheduled =
          await ReminderNotificationService.instance.syncFromRepository(
        journeyId: _journeyId,
      );
      try {
        await UserRepository.instance.syncJourneyNotificationsInbox(
          journeyId: _journeyId,
        );
      } catch (_) {}
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _remindersEnabled
                ? 'Saved: $_glasses glasses, every $_frequency'
                    '${scheduled > 0 ? ' · $scheduled phone alerts set' : ''}'
                : 'Water settings saved (reminders off)',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      appBar: AppBar(
        backgroundColor: AppColors.softPink,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        centerTitle: true,
        title: const Text(
          'Set Water Reminder',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.magenta),
            )
          : SafeArea(
              top: false,
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                      children: [
                        Center(
                          child: Image.asset(
                            'assets/images/water_reminder_hero.png',
                            width: 150,
                            height: 140,
                            fit: BoxFit.contain,
                            errorBuilder: (_, error, stack) => const Icon(
                              Icons.water_drop_rounded,
                              size: 90,
                              color: AppColors.iconBlue,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Let's build a healthy habit",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "We'll remind you to drink water throughout the day.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.5,
                            height: 1.4,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 22),
                        _SectionCard(
                          child: SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Enable reminders',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                            subtitle: const Text(
                              'Saved with your account (in-app schedule)',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.textMuted,
                              ),
                            ),
                            value: _remindersEnabled,
                            activeThumbColor: AppColors.magenta,
                            onChanged: (v) =>
                                setState(() => _remindersEnabled = v),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _SectionCard(
                          child: Column(
                            children: [
                              const _SectionTitle(
                                icon: Icons.water_drop_rounded,
                                iconColor: AppColors.iconBlue,
                                title: 'Daily Goal',
                              ),
                              const SizedBox(height: 18),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _RoundIconButton(
                                    icon: Icons.remove_rounded,
                                    onTap: () {
                                      if (_glasses > 1) {
                                        setState(() => _glasses -= 1);
                                      }
                                    },
                                  ),
                                  const SizedBox(width: 28),
                                  Column(
                                    children: [
                                      Text(
                                        '$_glasses',
                                        style: const TextStyle(
                                          fontSize: 42,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textDark,
                                          height: 1,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      const Text(
                                        'Glasses per day',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 28),
                                  _RoundIconButton(
                                    icon: Icons.add_rounded,
                                    onTap: () {
                                      if (_glasses < 20) {
                                        setState(() => _glasses += 1);
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _SectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _SectionTitle(
                                icon: Icons.notifications_none_rounded,
                                iconColor: AppColors.iconFamily,
                                title: 'Reminder Schedule',
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: _TimeField(
                                      label: 'Start Time',
                                      value: _formatTime(_startTime),
                                      accent: false,
                                      onTap: () => _pickTime(isStart: true),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _TimeField(
                                      label: 'End Time',
                                      value: _formatTime(_endTime),
                                      accent: true,
                                      onTap: () => _pickTime(isStart: false),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Remind Me Every',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _DropdownField(
                                value: _frequency,
                                onTap: () => _showOptionSheet(
                                  title: 'Remind Me Every',
                                  options: _frequencies,
                                  selected: _frequency,
                                  onSelected: (value) =>
                                      setState(() => _frequency = value),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        _SectionCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _SectionTitle(
                                icon: Icons.local_drink_outlined,
                                iconColor: AppColors.iconFamily,
                                title: 'Glass Size',
                              ),
                              const SizedBox(height: 14),
                              _DropdownField(
                                value: _glassSize,
                                onTap: () => _showOptionSheet(
                                  title: 'Glass Size',
                                  options: _glassSizes,
                                  selected: _glassSize,
                                  onSelected: (value) =>
                                      setState(() => _glassSize = value),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: FilledButton(
                        onPressed: _saving ? null : _save,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.magenta,
                          foregroundColor: AppColors.white,
                          disabledBackgroundColor:
                              AppColors.magenta.withValues(alpha: 0.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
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
                            : const Text('Save'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.mistPink.withValues(alpha: 0.7)),
        boxShadow: [
          BoxShadow(
            color: AppColors.magenta.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({
    required this.icon,
    required this.iconColor,
    required this.title,
  });

  final IconData icon;
  final Color iconColor;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: iconColor, size: 22),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
          ),
        ),
      ],
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.mistPink, width: 1.5),
          ),
          child: Icon(icon, color: AppColors.magenta, size: 24),
        ),
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({
    required this.label,
    required this.value,
    required this.accent,
    required this.onTap,
  });

  final String label;
  final String value;
  final bool accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: accent ? AppColors.magenta : AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: accent ? AppColors.magenta : AppColors.textDark,
            ),
          ),
        ],
      ),
    );
  }
}

class _DropdownField extends StatelessWidget {
  const _DropdownField({required this.value, required this.onTap});

  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.softPink,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
