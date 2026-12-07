import 'package:flutter/material.dart';

/// Protein, Water, Iron-rich foods, Fruits & Vegetables — general estimates.
class RecoveryNutritionSummary extends StatelessWidget {
  const RecoveryNutritionSummary({
    super.key,
    required this.protein,
    required this.waterLiters,
    required this.ironServings,
    required this.fruitVegServings,
  });

  final int protein;
  final double waterLiters;
  final int ironServings;
  final int fruitVegServings;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _Tile(
                icon: Icons.egg_alt_rounded,
                iconBg: const Color(0xFFE8F5E0),
                iconColor: const Color(0xFF4CAF70),
                value: '${protein}g',
                label: 'Protein',
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _Tile(
                icon: Icons.water_drop_rounded,
                iconBg: const Color(0xFFE0F2FE),
                iconColor: const Color(0xFF4A90C8),
                value: '${waterLiters.toStringAsFixed(1)}L',
                label: 'Water',
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _Tile(
                icon: Icons.eco_rounded,
                iconBg: const Color(0xFFFFF2E3),
                iconColor: const Color(0xFFE8913A),
                value: '$ironServings',
                label: 'Iron foods',
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _Tile(
                icon: Icons.spa_rounded,
                iconBg: const Color(0xFFFFE8EF),
                iconColor: const Color(0xFFE45A7A),
                value: '$fruitVegServings',
                label: 'Fruit/Veg',
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Gentle estimates — not medical targets.',
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w500,
            color: Color(0xFF8A7A84),
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: iconColor),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    color: Color(0xFF2C2430),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    height: 1.1,
                    color: Color(0xFF8A7A84),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
