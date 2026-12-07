import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'miscarriage_report_detail_screen.dart';
import 'miscarriage_report_models.dart';
import 'miscarriage_reports_schedule_screen.dart';

class MiscarriageImportantReportsScreen extends StatefulWidget {
  const MiscarriageImportantReportsScreen({
    super.key,
    this.showBack = true,
    this.embedded = false,
  });

  final bool showBack;
  final bool embedded;

  @override
  State<MiscarriageImportantReportsScreen> createState() =>
      _MiscarriageImportantReportsScreenState();
}

class _MiscarriageImportantReportsScreenState
    extends State<MiscarriageImportantReportsScreen> {
  int _tab = 0;

  String get _subtitle => switch (_tab) {
        0 =>
          'These tests help monitor your recovery and rule out any underlying issues.',
        1 => 'Extra tests your doctor may recommend based on your recovery.',
        _ => 'Follow the recommended schedule for better recovery.',
      };

  @override
  Widget build(BuildContext context) {
    final reports = _tab == 0
        ? MiscarriageReportData.recommended
        : MiscarriageReportData.additional;

    final content = Column(
      children: [
        if (!widget.embedded)
          Padding(
            padding: EdgeInsets.fromLTRB(widget.showBack ? 8 : 20, 4, 20, 0),
            child: Row(
              children: [
                if (widget.showBack)
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 19,
                    ),
                    color: AppColors.textDark,
                  )
                else
                  const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    children: [
                      const Text(
                        'Important Reports',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _subtitle,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.35,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.showBack) const SizedBox(width: 40),
              ],
            ),
          ),
        if (!widget.embedded) const SizedBox(height: 16),
        if (widget.embedded)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Text(
              _subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                height: 1.35,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Expanded(
                child: _TabChip(
                  label: 'Recommended',
                  selected: _tab == 0,
                  onTap: () => setState(() => _tab = 0),
                ),
              ),
              Expanded(
                child: _TabChip(
                  label: 'Additional',
                  selected: _tab == 1,
                  onTap: () => setState(() => _tab = 1),
                ),
              ),
              Expanded(
                child: _TabChip(
                  label: 'When to Do',
                  selected: _tab == 2,
                  onTap: () => setState(() => _tab = 2),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _tab == 2
              ? const MiscarriageReportsScheduleBody()
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
                  itemCount: reports.length,
                  separatorBuilder: (_, index) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final report = reports[index];
                    return _ReportCard(
                      report: report,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => MiscarriageReportDetailScreen(
                              reportId: report.id,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );

    if (widget.embedded) {
      return ColoredBox(color: AppColors.softPink, child: content);
    }

    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(child: content),
    );
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.magenta : AppColors.textDark,
              ),
            ),
            const SizedBox(height: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 3,
              width: selected ? 28 : 0,
              decoration: BoxDecoration(
                color: AppColors.magenta,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report, required this.onTap});

  final MiscarriageReport report;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = MiscarriageReportData.iconColor(report.id);
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.mistPink),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(report.icon, color: accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      report.purpose,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      report.whenLabel,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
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
