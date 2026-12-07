import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class _EmergencySign {
  const _EmergencySign({
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final IconData icon;
}

class MiscarriageEmergencySignsScreen extends StatelessWidget {
  const MiscarriageEmergencySignsScreen({super.key});

  static const _signs = [
    _EmergencySign(
      title: 'Heavy bleeding',
      subtitle: 'Soaking more than 2 pads in an hour.',
      icon: Icons.warning_amber_rounded,
    ),
    _EmergencySign(
      title: 'Severe abdominal pain',
      subtitle: "That doesn't go away.",
      icon: Icons.monitor_heart_outlined,
    ),
    _EmergencySign(
      title: 'Fever',
      subtitle: '100.4°F (38°C) or higher.',
      icon: Icons.thermostat_rounded,
    ),
    _EmergencySign(
      title: 'Foul-smelling discharge',
      subtitle: 'May signal infection — seek care.',
      icon: Icons.coronavirus_outlined,
    ),
    _EmergencySign(
      title: 'Fainting or dizziness',
      subtitle: 'Feeling lightheaded or about to pass out.',
      icon: Icons.psychology_alt_outlined,
    ),
    _EmergencySign(
      title: 'Difficulty breathing',
      subtitle: 'Shortness of breath or chest tightness.',
      icon: Icons.air_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 48, 0),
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
                          'Emergency Signs',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Seek immediate medical attention if you have any of these.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.35,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
                    decoration: BoxDecoration(
                      color: AppColors.blush,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      children: [
                        for (var i = 0; i < _signs.length; i++) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  _signs[i].icon,
                                  color: AppColors.magenta,
                                  size: 24,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _signs[i].title,
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                      if (_signs[i].subtitle.isNotEmpty) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          _signs[i].subtitle,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            height: 1.35,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (i < _signs.length - 1)
                            Divider(
                              height: 1,
                              color: AppColors.mistPink.withValues(alpha: 0.8),
                            ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 14, 10, 12),
                    decoration: BoxDecoration(
                      color: AppColors.blush,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'If you experience any of these symptoms, contact your doctor or visit the nearest hospital.',
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.45,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Image.asset(
                          'assets/images/miscarriage_emergency_ambulance.png',
                          width: 86,
                          height: 70,
                          fit: BoxFit.contain,
                          errorBuilder: (_, error, stack) => const Icon(
                            Icons.local_hospital_rounded,
                            size: 48,
                            color: AppColors.magenta,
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
