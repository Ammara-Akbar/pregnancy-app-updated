import 'package:flutter/material.dart';

import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';

/// One selectable lab / screening item inside a recommended category.
class BrideGuideTestItem {
  const BrideGuideTestItem({
    required this.id,
    required this.title,
    required this.subtitle,
    this.optional = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final bool optional;
}

/// Category shown on the Health Reports Guide list.
class BrideGuideReportCategory {
  const BrideGuideReportCategory({
    required this.id,
    required this.title,
    required this.summary,
    required this.countLabel,
    required this.badgeColor,
    required this.image,
    required this.tests,
    required this.whyItMatters,
  });

  final String id;
  final String title;
  final String summary;
  final String countLabel;
  final Color badgeColor;
  final String image;
  final List<BrideGuideTestItem> tests;
  final String whyItMatters;
}

class BrideRecommendedReportsSelectScreen extends StatefulWidget {
  const BrideRecommendedReportsSelectScreen({
    super.key,
    required this.category,
    this.journeyId = 'bride',
  });

  final BrideGuideReportCategory category;
  final String journeyId;

  @override
  State<BrideRecommendedReportsSelectScreen> createState() =>
      _BrideRecommendedReportsSelectScreenState();
}

class _BrideRecommendedReportsSelectScreenState
    extends State<BrideRecommendedReportsSelectScreen> {
  late final Set<String> _selected = {};
  bool _loading = true;
  bool _saving = false;

  BrideGuideReportCategory get _category => widget.category;

  @override
  void initState() {
    super.initState();
    _loadSelection();
  }

  Future<void> _loadSelection() async {
    try {
      final all = await UserRepository.instance.getReportGuideSelections(
        journeyId: widget.journeyId,
      );
      final saved = all[_category.id] ?? const <String>{};
      if (!mounted) return;
      setState(() {
        _selected
          ..clear()
          ..addAll(
            saved.where((id) => _category.tests.any((t) => t.id == id)),
          );
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _persistCategory() async {
    try {
      await UserRepository.instance.saveReportGuideCategorySelection(
        journeyId: widget.journeyId,
        categoryId: _category.id,
        allTestIds: _category.tests.map((t) => t.id),
        selectedIds: _selected,
      );
    } catch (_) {
      // Local cache still updated inside repository when possible.
    }
  }

  Future<void> _toggle(String id) async {
    final next = !_selected.contains(id);
    setState(() {
      if (next) {
        _selected.add(id);
      } else {
        _selected.remove(id);
      }
    });
    try {
      await UserRepository.instance.setReportGuideTestSelected(
        journeyId: widget.journeyId,
        categoryId: _category.id,
        testId: id,
        selected: next,
      );
    } catch (_) {
      // Keep UI; user can tap Save.
    }
  }

  Future<void> _selectAll() async {
    setState(() {
      _selected
        ..clear()
        ..addAll(_category.tests.map((t) => t.id));
    });
    await _persistCategory();
  }

  Future<void> _clearAll() async {
    setState(() => _selected.clear());
    await _persistCategory();
  }

  Future<void> _saveAndPop() async {
    if (_saving) return;
    setState(() => _saving = true);
    await _persistCategory();
    if (!mounted) return;
    Navigator.of(context).pop(_selected.length);
  }

  @override
  Widget build(BuildContext context) {
    final total = _category.tests.length;
    final done = _selected.length;
    final progress = total == 0 ? 0.0 : done / total;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _saveAndPop();
      },
      child: Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Row(
                children: [
                  _CircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: _saveAndPop,
                  ),
                  const Expanded(
                    child: Text(
                      'Select Reports',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 40),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.magenta,
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                      children: [
                        _HeaderCard(category: _category),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(18),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '$done of $total selected',
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textDark,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${(progress * 100).round()}%',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: _category.badgeColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 9,
                                  backgroundColor: AppColors.ringPink,
                                  color: _category.badgeColor,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  _ActionChip(
                                    label: 'Select all',
                                    onTap: _selectAll,
                                  ),
                                  const SizedBox(width: 8),
                                  _ActionChip(
                                    label: 'Clear',
                                    outlined: true,
                                    onTap: _clearAll,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Choose tests to track',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Tap to mark reports you plan to do or have completed.',
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.35,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 12),
                        for (final test in _category.tests) ...[
                          _TestSelectCard(
                            test: test,
                            selected: _selected.contains(test.id),
                            accent: _category.badgeColor,
                            onTap: () => _toggle(test.id),
                          ),
                          const SizedBox(height: 10),
                        ],
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.blush,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.lightbulb_outline_rounded,
                                color: _category.badgeColor,
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _category.whyItMatters,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    height: 1.4,
                                    color: AppColors.textDark,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _saveAndPop,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.magenta,
                      foregroundColor: AppColors.white,
                      disabledBackgroundColor: AppColors.mistPink,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: AppColors.white,
                            ),
                          )
                        : Text(
                            done == 0
                                ? 'Save selection'
                                : 'Save · $done selected',
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({required this.category});

  final BrideGuideReportCategory category;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          ClipOval(
            child: Image.asset(
              category.image,
              width: 56,
              height: 56,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                width: 56,
                height: 56,
                color: category.badgeColor.withValues(alpha: 0.14),
                child: Icon(
                  Icons.medical_services_outlined,
                  color: category.badgeColor,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  category.summary,
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: category.badgeColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    category.countLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: category.badgeColor,
                    ),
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

class _TestSelectCard extends StatelessWidget {
  const _TestSelectCard({
    required this.test,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final BrideGuideTestItem test;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      elevation: selected ? 0 : 1,
      shadowColor: Colors.black.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? accent : AppColors.ringPink,
              width: selected ? 1.6 : 1,
            ),
            color: selected
                ? accent.withValues(alpha: 0.08)
                : AppColors.white,
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? accent : Colors.transparent,
                  border: Border.all(
                    color: selected ? accent : AppColors.mistPink,
                    width: 2,
                  ),
                ),
                child: selected
                    ? const Icon(Icons.check, size: 14, color: AppColors.white)
                    : null,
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
                            test.title,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                              decoration: selected
                                  ? TextDecoration.lineThrough
                                  : null,
                              decorationColor: accent.withValues(alpha: 0.5),
                            ),
                          ),
                        ),
                        if (test.optional)
                          Container(
                            margin: const EdgeInsets.only(left: 6),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.iconBlue.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Optional',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: AppColors.iconBlue,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      test.subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.label,
    required this.onTap,
    this.outlined = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: outlined ? Colors.transparent : AppColors.blush,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: outlined
                ? Border.all(color: AppColors.ringPink)
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: outlined ? AppColors.textMuted : AppColors.magenta,
            ),
          ),
        ),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      shape: const CircleBorder(),
      elevation: 1,
      shadowColor: Colors.black.withValues(alpha: 0.06),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, color: AppColors.textDark, size: 22),
        ),
      ),
    );
  }
}
