import 'package:flutter/material.dart';

import '../../core/navigation/journey_navigator.dart';
import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import '../bride/bride_home_shell.dart';
import '../miscarriage/miscarriage_home_shell.dart';
import '../new_mother/new_mother_home_shell.dart';
import '../pregnant/pregnant_home_shell.dart';
import 'choose_plan_screen.dart';
import 'subscription_plan.dart';

class ReviewConfirmScreen extends StatefulWidget {
  const ReviewConfirmScreen({
    super.key,
    required this.journeyId,
    required this.selectedPlan,
    required this.yearly,
    required this.userName,
    this.weeksPregnant,
    this.daysPostpartum,
    this.babyName,
    this.personalize,
  });

  final String journeyId;
  final SubscriptionPlan selectedPlan;
  final bool yearly;
  final String userName;
  final int? weeksPregnant;
  final int? daysPostpartum;
  final String? babyName;
  final Map<String, dynamic>? personalize;

  @override
  State<ReviewConfirmScreen> createState() => _ReviewConfirmScreenState();
}

class _ReviewConfirmScreenState extends State<ReviewConfirmScreen> {
  static const _benefitIcons = [
    Icons.card_giftcard_rounded,
    Icons.auto_awesome_rounded,
    Icons.description_outlined,
    Icons.medical_services_outlined,
    Icons.restaurant_rounded,
    Icons.groups_rounded,
  ];

