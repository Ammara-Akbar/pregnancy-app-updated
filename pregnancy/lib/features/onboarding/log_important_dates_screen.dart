import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../subscription/choose_plan_screen.dart';

class LogImportantDatesScreen extends StatefulWidget {
  const LogImportantDatesScreen({
    super.key,
    required this.journeyId,
    this.editMode = false,
  });

  final String journeyId;

  /// When true (e.g. opened from Bride home), save updates prefs/Firebase
  /// and pops back instead of continuing to Choose Plan.
  final bool editMode;

  static const routeName = 'log_important_dates';

  bool get showWeddingDate => journeyId == 'bride';

  bool get isMiscarriage => journeyId == 'miscarriage_support';

  @override
  State<LogImportantDatesScreen> createState() =>
      _LogImportantDatesScreenState();
}

class _LogImportantDatesScreenState extends State<LogImportantDatesScreen> {
  static const _navy = Color(0xFF2C3A55);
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
  static const _miscarriageTypes = [
    'Natural',
    'Medically\nmanaged',
    'Surgical\n(D&C)',
  ];
  static const _weekOptions = [
    'Under 6 weeks',
    '6 weeks',
    '7 weeks',
    '8 weeks',
    '9 weeks',
    '10 weeks',
    '11 weeks',
    '12 weeks',
    '13–20 weeks',
    'Over 20 weeks',
  ];

  late DateTime _lastPeriod;
  late DateTime _wedding;
  late DateTime _miscarriageDate;
  String _miscarriageType = 'Natural';
  String _weeks = '8 weeks';

  @override
  void initState() {
    super.initState();
    final prefs = UserPreferences.instance;
    _lastPeriod = prefs.lastPeriodDate ??
        DateTime.now().subtract(const Duration(days: 14));
    _wedding =
        prefs.weddingDate ?? DateTime.now().add(const Duration(days: 208));
    _miscarriageDate = DateTime.now().subtract(const Duration(days: 7));
  }

