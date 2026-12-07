import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/signed_up_user_name.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/content_region_picker.dart';
import '../subscription/review_confirm_screen.dart';
import '../subscription/subscription_plan.dart';

class BridePlanPersonalizeScreen extends StatefulWidget {
  const BridePlanPersonalizeScreen({
    super.key,
    required this.selectedPlan,
    this.yearly = false,
  });

  final SubscriptionPlan selectedPlan;
  final bool yearly;

  @override
  State<BridePlanPersonalizeScreen> createState() =>
      _BridePlanPersonalizeScreenState();
}

class _BridePlanPersonalizeScreenState
    extends State<BridePlanPersonalizeScreen> {
  final _nameController = TextEditingController();
  DateTime? _dob;
  int? _heightCm;
  int? _weightKg;
  bool _saving = false;

  DateTime? get _weddingDate => UserPreferences.instance.weddingDate;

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
    super.dispose();
  }

  String get _heightLabel {
    final height = _heightCm;
    if (height == null) return 'Select height';
    final totalInches = (height / 2.54).round();
    final feet = totalInches ~/ 12;
    final inches = totalInches % 12;
    return '$feet ft $inches in ($height cm)';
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

  Future<void> _pickDate({
    required DateTime? current,
    required ValueChanged<DateTime> onPicked,
    DateTime? firstDate,
    DateTime? lastDate,
  }) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime(2000, 1, 1),
      firstDate: firstDate ?? DateTime(1950),
      lastDate: lastDate ?? DateTime(now.year + 10),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.burgundyDeep,
              onPrimary: AppColors.white,
              surface: AppColors.white,
              onSurface: Color(0xFF2C3A55),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) onPicked(picked);
  }

  Future<void> _pickHeight() async {
    var temp = _heightCm ?? 160;
    await showModalBottomSheet<int>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.ringPink,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Select height',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF2C3A55),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    () {
                      final totalInches = (temp / 2.54).round();
                      final feet = totalInches ~/ 12;
                      final inches = totalInches % 12;
                      return '$feet ft $inches in ($temp cm)';
                    }(),
                    style: const TextStyle(
                      color: AppColors.magenta,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Slider(
                    value: temp.toDouble(),
                    min: 120,
                    max: 200,
                    divisions: 80,
                    activeColor: AppColors.burgundyDeep,
                    onChanged: (v) => setModalState(() => temp = v.round()),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context, temp);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.burgundyDeep,
                        foregroundColor: AppColors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Done'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).then((value) {
      if (!mounted || value == null) return;
      setState(() => _heightCm = value);
    });
  }

  Future<void> _pickWeight() async {
    final controller = TextEditingController(
      text: _weightKg == null ? '' : '$_weightKg',
    );
    final result = await showDialog<int>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Current weight (kg)'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            autofocus: true,
            decoration: const InputDecoration(
              hintText: 'e.g. 68',
              suffixText: 'kg',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                final value = int.tryParse(controller.text);
                if (value != null && value > 0 && value < 300) {
                  Navigator.pop(context, value);
                }
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    // Dispose after the dialog route has fully cleaned up.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.dispose();
    });
    if (!mounted || result == null) return;
    setState(() => _weightKg = result);
  }

  Future<void> _continue() async {
    if (_saving) return;
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your name')),
      );
      return;
    }
    if (_dob == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your date of birth')),
      );
      return;
    }
    if (_heightCm == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select your height')),
      );
      return;
    }
    if (_weightKg == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your current weight')),
      );
      return;
    }

    // Always use the wedding date saved on Log Important Dates.
    final weddingDate = UserPreferences.instance.weddingDate;

    final fullName = _nameController.text.trim();
    final personalize = <String, dynamic>{
      'dob': Timestamp.fromDate(_dob!),
      if (weddingDate != null) 'weddingDate': Timestamp.fromDate(weddingDate),
      'heightCm': _heightCm,
      'weightKg': _weightKg,
      'region': UserPreferences.instance.isDesi ? 'desi' : 'international',
    };

    setState(() => _saving = true);
    try {
      if (weddingDate != null) {
        await UserRepository.instance.saveJourneyDates(
          journeyId: 'bride',
          weddingDate: weddingDate,
        );
      }
      await UserRepository.instance.savePersonalize(
        journeyId: 'bride',
        personalize: personalize,
        displayName: fullName,
      );
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ReviewConfirmScreen(
            journeyId: 'bride',
            selectedPlan: widget.selectedPlan,
            yearly: widget.yearly,
            userName: fullName,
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
                        text: "Let's personalize ",
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF2C3A55),
                          fontFamily: 'sans-serif',
                        ),
                        children: [
                          TextSpan(
                            text: 'your plan',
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
                        fontFamily: 'sans-serif',
                      ),
                    ),
                    const SizedBox(height: 28),
                    const ContentRegionPicker(compact: true),
                    const SizedBox(height: 18),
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
                      label: 'Date of Birth',
                      onTap: () => _pickDate(
                        current: _dob,
                        lastDate: DateTime.now(),
                        onPicked: (d) => setState(() => _dob = d),
                      ),
                      trailing: const Icon(
                        Icons.calendar_today_outlined,
                        size: 18,
                        color: AppColors.skipGrey,
                      ),
                      child: Text(
                        _dob == null ? 'Select date' : _formatDate(_dob!),
                        style: _dob == null ? _placeholderStyle : _valueStyle,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _LabeledField(
                      label: 'Height',
                      onTap: _pickHeight,
                      child: Text(
                        _heightLabel,
                        style: _heightCm == null
                            ? _placeholderStyle
                            : _valueStyle,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _LabeledField(
                      label: 'Current Weight',
                      onTap: _pickWeight,
                      child: Text(
                        _weightKg == null ? 'Enter weight' : '$_weightKg kg',
                        style: _weightKg == null
                            ? _placeholderStyle
                            : _valueStyle,
                      ),
                    ),
                    const SizedBox(height: 14),
                    AnimatedBuilder(
                      animation: UserPreferences.instance,
                      builder: (context, _) {
                        final weddingDate = _weddingDate;
                        return _LabeledField(
                          label: 'Wedding Date',
                          trailing: const Icon(
                            Icons.lock_outline_rounded,
                            size: 18,
                            color: AppColors.skipGrey,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                weddingDate == null
                                    ? 'Not set yet'
                                    : _formatDate(weddingDate),
                                style: _valueStyle,
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'From your important dates',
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
                                    fontFamily: 'sans-serif',
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'This helps us create a plan tailored to your body and goals.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textMuted,
                                    height: 1.4,
                                    fontFamily: 'sans-serif',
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
                16 + MediaQuery.paddingOf(context).bottom,
              ),
              child: SizedBox(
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
                      fontFamily: 'sans-serif',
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
  fontFamily: 'sans-serif',
);

const _placeholderStyle = TextStyle(
  fontSize: 15.5,
  fontWeight: FontWeight.w500,
  color: AppColors.skipGrey,
  fontFamily: 'sans-serif',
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
                        fontFamily: 'sans-serif',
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