  String _accountName = '';
  String _accountEmail = '';
  bool _loadingProfile = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _accountName = widget.userName.trim();
    _loadAccount();
  }

  Future<void> _loadAccount() async {
    try {
      final profile = await UserRepository.instance.getProfile();
      if (!mounted) return;
      setState(() {
        if (profile != null) {
          _accountName = profile.displayName.trim().isNotEmpty
              ? profile.displayName.trim()
              : widget.userName.trim();
          _accountEmail = profile.email;
        } else {
          _accountName = widget.userName.trim();
        }
        if (_accountName.isEmpty) _accountName = 'Friend';
        _loadingProfile = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _accountName =
            widget.userName.trim().isEmpty ? 'Friend' : widget.userName.trim();
        _loadingProfile = false;
      });
    }
  }

  Future<void> _continueToApp() async {
    final name = _accountName.trim().isEmpty ? 'Friend' : _accountName.trim();
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _saving = true);
    try {
      await UserRepository.instance.completeOnboarding(
        journeyId: widget.journeyId,
        displayName: name,
        planTier: widget.selectedPlan.tier.name,
        planYearly: widget.yearly,
        weeksPregnant: widget.weeksPregnant,
        daysPostpartum: widget.daysPostpartum,
        babyName: widget.babyName,
        personalize: widget.personalize,
      );

      if (!mounted) return;

      final profile = await UserRepository.instance.getProfile();
      if (!mounted) return;
      setState(() => _saving = false);

      if (profile != null && profile.canOpenHome) {
        await JourneyNavigator.openHome(context, profile);
        return;
      }

      final shortName = name.split(RegExp(r'\s+')).first;
      // Fallback if profile read lags behind write.
      switch (widget.journeyId) {
        case 'bride':
          await UserRepository.instance.hydrateLocalFromJourney('bride');
          if (!mounted) return;
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => BrideHomeShell(
                userName: shortName,
                displayName: name,
              ),
            ),
            (route) => false,
          );
          return;
        case 'pregnant':
          UserPreferences.instance
              .ensureWeeksPregnant(widget.weeksPregnant ?? 12);
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => PregnantHomeShell(
                userName: shortName,
                weeksPregnant: widget.weeksPregnant ?? 12,
              ),
            ),
            (route) => false,
          );
          return;
        case 'new_mother':
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => NewMotherHomeShell(
                userName: shortName,
                daysPostpartum: widget.daysPostpartum ?? 14,
                babyName: (widget.babyName != null &&
                        widget.babyName!.trim().isNotEmpty)
                    ? widget.babyName!.trim()
                    : 'Aaira',
              ),
            ),
            (route) => false,
          );
          return;
        case 'miscarriage_support':
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => MiscarriageHomeShell(userName: shortName),
            ),
            (route) => false,
          );
          return;
        default:
          messenger.showSnackBar(
            const SnackBar(content: Text('This journey home is coming soon.')),
          );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      messenger.showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(error))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: UserPreferences.instance,
      builder: (context, _) {
        final bottom = MediaQuery.paddingOf(context).bottom;
        final isFree = widget.selectedPlan.tier == PlanTier.basic;
        final price = widget.selectedPlan.priceLabel(yearly: widget.yearly);
        final period = widget.selectedPlan.periodLabel(yearly: widget.yearly);
        final money = UserPreferences.instance.region.formatMoney(price);
        final totalLabel = isFree ? 'Free' : '$money / $period';
        final journey = JourneySubscriptionInfo.forId(widget.journeyId);
        final displayName =
            _accountName.isEmpty ? widget.userName : _accountName;

        return Scaffold(
          backgroundColor: const Color(0xFFFFF8FA),
          body: SafeArea(
            bottom: false,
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
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    children: [
                      const Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'Review & ',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF2C3A55),
                              ),
                            ),
                            TextSpan(
                              text: 'confirm',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w700,
                                color: AppColors.magenta,
                              ),
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'You are almost done! Review your selections and continue.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.textMuted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 22),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(16),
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
                          children: [
                            _SummaryRow(
                              iconBg: AppColors.blush,
                              iconColor: AppColors.magenta,
                              icon: Icons.person_outline_rounded,
                              label: 'Account name',
                              value: _loadingProfile ? 'Loading…' : displayName,
                            ),
                            const Divider(height: 1, color: AppColors.mistPink),
                            _SummaryRow(
                              iconBg: const Color(0xFFE8F1FF),
                              iconColor: AppColors.iconBlue,
                              icon: Icons.mail_outline_rounded,
                              label: 'Email',
                              value: _loadingProfile
                                  ? 'Loading…'
                                  : (_accountEmail.isEmpty
                                      ? 'Not saved yet'
                                      : _accountEmail),
                            ),
                            const Divider(height: 1, color: AppColors.mistPink),
                            _SummaryRow(
                              iconBg: const Color(0xFFF0E8F8),
                              iconColor: AppColors.iconBaby,
                              icon: journey.roleIcon,
                              label: 'I am a',
                              value: journey.roleLabel,
                              onEdit: () {
                                Navigator.of(context).popUntil(
                                  (route) =>
                                      route.isFirst ||
                                      route.settings.name ==
                                          'journey_selection',
                                );
                              },
                            ),
                            const Divider(height: 1, color: AppColors.mistPink),
                            _SummaryRow(
                              iconBg: widget.selectedPlan.iconBg,
                              iconColor: widget.selectedPlan.accent,
                              icon: widget.selectedPlan.icon,
                              label: 'Plan',
                              value: widget.selectedPlan.title,
                              onEdit: () {
                                Navigator.of(context).popUntil(
                                  (route) =>
                                      route.settings.name ==
                                          ChoosePlanScreen.routeName ||
                                      route.isFirst,
                                );
                              },
                            ),
                            const Divider(height: 1, color: AppColors.mistPink),
                            _SummaryRow(
                              iconBg: const Color(0xFFE4F5EE),
                              iconColor: AppColors.iconHealth,
                              icon: Icons.public_rounded,
                              label: 'Content style',
                              value: UserPreferences.instance.region.shortLabel,
                              onEdit: () {
                                Navigator.of(context).popUntil(
                                  (route) =>
                                      route.isFirst ||
                                      route.settings.name ==
                                          'journey_selection',
                                );
                              },
                            ),
                            if (widget.weeksPregnant != null) ...[
                              const Divider(
                                height: 1,
                                color: AppColors.mistPink,
                              ),
                              _SummaryRow(
                                iconBg: AppColors.blush,
                                iconColor: AppColors.magenta,
                                icon: Icons.pregnant_woman_rounded,
                                label: 'Pregnancy week',
                                value: 'Week ${widget.weeksPregnant}',
                              ),
                            ],
                            if (widget.daysPostpartum != null) ...[
                              const Divider(
                                height: 1,
                                color: AppColors.mistPink,
                              ),
                              _SummaryRow(
                                iconBg: AppColors.blush,
                                iconColor: AppColors.magenta,
                                icon: Icons.child_care_rounded,
                                label: 'Postpartum day',
                                value: 'Day ${widget.daysPostpartum}',
                              ),
                            ],
                            if (widget.babyName != null &&
                                widget.babyName!.trim().isNotEmpty) ...[
                              const Divider(
                                height: 1,
                                color: AppColors.mistPink,
                              ),
                              _SummaryRow(
                                iconBg: AppColors.blush,
                                iconColor: AppColors.magenta,
                                icon: Icons.baby_changing_station_rounded,
                                label: 'Baby name',
                                value: widget.babyName!.trim(),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(16),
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
                            Text(
                              'With ${widget.selectedPlan.title} you get:',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF2C3A55),
                              ),
                            ),
                            const SizedBox(height: 14),
                            for (
                              var i = 0;
                              i < widget.selectedPlan.features.length;
                              i++
                            ) ...[
                              _BenefitRow(
                                text: widget.selectedPlan.features[i],
                                trailingIcon:
                                    _benefitIcons[i % _benefitIcons.length],
                              ),
                              if (i < widget.selectedPlan.features.length - 1)
                                const SizedBox(height: 12),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.blush,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.mistPink),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.verified_user_rounded,
                              color: AppColors.burgundyDeep,
                              size: 22,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Your data is safe with us',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF2C3A55),
                                    ),
                                  ),
                                  SizedBox(height: 2),
                                  Text(
                                    'We use industry-standard security to protect your personal information.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textMuted,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF2C3A55),
                            ),
                          ),
                          Text(
                            totalLabel,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.burgundyDeep,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Container(
                  color: const Color(0xFFFFF8FA),
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 12 + bottom),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: _saving ? null : _continueToApp,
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
                              : const Text('Continue to App'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Cancel anytime',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const _StepDots(activeIndex: 3, count: 4),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.iconBg,
    required this.iconColor,
    required this.icon,
    required this.label,
    required this.value,
    this.onEdit,
  });

  final Color iconBg;
  final Color iconColor;
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 12),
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
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2C3A55),
                  ),
                ),
              ],
            ),
          ),
          if (onEdit != null)
            TextButton(
              onPressed: onEdit,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.burgundyDeep,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Edit',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ),
        ],
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({required this.text, required this.trailingIcon});

  final String text;
  final IconData trailingIcon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(
          Icons.check_circle_rounded,
          size: 18,
          color: AppColors.magenta,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textDark,
              height: 1.3,
            ),
          ),
        ),
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.blush,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Icon(trailingIcon, size: 18, color: AppColors.magenta),
        ),
      ],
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
