import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../models/pregnancy_diet_models.dart';

class PregnancyTrimesterCard extends StatelessWidget {
  const PregnancyTrimesterCard({
    super.key,
    required this.trimester,
    required this.weeksPregnant,
    this.onTap,
  });

  final PregnancyTrimester trimester;
  final int weeksPregnant;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFE4EC),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.favorite_rounded,
                  color: AppColors.magenta,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trimester.label,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF5A3A4A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${trimester.weekRange} · Week $weeksPregnant',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.magenta,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      trimester.focusTitle,
                      softWrap: true,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF5A4A55),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.magenta,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
