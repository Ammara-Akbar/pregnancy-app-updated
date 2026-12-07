import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'new_mother_create_partner_offer_screen.dart';
import 'new_mother_partner_dashboard_screen.dart';

/// New-mother side: start helping nearby moms using the existing account
/// (no separate partner registration).
class NewMotherBecomePartnerScreen extends StatelessWidget {
  const NewMotherBecomePartnerScreen({super.key});

  static const _benefits = [
    'Publish free meals, kits, or discounts',
    'Review & approve mom requests',
    'Message moms and track your impact',
  ];

  Future<void> _createOffer(BuildContext context) async {
    final published = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const NewMotherCreatePartnerOfferScreen(),
      ),
    );
    if (published != true || !context.mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => const NewMotherPartnerDashboardScreen(),
      ),
    );
  }

  Future<void> _openTools(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const NewMotherPartnerDashboardScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 20,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              const Spacer(flex: 1),
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: AppColors.softPink,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.ringPink, width: 1.5),
                ),
                child: const Icon(
                  Icons.volunteer_activism_rounded,
                  size: 42,
                  color: AppColors.magenta,
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Help moms near you',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'No extra signup. Use your existing account to offer meals, kits, or local support.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14.5,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 28),
              for (final item in _benefits) ...[
                Row(
                  children: [
                    const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF2F9E6B),
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              const Spacer(flex: 2),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: () => _createOffer(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.magenta,
                    foregroundColor: AppColors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: const Text(
                    'Create your first offer',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton(
                  onPressed: () => _openTools(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.magenta,
                    side: const BorderSide(color: AppColors.magenta),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: const Text(
                    'Open helper tools',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              SizedBox(height: MediaQuery.paddingOf(context).bottom > 0 ? 4 : 8),
            ],
          ),
        ),
      ),
    );
  }
}
