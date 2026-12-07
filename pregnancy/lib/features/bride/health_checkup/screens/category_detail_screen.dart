import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/health_checkup_colors.dart';
import '../models/health_checkup_models.dart';
import '../providers/health_checkup_provider.dart';
import '../widgets/health_checkup_widgets.dart';
import 'upload_reports_screen.dart';

class CategoryDetailScreen extends StatelessWidget {
  const CategoryDetailScreen({super.key, required this.categoryId});

  final HealthCategoryId categoryId;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HealthCheckupProvider>();
    final category = provider.categoryById(categoryId);
    final percent = (category.progress * 100).round();
    final isGenetic = categoryId == HealthCategoryId.genetic;

    return Scaffold(
      backgroundColor: HealthCheckupColors.blush,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: HealthCheckupColors.navy,
        title: const Text(
          'Health Before Motherhood',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          Row(
            children: [
              Hero(
                tag: 'cat_${category.id.name}',
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: category.accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(category.icon, color: category.accent, size: 26),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  category.title,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: HealthCheckupColors.navy,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          PremiumCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${category.completedCount} / ${category.totalCount} Completed',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: HealthCheckupColors.navy,
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: category.progress,
                    minHeight: 10,
                    backgroundColor: HealthCheckupColors.softPinkLight,
                    color: HealthCheckupColors.softPink,
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    '$percent%',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: HealthCheckupColors.softPink,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (category.optional) ...[
            const SizedBox(height: 12),
            const Align(
              alignment: Alignment.centerLeft,
              child: StatusChip(
                label: 'Optional for partner',
                color: Color(0xFF5BA8D9),
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (isGenetic)
            ...category.items.map(
              (item) => _GeneticCard(
                item: item,
                onToggle: () => provider.toggleItem(categoryId, item.id),
                onAction: () {
                  if (item.status == HealthItemStatus.completed) {
                    final provider = context.read<HealthCheckupProvider>();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ChangeNotifierProvider.value(
                          value: provider,
                          child: const UploadReportsScreen(),
                        ),
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Booking request sent')),
                    );
                  }
                },
              ),
            )
          else
            ...category.items.map(
              (item) => _EssentialRow(
                item: item,
                onTap: () => provider.toggleItem(categoryId, item.id),
              ),
            ),
        ],
      ),
    );
  }
}

class _EssentialRow extends StatelessWidget {
  const _EssentialRow({required this.item, required this.onTap});

  final HealthTestItem item;
  final VoidCallback onTap;

  IconData get _leadingIcon {
    final t = item.title.toLowerCase();
    if (t.contains('cbc') || t.contains('blood') || t.contains('sugar')) {
      return Icons.water_drop_rounded;
    }
    if (t.contains('pressure') || t.contains('bp')) {
      return Icons.monitor_heart_outlined;
    }
    if (t.contains('bmi') || t.contains('weight') || t.contains('height')) {
      return Icons.accessibility_new_rounded;
    }
    if (t.contains('thyroid') || t.contains('vitamin') || t.contains('iron')) {
      return Icons.science_outlined;
    }
    if (t.contains('vaccine') || t.contains('rubella') || t.contains('hpv')) {
      return Icons.vaccines_rounded;
    }
    return Icons.favorite_outline_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final done = item.status == HealthItemStatus.completed;
    final optional = item.status == HealthItemStatus.optional;
    final color = optional
        ? const Color(0xFF5BA8D9)
        : done
            ? HealthCheckupColors.green
            : HealthCheckupColors.yellow;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PremiumCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: HealthCheckupColors.softPinkLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _leadingIcon,
                color: HealthCheckupColors.softPink,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: HealthCheckupColors.navy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        optional
                            ? Icons.info_outline_rounded
                            : done
                                ? Icons.check_circle_rounded
                                : Icons.schedule_rounded,
                        size: 14,
                        color: color,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        optional
                            ? 'Optional'
                            : done
                                ? 'Completed'
                                : 'Pending',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: HealthCheckupColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _GeneticCard extends StatelessWidget {
  const _GeneticCard({
    required this.item,
    required this.onToggle,
    required this.onAction,
  });

  final HealthTestItem item;
  final VoidCallback onToggle;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final done = item.status == HealthItemStatus.completed;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PremiumCard(
        onTap: onToggle,
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: HealthCheckupColors.lavender.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.biotech_rounded,
                color: HealthCheckupColors.lavender,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: HealthCheckupColors.navy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        done
                            ? Icons.check_circle_rounded
                            : Icons.schedule_rounded,
                        size: 14,
                        color: done
                            ? HealthCheckupColors.green
                            : HealthCheckupColors.yellow,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        done ? 'Completed' : 'Pending',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: done
                              ? HealthCheckupColors.green
                              : HealthCheckupColors.yellow,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  GestureDetector(
                    onTap: onAction,
                    child: Text(
                      done ? 'View Report' : 'Book Now',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: HealthCheckupColors.softPink,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: HealthCheckupColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}