  String _format(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

  Future<void> _pickDate({
    required DateTime initial,
    required ValueChanged<DateTime> onPicked,
    DateTime? firstDate,
    DateTime? lastDate,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate ?? DateTime(2018),
      lastDate: lastDate ?? DateTime.now().add(const Duration(days: 365 * 3)),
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
    if (picked != null) onPicked(picked);
  }

  Future<void> _continue({required bool save}) async {
    if (save && widget.isMiscarriage && _lastPeriod.isAfter(_miscarriageDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Last period must be before the miscarriage date'),
        ),
      );
      return;
    }

    final prefs = UserPreferences.instance;
    prefs.setJourneyId(widget.journeyId);
    if (save) {
      if (widget.journeyId == 'pregnant') {
        prefs.setLastPeriodDate(_lastPeriod);
      } else {
        prefs.setCycleStartDate(_lastPeriod);
      }
      if (widget.showWeddingDate) {
        prefs.setWeddingDate(_wedding);
      }

      try {
        final isNewMother = widget.journeyId == 'new_mother';
        final estimatedDelivery = isNewMother
            ? _lastPeriod.add(const Duration(days: 280))
            : null;
        await UserRepository.instance.saveJourneyDates(
          journeyId: widget.journeyId,
          lastPeriodDate:
              widget.journeyId == 'pregnant' ? _lastPeriod : null,
          cycleStartDate:
              widget.journeyId == 'pregnant' ? null : _lastPeriod,
          weddingDate: widget.showWeddingDate ? _wedding : null,
          miscarriageDate: widget.isMiscarriage ? _miscarriageDate : null,
          miscarriageType: widget.isMiscarriage
              ? _miscarriageType.replaceAll('\n', ' ')
              : null,
          pregnancyWeeksAtLoss: widget.isMiscarriage ? _weeks : null,
          deliveryDate: estimatedDelivery,
        );
      } catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(UserRepository.instance.messageFor(error))),
        );
        return;
      }
    } else {
      // Skip: do not invent or keep placeholder dates on later screens.
      if (widget.journeyId == 'pregnant') {
        prefs.clearPregnancyDates();
      }
      if (widget.showWeddingDate) {
        prefs.clearWeddingDate();
      }
    }

    if (!mounted) return;

    if (widget.editMode) {
      if (save) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Important dates updated')),
        );
        Navigator.of(context).pop(true);
      } else {
        Navigator.of(context).maybePop();
      }
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: ChoosePlanScreen.routeName),
        builder: (_) => ChoosePlanScreen(journeyId: widget.journeyId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8FA),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: const Icon(Icons.arrow_back_rounded, color: _navy),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Log Your Important Dates',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: _navy,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.isMiscarriage
                        ? 'These dates help us personalize your recovery guidance.'
                        : 'These dates help us guide and remind you every step of your journey.',
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.4,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (widget.isMiscarriage) ...[
                    _DateCard(
                      icon: Icons.water_drop_rounded,
                      title: 'Last Period Start Date',
                      subtitle: 'Helps us understand your cycle timeline',
                      dateLabel: _format(_lastPeriod),
                      onTap: () => _pickDate(
                        initial: _lastPeriod,
                        lastDate: DateTime.now(),
                        onPicked: (d) => setState(() => _lastPeriod = d),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _DateCard(
                      icon: Icons.favorite_outline_rounded,
                      title: 'Miscarriage Date',
                      subtitle: 'Helps us time your recovery guidance',
                      dateLabel: _format(_miscarriageDate),
                      onTap: () => _pickDate(
                        initial: _miscarriageDate,
                        firstDate: DateTime(2015),
                        lastDate: DateTime.now(),
                        onPicked: (d) => setState(() => _miscarriageDate = d),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _MiscarriageTypeCard(
                      selected: _miscarriageType,
                      types: _miscarriageTypes,
                      onSelected: (type) =>
                          setState(() => _miscarriageType = type),
                    ),
                    const SizedBox(height: 14),
                    _WeeksDropdownCard(
                      value: _weeks,
                      options: _weekOptions,
                      onChanged: (value) => setState(() => _weeks = value),
                    ),
                  ] else ...[
                    _DateCard(
                      icon: Icons.water_drop_rounded,
                      title: 'Last Period Start Date',
                      subtitle: 'Helps us track your cycle and ovulation',
                      dateLabel: _format(_lastPeriod),
                      onTap: () => _pickDate(
                        initial: _lastPeriod,
                        lastDate: DateTime.now(),
                        onPicked: (d) => setState(() => _lastPeriod = d),
                      ),
                    ),
                    if (widget.showWeddingDate) ...[
                      const SizedBox(height: 14),
                      _DateCard(
                        icon: Icons.favorite_rounded,
                        title: 'Wedding Date',
                        subtitle: "Let's count down to your beautiful day!",
                        dateLabel: _format(_wedding),
                        onTap: () => _pickDate(
                          initial: _wedding,
                          firstDate: widget.editMode
                              ? DateTime(2020)
                              : DateTime.now(),
                          onPicked: (d) => setState(() => _wedding = d),
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 28),
                  const Text(
                    'Why we need these dates?',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: _navy,
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (widget.isMiscarriage) ...[
                    const _WhyRow(
                      icon: Icons.notifications_none_rounded,
                      text: 'Personalized recovery insights & reminders',
                    ),
                    const SizedBox(height: 12),
                    const _WhyRow(
                      icon: Icons.favorite_border_rounded,
                      text: 'Gentle guidance matched to your timeline',
                    ),
                    const SizedBox(height: 12),
                    const _WhyRow(
                      icon: Icons.lock_outline_rounded,
                      text: 'Your information stays private and secure',
                    ),
                  ] else ...[
                    const _WhyRow(
                      icon: Icons.notifications_none_rounded,
                      text: 'Personalized insights & reminders',
                    ),
                    const SizedBox(height: 12),
                    const _WhyRow(
                      icon: Icons.hourglass_empty_rounded,
                      text: 'Better cycle & ovulation tracking',
                    ),
                    if (widget.showWeddingDate) ...[
                      const SizedBox(height: 12),
                      const _WhyRow(
                        icon: Icons.diamond_outlined,
                        text: 'Special tips for your big day',
                      ),
                    ],
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => _continue(save: true),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.burgundyDeep,
                        foregroundColor: AppColors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        widget.editMode ? 'Save Dates' : 'Save & Continue',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: () => _continue(save: false),
                    child: Text(
                      widget.editMode ? 'Cancel' : 'Skip for Now',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _navy,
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

class _DateCard extends StatelessWidget {
  const _DateCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.dateLabel,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String dateLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF0E4EA)),
        boxShadow: [
          BoxShadow(
            color: AppColors.magenta.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.blush.withValues(alpha: 0.7),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.magenta, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2C3A55),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8FA),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.mistPink),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: AppColors.magenta,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      dateLabel,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF2C3A55),
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.skipGrey,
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

class _MiscarriageTypeCard extends StatelessWidget {
  const _MiscarriageTypeCard({
    required this.selected,
    required this.types,
    required this.onSelected,
  });

  final String selected;
  final List<String> types;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF0E4EA)),
        boxShadow: [
          BoxShadow(
            color: AppColors.magenta.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Type of Miscarriage',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF2C3A55),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(types.length, (index) {
              final type = types[index];
              final isSelected = selected == type;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    right: index == types.length - 1 ? 0 : 9,
                  ),
                  child: InkWell(
                    onTap: () => onSelected(type),
                    borderRadius: BorderRadius.circular(13),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 70,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.softPink
                            : AppColors.white,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.magenta
                              : AppColors.mistPink,
                          width: isSelected ? 1.6 : 1,
                        ),
                      ),
                      child: Text(
                        type,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.25,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? AppColors.magenta
                              : const Color(0xFF2C3A55),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _WeeksDropdownCard extends StatelessWidget {
  const _WeeksDropdownCard({
    required this.value,
    required this.options,
    required this.onChanged,
  });

  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF0E4EA)),
        boxShadow: [
          BoxShadow(
            color: AppColors.magenta.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'How far were you in pregnancy?',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF2C3A55),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8FA),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.mistPink),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                isExpanded: true,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: Color(0xFF2C3A55),
                ),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF2C3A55),
                ),
                items: options
                    .map(
                      (option) => DropdownMenuItem(
                        value: option,
                        child: Text(option),
                      ),
                    )
                    .toList(),
                onChanged: (next) {
                  if (next != null) onChanged(next);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WhyRow extends StatelessWidget {
  const _WhyRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.iconFamily),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2C3A55),
            ),
          ),
        ),
      ],
    );
  }
}
