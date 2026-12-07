import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constants/health_checkup_colors.dart';
import '../models/health_checkup_models.dart';
import '../providers/health_checkup_provider.dart';
import '../widgets/health_checkup_widgets.dart';
import 'category_detail_screen.dart';

/// Entry — Provider + landing screen (Health Before Motherhood).
class BrideHealthCheckupFlow extends StatelessWidget {
  const BrideHealthCheckupFlow({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => HealthCheckupProvider(),
      child: const HealthBeforeMotherhoodLandingScreen(),
    );
  }
}

class HealthBeforeMotherhoodLandingScreen extends StatelessWidget {
  const HealthBeforeMotherhoodLandingScreen({super.key});

  void _openCategories(BuildContext context) {
    final provider = context.read<HealthCheckupProvider>();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: const HealthCheckupCategoriesScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HealthCheckupProvider>();
    final percent = provider.readinessPercent;
    final progress = percent / 100;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8FA),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: HealthCheckupColors.navy,
                  ),
                ),
                const Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Health Before Motherhood ',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: HealthCheckupColors.navy,
                          ),
                        ),
                        TextSpan(
                          text: '💗',
                          style: TextStyle(fontSize: 18),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                "Let's prepare your body for a healthy future together.",
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: HealthCheckupColors.muted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: Image.asset(
                  'assets/images/bride_health_motherhood_hero.png',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Image.asset(
                    'assets/images/bride_journey_overview_girl.png',
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            PremiumCard(
              gradient: HealthCheckupColors.cardGradient,
              child: Column(
                children: [
                  const Text(
                    'Health Readiness',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: HealthCheckupColors.navy,
                    ),
                  ),
                  const SizedBox(height: 14),
                  HealthProgressRing(
                    progress: progress,
                    label: '$percent%',
                    size: 150,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${provider.completedTests} / ${provider.totalTests} Tests Completed',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: HealthCheckupColors.navy,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => _openCategories(context),
                      style: FilledButton.styleFrom(
                        backgroundColor: HealthCheckupColors.softPink,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Continue Assessment',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          SizedBox(width: 6),
                          Icon(Icons.chevron_right_rounded, size: 22),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            PremiumCard(
              padding: const EdgeInsets.all(14),
              child: const Row(
                children: [
                  Icon(
                    Icons.shield_outlined,
                    color: HealthCheckupColors.softPink,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Why it matters?',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: HealthCheckupColors.navy,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Good health today leads to a happy pregnancy tomorrow.',
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.35,
                            color: HealthCheckupColors.muted,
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

class HealthCheckupCategoriesScreen extends StatelessWidget {
  const HealthCheckupCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HealthCheckupProvider>();
    final percent = (provider.testProgress * 100).round();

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
          const Text(
            'Hi Ayesha! 🌸',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: HealthCheckupColors.navy,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Track, check and improve your health for a better tomorrow.',
            style: TextStyle(
              fontSize: 13.5,
              height: 1.4,
              color: HealthCheckupColors.muted,
            ),
          ),
          const SizedBox(height: 18),
          PremiumCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Overall Progress',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: HealthCheckupColors.navy,
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: provider.testProgress,
                    minHeight: 10,
                    backgroundColor: HealthCheckupColors.softPinkLight,
                    color: HealthCheckupColors.softPink,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      '$percent%',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: HealthCheckupColors.softPink,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${provider.completedTests} / ${provider.totalTests} Completed',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: HealthCheckupColors.muted,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Health Checkup Categories',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: HealthCheckupColors.navy,
            ),
          ),
          const SizedBox(height: 12),
          ...provider.categories.map(
            (c) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _CategoryListCard(
                category: c,
                onTap: () {
                  final provider = context.read<HealthCheckupProvider>();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ChangeNotifierProvider.value(
                        value: provider,
                        child: CategoryDetailScreen(categoryId: c.id),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryListCard extends StatelessWidget {
  const _CategoryListCard({required this.category, required this.onTap});

  final HealthCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: [
          Hero(
            tag: 'cat_${category.id.name}',
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: category.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(category.icon, color: category.accent),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        category.title,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: HealthCheckupColors.navy,
                        ),
                      ),
                    ),
                    if (category.optional)
                      const StatusChip(
                        label: 'Optional',
                        color: Color(0xFF5BA8D9),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${category.completedCount} / ${category.totalCount} Completed',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: HealthCheckupColors.muted,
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
    );
  }
}
