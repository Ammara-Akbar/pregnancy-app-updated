import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Tips & Precautions for postpartum exercises.
class NewMotherPpTipsScreen extends StatelessWidget {
  const NewMotherPpTipsScreen({super.key});

  static const _tips = [
    'Warm up gently before starting',
    'Stay hydrated throughout',
    'Focus on your breath with every move',
    'Go slow — quality over speed',
    'Rest whenever your body asks for it',
  ];

  static const _precautions = [
    'Avoid any movement that causes sharp pain',
    'Stop if you feel dizzy or lightheaded',
    'Wait for your doctor’s clearance if needed',
    'Avoid heavy lifting during early recovery',
  ];

  static const _doctor = [
    'Severe pain or heavy bleeding',
    'Dizziness that doesn’t settle',
    'Shortness of breath',
    'Pelvic pain that worsens',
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
                      'Tips & Precautions',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                children: [
                  _InfoCard(
                    title: 'Important Tips',
                    titleColor: const Color(0xFF3E8F6A),
                    background: const Color(0xFFE8F5EF),
                    border: const Color(0xFFC8E6D5),
                    items: _tips,
                    bullet: Icons.check_circle_rounded,
                    bulletColor: AppColors.iconHealth,
                    imageAsset: 'assets/images/new_mother_pp_tips_girl.png',
                    fallbackIcon: Icons.local_drink_rounded,
                  ),
                  const SizedBox(height: 14),
                  _InfoCard(
                    title: 'Precautions',
                    titleColor: const Color(0xFFC24D4D),
                    background: const Color(0xFFFCECEE),
                    border: const Color(0xFFF3C9CF),
                    items: _precautions,
                    bullet: Icons.warning_amber_rounded,
                    bulletColor: const Color(0xFFE04545),
                    imageAsset: 'assets/images/new_mother_pp_doctor_girl.png',
                    fallbackIcon: Icons.medical_services_outlined,
                  ),
                  const SizedBox(height: 14),
                  _InfoCard(
                    title: 'When to Contact Doctor',
                    titleColor: AppColors.iconBaby,
                    background: const Color(0xFFEDE8F5),
                    border: const Color(0xFFD8CFE8),
                    items: _doctor,
                    bullet: Icons.circle,
                    bulletColor: AppColors.iconBaby,
                    imageAsset: 'assets/images/new_mother_pp_call_icon.png',
                    fallbackIcon: Icons.phone_in_talk_rounded,
                    bulletSize: 8,
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF1E8),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFF5D5C0)),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.favorite_rounded,
                          color: AppColors.magenta,
                          size: 22,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "Every mom's journey is unique. Be patient with yourself.",
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.35,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      ],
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

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.title,
    required this.titleColor,
    required this.background,
    required this.border,
    required this.items,
    required this.bullet,
    required this.bulletColor,
    required this.imageAsset,
    required this.fallbackIcon,
    this.bulletSize = 18,
  });

  final String title;
  final Color titleColor;
  final Color background;
  final Color border;
  final List<String> items;
  final IconData bullet;
  final Color bulletColor;
  final String imageAsset;
  final IconData fallbackIcon;
  final double bulletSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 10),
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(
                            top: bulletSize < 12 ? 5 : 1,
                          ),
                          child: Icon(
                            bullet,
                            size: bulletSize,
                            color: bulletColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Image.asset(
            imageAsset,
            width: 78,
            height: 90,
            fit: BoxFit.contain,
            errorBuilder: (_, error, stack) => Icon(
              fallbackIcon,
              size: 48,
              color: titleColor,
            ),
          ),
        ],
      ),
    );
  }
}
