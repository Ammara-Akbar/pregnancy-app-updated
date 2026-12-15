import 'package:flutter/material.dart';

import 'pregnant_pain_assessment_screen.dart';
import 'pregnant_symptom_guide.dart';
import 'pregnant_symptom_links.dart';
import 'pregnant_symptoms_screen.dart';
import 'pregnant_water_reminder_screen.dart';

abstract final class _HealthPeach {
  static const bgTop = Color(0xFFFFE8DC);
  static const bgMid = Color(0xFFFFD2C2);
  static const magenta = Color(0xFFC24D7F);
  static const coral = Color(0xFFE06A45);
  static const ink = Color(0xFF4A2A24);
  static const inkSoft = Color(0xFF6B3A2E);
  static const cream = Color(0xFFFFF9F5);
  static const white = Colors.white;
  static const teal = Color(0xFF2F8F8A);
}

/// Shown after a completed symptom check-in — personalized health summary.
class PregnantSymptomsHealthScreen extends StatelessWidget {
  const PregnantSymptomsHealthScreen({
    super.key,
    required this.selectedIds,
    required this.weeksPregnant,
    this.journeyId = 'pregnant',
    this.dateLabel = 'Today',
    this.popResult = true,
  });

  final Set<String> selectedIds;
  final int weeksPregnant;
  final String journeyId;
  final String dateLabel;
  final bool popResult;

  List<String> get _ids => selectedIds.toList()..sort();

  List<PregnantSymptom> get _tips =>
      PregnantSymptomLinks.tipsForSelected(selectedIds, weeksPregnant);

  List<String> get _urgent =>
      _ids.where(PregnantSymptomLinks.urgentIds.contains).toList();

  List<String> get _moods =>
      _ids.where((e) => e.startsWith('mood_')).toList();

  List<String> get _symptoms => _ids
      .where(
        (e) =>
            e.startsWith('sym_') ||
            e.startsWith('dig_') ||
            e.startsWith('dis_'),
      )
      .toList();

  List<String> get _baby => _ids
      .where((e) => e.startsWith('baby_') || e.startsWith('preg_'))
      .toList();

  List<String> get _activity => _ids
      .where((e) => e.startsWith('act_') || e.startsWith('well_'))
      .toList();

  @override
  Widget build(BuildContext context) {
    final urgent = PregnantSymptomLinks.hasUrgentFlags(selectedIds);
    final headline =
        PregnantSymptomLinks.overallHeadline(selectedIds);
    final body =
        PregnantSymptomLinks.overallBody(selectedIds, weeksPregnant);

    return Scaffold(
      backgroundColor: _HealthPeach.bgTop,
      appBar: AppBar(
        backgroundColor: _HealthPeach.bgTop,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(popResult),
          icon: const Icon(
            Icons.close_rounded,
            color: _HealthPeach.ink,
          ),
        ),
        title: const Text(
          'Your health today',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: _HealthPeach.ink,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: urgent
                    ? const [Color(0xFFFFF1F0), Color(0xFFFFD2C2)]
                    : const [Color(0xFFFFF6F0), _HealthPeach.bgMid],
              ),
              border: Border.all(
                color: urgent ? _HealthPeach.coral : _HealthPeach.bgMid,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dateLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: _HealthPeach.inkSoft,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Week $weeksPregnant',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: _HealthPeach.magenta,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  headline,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: _HealthPeach.ink,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                    color: _HealthPeach.inkSoft,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _StatChip(
                      label: '${selectedIds.length} logged',
                      color: _HealthPeach.magenta,
                    ),
                    if (_tips.isNotEmpty)
                      _StatChip(
                        label: '${_tips.length} care tips',
                        color: _HealthPeach.teal,
                      ),
                    if (urgent)
                      const _StatChip(
                        label: 'Needs attention',
                        color: _HealthPeach.coral,
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (_urgent.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F0),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFFD2C2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Call your clinician if this continues',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: _HealthPeach.coral,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final id in _urgent)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.circle,
                            size: 7,
                            color: _HealthPeach.coral,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              PregnantSymptomLinks.labelFor(id),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _HealthPeach.inkSoft,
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
          if (_moods.isNotEmpty) ...[
            const SizedBox(height: 18),
            const _SectionTitle('Mood'),
            const SizedBox(height: 8),
            _ChipWrap(ids: _moods),
          ],
          if (_symptoms.isNotEmpty) ...[
            const SizedBox(height: 18),
            const _SectionTitle('Symptoms & body'),
            const SizedBox(height: 8),
            _ChipWrap(ids: _symptoms),
          ],
          if (_baby.isNotEmpty) ...[
            const SizedBox(height: 18),
            const _SectionTitle('Baby & pregnancy'),
            const SizedBox(height: 8),
            _ChipWrap(ids: _baby),
          ],
          if (_activity.isNotEmpty) ...[
            const SizedBox(height: 18),
            const _SectionTitle('Activity & self-care'),
            const SizedBox(height: 8),
            _ChipWrap(ids: _activity),
          ],
          if (_tips.isNotEmpty) ...[
            const SizedBox(height: 18),
            const _SectionTitle('Care tips for you'),
            const SizedBox(height: 8),
            for (final tip in _tips)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _HealthPeach.cream,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _HealthPeach.bgMid),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tip.title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: _HealthPeach.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tip.whatHelps,
                      style: const TextStyle(
                        fontSize: 13,
                        height: 1.35,
                        color: _HealthPeach.inkSoft,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Seek care if: ${tip.seekCareIf}',
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.3,
                        color: _HealthPeach.coral,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 8),
          const _SectionTitle('Helpful next steps'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (PregnantSymptomLinks.suggestsHydration(selectedIds))
                _ActionChip(
                  icon: Icons.water_drop_outlined,
                  label: 'Water tracker',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PregnantWaterReminderScreen(
                          journeyId: journeyId,
                        ),
                      ),
                    );
                  },
                ),
              if (PregnantSymptomLinks.suggestsPainTool(selectedIds))
                _ActionChip(
                  icon: Icons.healing_outlined,
                  label: 'Pain log',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => PregnantPainAssessmentScreen(
                          journeyId: journeyId,
                        ),
                      ),
                    );
                  },
                ),
              _ActionChip(
                icon: Icons.menu_book_rounded,
                label: 'Symptoms guide',
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PregnantSymptomsScreen(
                        weeksPregnant: weeksPregnant,
                        journeyId: journeyId,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _HealthPeach.cream,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _HealthPeach.bgMid),
            ),
            child: const Text(
              'This summary is for personal tracking only. It is not a diagnosis. In an emergency, go to hospital or call local emergency services.',
              style: TextStyle(
                fontSize: 12,
                height: 1.35,
                color: _HealthPeach.inkSoft,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              onPressed: () => Navigator.of(context).maybePop(popResult),
              style: FilledButton.styleFrom(
                backgroundColor: _HealthPeach.magenta,
                foregroundColor: _HealthPeach.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Back to home',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: _HealthPeach.ink,
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _ChipWrap extends StatelessWidget {
  const _ChipWrap({required this.ids});

  final List<String> ids;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final id in ids)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _HealthPeach.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _HealthPeach.bgMid),
            ),
            child: Text(
              PregnantSymptomLinks.labelFor(id),
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _HealthPeach.ink,
              ),
            ),
          ),
      ],
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _HealthPeach.white,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: _HealthPeach.bgMid),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: _HealthPeach.magenta),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _HealthPeach.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
