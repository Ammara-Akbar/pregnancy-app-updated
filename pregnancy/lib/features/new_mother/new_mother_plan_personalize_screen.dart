import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/signed_up_user_name.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../subscription/review_confirm_screen.dart';
import '../subscription/subscription_plan.dart';

class NewMotherPlanPersonalizeScreen extends StatefulWidget {
  const NewMotherPlanPersonalizeScreen({
    super.key,
    required this.selectedPlan,
    this.yearly = false,
  });

  final SubscriptionPlan selectedPlan;
  final bool yearly;

  @override
  State<NewMotherPlanPersonalizeScreen> createState() =>
      _NewMotherPlanPersonalizeScreenState();
}

class _NewMotherPlanPersonalizeScreenState
    extends State<NewMotherPlanPersonalizeScreen> {
  final _nameController = TextEditingController();
  final _babyNameController = TextEditingController();
  String _deliveryType = 'Normal Delivery';
  String _breastfeeding = 'Yes';
  String _medicalCondition = 'No';
  int _moodIndex = 0;
  bool _saving = false;

  /// Naegele's rule: estimated delivery = last period start + 280 days.
  static DateTime estimatedDeliveryFromPeriod(DateTime lastPeriod) {
    final clean = DateTime(lastPeriod.year, lastPeriod.month, lastPeriod.day);
    return clean.add(const Duration(days: 280));
  }

  DateTime get _deliveryDate {
    final lastPeriod = UserPreferences.instance.lastPeriodDate ??
        DateTime.now().subtract(const Duration(days: 14));
    return estimatedDeliveryFromPeriod(lastPeriod);
  }

  static const _deliveryTypes = [
    'Normal Delivery',
    'C-Section',
    'Assisted Delivery',
  ];

  static const _breastfeedingOptions = ['Yes', 'No', 'Mixed Feeding'];

  static const _medicalOptions = [
    'No',
    'Diabetes',
    'Hypertension',
    'Anemia',
    'Other',
  ];

  static const _moods = [
    (Icons.sentiment_very_satisfied_rounded, 'Good', Color(0xFF4CAF7A)),
    (Icons.sentiment_satisfied_rounded, 'Okay', Color(0xFFFFA726)),
    (Icons.sentiment_neutral_rounded, 'Tired', Color(0xFFFF8A65)),
    (Icons.sentiment_dissatisfied_rounded, 'Struggling', Color(0xFFEF5350)),
  ];

  @override
  void initState() {
    super.initState();
    _loadSignedUpName();
  }

  Future<void> _loadSignedUpName() async {
    final name = await resolveSignedUpDisplayName();
    if (!mounted || name.isEmpty) return;
    setState(() => _nameController.text = name);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _babyNameController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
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
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Future<void> _pickOption({
    required String title,
    required List<String> options,
    required String current,
    required ValueChanged<String> onSelected,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2C3A55),
                  ),
                ),
              ),
              for (final option in options)
                ListTile(
                  title: Text(option),
                  trailing: option == current
                      ? const Icon(Icons.check, color: AppColors.magenta)
                      : null,
                  onTap: () {
                    onSelected(option);
                    Navigator.pop(context);
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _continue() async {
    if (_saving) return;
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your name')),
      );
      return;
    }
    final babyName = _babyNameController.text.trim();
    if (babyName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter baby name')),
      );
      return;
    }

    final fullName = _nameController.text.trim();
    final deliveryDate = _deliveryDate;
    final days =
        DateTime.now().difference(deliveryDate).inDays.clamp(1, 365);
    final personalize = <String, dynamic>{
      'deliveryDate': Timestamp.fromDate(deliveryDate),
      'estimatedFromLastPeriod': true,
      'deliveryType': _deliveryType,
      'breastfeeding': _breastfeeding,
      'medicalCondition': _medicalCondition,
      'mood': _moods[_moodIndex].$2,
      'babyName': babyName,
      'daysPostpartum': days,
      'region': UserPreferences.instance.isDesi ? 'desi' : 'international',
    };

    setState(() => _saving = true);
    try {
      await UserRepository.instance.saveJourneyDates(
        journeyId: 'new_mother',
        deliveryDate: deliveryDate,
      );
      await UserRepository.instance.savePersonalize(
        journeyId: 'new_mother',
        personalize: personalize,
        displayName: fullName,
        daysPostpartum: days,
        babyName: babyName,
      );
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ReviewConfirmScreen(
            journeyId: 'new_mother',
            selectedPlan: widget.selectedPlan,
            yearly: widget.yearly,
            userName: fullName,
            daysPostpartum: days,
            babyName: babyName,
            personalize: personalize,
          ),
        ),
      );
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
      backgroundColor: const Color(0xFFFFF8FA),
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: Color(0xFF2C3A55),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
                child: Column(
                  children: [
                    const Text.rich(
                      TextSpan(
                        text: "Let's ",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2C3A55),
                        ),
                        children: [
                          TextSpan(
                            text: 'personalize your plan',
                            style: TextStyle(color: AppColors.magenta),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Answer a few questions to get a plan perfect for you.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textMuted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 28),
                    _LabeledField(
                      label: 'Your Name',
                      child: TextField(
                        controller: _nameController,
                        style: _valueStyle,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    _LabeledField(
                      label: "Baby's Name",
                      child: TextField(
                        controller: _babyNameController,
                        textCapitalization: TextCapitalization.words,
                        style: _valueStyle,
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          hintText: 'Enter baby name',
                          hintStyle: _valueStyle.copyWith(
                            color: AppColors.skipGrey,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    AnimatedBuilder(
                      animation: UserPreferences.instance,
                      builder: (context, _) {
                        return _LabeledField(
                          label: 'Estimated Date of Delivery',
                          trailing: const Icon(
                            Icons.lock_outline_rounded,
                            size: 18,
                            color: AppColors.skipGrey,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _formatDate(_deliveryDate),
                                style: _valueStyle,
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Based on your last period start date',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: AppColors.textMuted,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    _LabeledField(
                      label: 'Delivery Type',
                      onTap: () => _pickOption(
                        title: 'Delivery Type',
                        options: _deliveryTypes,
                        current: _deliveryType,
                        onSelected: (v) => setState(() => _deliveryType = v),
                      ),
                      trailing: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.skipGrey,
                      ),
                      child: Text(_deliveryType, style: _valueStyle),
                    ),
                    const SizedBox(height: 14),
                    _LabeledField(
                      label: 'Are you breastfeeding?',
                      onTap: () => _pickOption(
                        title: 'Breastfeeding',
                        options: _breastfeedingOptions,
                        current: _breastfeeding,
                        onSelected: (v) => setState(() => _breastfeeding = v),
                      ),
                      trailing: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.skipGrey,
                      ),
                      child: Text(_breastfeeding, style: _valueStyle),
                    ),
                    const SizedBox(height: 14),
                    _LabeledField(
                      label: 'Any medical condition?',
                      onTap: () => _pickOption(
                        title: 'Medical condition',
                        options: _medicalOptions,
                        current: _medicalCondition,
                        onSelected: (v) =>
                            setState(() => _medicalCondition = v),
                      ),
                      trailing: const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: AppColors.skipGrey,
                      ),
                      child: Text(_medicalCondition, style: _valueStyle),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.mistPink),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'How is your mood today?',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              for (var i = 0; i < _moods.length; i++)
                                GestureDetector(
                                  onTap: () => setState(() => _moodIndex = i),
                                  child: Column(
                                    children: [
                                      AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 180),
                                        width: 52,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: _moods[i].$3.withValues(
                                            alpha: _moodIndex == i ? 0.2 : 0.1,
                                          ),
                                          border: Border.all(
                                            color: _moodIndex == i
                                                ? _moods[i].$3
                                                : Colors.transparent,
                                            width: 2,
                                          ),
                                        ),
                                        child: Icon(
                                          _moods[i].$1,
                                          color: _moods[i].$3,
                                          size: 28,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        _moods[i].$2,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: _moodIndex == i
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: _moodIndex == i
                                              ? _moods[i].$3
                                              : AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.blush,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Why we ask this?',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.burgundyDeep,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'This helps us create a plan tailored to your recovery and your baby\'s needs.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textMuted,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.burgundyDeep.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.verified_user_rounded,
                              color: AppColors.burgundyDeep,
                              size: 26,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                24,
                8,
                24,
                8 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _continue,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.burgundyDeep,
                        foregroundColor: AppColors.white,
                        disabledBackgroundColor: AppColors.mistPink,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: _saving
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  AppColors.white,
                                ),
                              ),
                            )
                          : const Text('Continue'),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const _StepDots(activeIndex: 4, count: 5),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _valueStyle = TextStyle(
  fontSize: 15.5,
  fontWeight: FontWeight.w600,
  color: Color(0xFF2C3A55),
);

class _LabeledField extends StatelessWidget {
  const _LabeledField({
    required this.label,
    required this.child,
    this.onTap,
    this.trailing,
  });

  final String label;
  final Widget child;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    child,
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class _StepDots extends StatelessWidget {
  const _StepDots({required this.activeIndex, required this.count});

  final int activeIndex;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final active = i == activeIndex;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: active ? 9 : 7,
          height: active ? 9 : 7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? AppColors.magenta : AppColors.ringPink,
          ),
        );
      }),
    );
  }
}
