import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import 'pregnant_symptom_guide.dart';
import 'pregnant_symptom_links.dart';
import 'pregnant_symptoms_health_screen.dart';
import 'pregnant_symptoms_log_screen.dart';

abstract final class _SymPeach {
  static const bgTop = Color(0xFFFFE8DC);
  static const bgMid = Color(0xFFFFD2C2);
  static const bgDeep = Color(0xFFF5B8A8);
  static const magenta = Color(0xFFC24D7F);
  static const coral = Color(0xFFE06A45);
  static const ink = Color(0xFF4A2A24);
  static const inkSoft = Color(0xFF6B3A2E);
  static const cream = Color(0xFFFFF9F5);
  static const white = Colors.white;
  static const teal = Color(0xFF2F8F8A);
}

class PregnantSymptomsScreen extends StatefulWidget {
  const PregnantSymptomsScreen({
    super.key,
    required this.weeksPregnant,
    this.journeyId = 'pregnant',
    this.highlightTitle,
  });

  final int weeksPregnant;
  final String journeyId;
  final String? highlightTitle;

  @override
  State<PregnantSymptomsScreen> createState() => _PregnantSymptomsScreenState();
}

class _PregnantSymptomsScreenState extends State<PregnantSymptomsScreen> {
  late int _trimesterIndex =
      PregnantTrimesterSymptoms.trimesterIndexForWeek(widget.weeksPregnant);
  String _filter = 'All';
  String _query = '';
  final _searchCtrl = TextEditingController();
  final Set<String> _loggedToday = {};
  bool _logging = false;
  bool _checkInCompleted = false;

  @override
  void initState() {
    super.initState();
    _loadTodayLog();
    final highlight = widget.highlightTitle?.trim();
    if (highlight != null && highlight.isNotEmpty) {
      _query = highlight;
      _searchCtrl.text = highlight;
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadTodayLog() async {
    try {
      final entry = await UserRepository.instance.getSymptomLogEntry(
        journeyId: widget.journeyId,
      );
      if (!mounted) return;
      final map = Map<String, bool>.from(
        (entry['selected'] as Map?)?.map(
              (k, v) => MapEntry(k.toString(), v == true),
            ) ??
            const {},
      );
      setState(() {
        _loggedToday
          ..clear()
          ..addAll(map.entries.where((e) => e.value).map((e) => e.key));
        _checkInCompleted =
            entry['completed'] == true && _loggedToday.isNotEmpty;
      });
    } catch (_) {}
  }

  bool _isLoggedSymptom(PregnantSymptom symptom) {
    for (final id in _loggedToday) {
      final match = PregnantSymptomLinks.matchGuide(id, widget.weeksPregnant);
      if (match?.title == symptom.title) return true;
    }
    return false;
  }

  Future<void> _logFeeling(PregnantSymptom symptom) async {
    if (_logging || _checkInCompleted) return;
    setState(() => _logging = true);
    try {
      String? chipId;
      for (final e in PregnantSymptomLinks.logToGuideKeywords.entries) {
        final title = symptom.title.toLowerCase();
        if (e.value.any(title.contains)) {
          chipId = e.key;
          break;
        }
      }
      chipId ??= 'sym_${symptom.title.toLowerCase().replaceAll(' ', '_')}';

      final next = {..._loggedToday, chipId};
      // Draft only — never mark completed from the guide.
      await UserRepository.instance.saveSymptomLog(
        journeyId: widget.journeyId,
        selected: {for (final id in next) id: true},
        completed: false,
      );
      if (!mounted) return;
      setState(() {
        _loggedToday
          ..clear()
          ..addAll(next);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Added “${symptom.title}” — finish check-in to save'),
          action: SnackBarAction(
            label: 'Finish',
            onPressed: _openLog,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _logging = false);
    }
  }

  Future<void> _openLog() async {
    if (_checkInCompleted) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PregnantSymptomsHealthScreen(
            selectedIds: Set<String>.from(_loggedToday),
            weeksPregnant: widget.weeksPregnant,
            journeyId: widget.journeyId,
          ),
        ),
      );
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PregnantSymptomsLogScreen(
          weeksPregnant: widget.weeksPregnant,
          journeyId: widget.journeyId,
        ),
      ),
    );
    await _loadTodayLog();
  }

  Color _levelColor(PainLevel level) {
    switch (level) {
      case PainLevel.mild:
        return _SymPeach.teal;
      case PainLevel.mildModerate:
      case PainLevel.variable:
        return const Color(0xFFE0A84A);
      case PainLevel.moderate:
        return _SymPeach.coral;
      case PainLevel.moderateHigh:
        return _SymPeach.magenta;
    }
  }

  String _emojiFor(SymptomKind kind) {
    switch (kind) {
      case SymptomKind.sickness:
        return '🤒';
      case SymptomKind.illness:
        return '🩺';
      case SymptomKind.pain:
        return '🩹';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: UserPreferences.instance,
      builder: (context, _) {
        final plans = PregnantTrimesterSymptoms.all();
        final plan = plans[_trimesterIndex.clamp(0, plans.length - 1)];
        final currentIndex = PregnantTrimesterSymptoms.trimesterIndexForWeek(
          widget.weeksPregnant,
        );
        const filters = ['All', 'Sickness', 'Pain', 'Illness'];
        final q = _query.trim().toLowerCase();
        final symptoms = plan.symptoms.where((s) {
          if (_filter == 'Sickness' && s.kind != SymptomKind.sickness) {
            return false;
          }
          if (_filter == 'Pain' && s.kind != SymptomKind.pain) return false;
          if (_filter == 'Illness' && s.kind != SymptomKind.illness) {
            return false;
          }
          if (q.isEmpty) return true;
          return s.title.toLowerCase().contains(q) ||
              s.whatItFeelsLike.toLowerCase().contains(q) ||
              s.whatHelps.toLowerCase().contains(q);
        }).toList();
        final spotlight = plan.symptoms.take(2).toList();

        return Scaffold(
          backgroundColor: _SymPeach.bgTop,
          appBar: AppBar(
            backgroundColor: _SymPeach.bgTop,
            elevation: 0,
            leading: IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 18,
                color: _SymPeach.ink,
              ),
            ),
            title: const Text(
              'Symptoms & Pain',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: _SymPeach.ink,
              ),
            ),
            centerTitle: true,
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFFFFF6F0),
                      _SymPeach.bgMid,
                      _SymPeach.bgDeep,
                    ],
                  ),
                  border: Border.all(color: _SymPeach.bgDeep),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Care guide for this trimester',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: _SymPeach.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Week ${widget.weeksPregnant} · ${plans[currentIndex].label}. '
                      'Understand what’s common, what may help, and when to call your clinician.',
                      style: const TextStyle(
                        fontSize: 13,
                        color: _SymPeach.inkSoft,
                        height: 1.4,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _openLog,
                            style: FilledButton.styleFrom(
                              backgroundColor: _SymPeach.magenta,
                              foregroundColor: _SymPeach.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: const Icon(Icons.edit_note_rounded, size: 18),
                            label: Text(
                              _checkInCompleted
                                  ? 'View today’s health summary'
                                  : (_loggedToday.isEmpty
                                      ? 'Log how you feel'
                                      : 'Finish check-in (${_loggedToday.length})'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_loggedToday.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Symptoms you logged today are marked below so tips stay personal.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _SymPeach.inkSoft.withValues(alpha: 0.95),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _UrgentCard(flags: plan.redFlags.take(3).toList()),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (var i = 0; i < plans.length; i++) ...[
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() {
                          _trimesterIndex = i;
                          _filter = 'All';
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(
                            vertical: 10,
                            horizontal: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _trimesterIndex == i
                                ? _SymPeach.magenta
                                : _SymPeach.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _trimesterIndex == i
                                  ? _SymPeach.magenta
                                  : _SymPeach.bgMid,
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                plans[i].label.replaceAll(' Trimester', ''),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: _trimesterIndex == i
                                      ? _SymPeach.white
                                      : _SymPeach.ink,
                                ),
                              ),
                              Text(
                                plans[i]
                                    .weekRange
                                    .replaceAll('Weeks ', 'W ')
                                    .replaceAll('–', '-'),
                                style: TextStyle(
                                  fontSize: 10,
                                  color: _trimesterIndex == i
                                      ? _SymPeach.white.withValues(alpha: 0.9)
                                      : _SymPeach.inkSoft,
                                ),
                              ),
                              if (i == currentIndex) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Yours',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    color: _trimesterIndex == i
                                        ? _SymPeach.white
                                        : _SymPeach.magenta,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (i < plans.length - 1) const SizedBox(width: 8),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              Text(
                plan.focusTitle,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: _SymPeach.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                plan.focusBody,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: _SymPeach.inkSoft,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F6F0),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFB8E8D8)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('🌿', style: TextStyle(fontSize: 18)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        plan.comfortNote,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF2F6B4F),
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Common right now',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: _SymPeach.ink,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 118,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: spotlight.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, i) {
                    final s = spotlight[i];
                    return _SpotlightCard(
                      symptom: s,
                      emoji: _emojiFor(s.kind),
                      levelColor: _levelColor(s.painLevel),
                      logged: _isLoggedSymptom(s),
                      onTap: () {
                        setState(() {
                          _query = s.title;
                          _searchCtrl.text = s.title;
                          _filter = 'All';
                        });
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v),
                style: const TextStyle(
                  color: _SymPeach.ink,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  hintText: 'Search symptoms (nausea, back pain…)',
                  hintStyle: const TextStyle(
                    color: _SymPeach.inkSoft,
                    fontWeight: FontWeight.w500,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: _SymPeach.magenta,
                  ),
                  filled: true,
                  fillColor: _SymPeach.white.withValues(alpha: 0.92),
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: _SymPeach.bgMid),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: _SymPeach.bgMid),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: _SymPeach.magenta,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final f in filters) ...[
                      GestureDetector(
                        onTap: () => setState(() => _filter = f),
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _filter == f
                                ? _SymPeach.magenta
                                : _SymPeach.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _filter == f
                                  ? _SymPeach.magenta
                                  : _SymPeach.bgMid,
                            ),
                          ),
                          child: Text(
                            f,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: _filter == f
                                  ? _SymPeach.white
                                  : _SymPeach.ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${symptoms.length} guide${symptoms.length == 1 ? '' : 's'}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: _SymPeach.inkSoft,
                ),
              ),
              const SizedBox(height: 10),
              for (final s in symptoms)
                _SymptomCard(
                  symptom: s,
                  emoji: _emojiFor(s.kind),
                  levelColor: _levelColor(s.painLevel),
                  logged: _isLoggedSymptom(s),
                  initiallyOpen: widget.highlightTitle != null &&
                      s.title.toLowerCase() ==
                          widget.highlightTitle!.toLowerCase(),
                  onLogFeeling: (_logging || _checkInCompleted)
                      ? null
                      : () => _logFeeling(s),
                ),
              if (symptoms.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      'No matching symptoms. Try another word or filter.',
                      style: TextStyle(
                        color: _SymPeach.inkSoft,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _SymPeach.cream,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: _SymPeach.bgMid),
                ),
                child: const Text(
                  'Guidance only — contact your doctor or midwife for personal advice. In an emergency, go to hospital or call local emergency services.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: _SymPeach.inkSoft,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _UrgentCard extends StatelessWidget {
  const _UrgentCard({required this.flags});

  final List<String> flags;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F0),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFFD2C2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Text('🚨', style: TextStyle(fontSize: 16)),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Call your clinician urgently if',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _SymPeach.coral,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final flag in flags) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.circle,
                      size: 7,
                      color: _SymPeach.coral,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      flag,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        fontWeight: FontWeight.w600,
                        color: _SymPeach.inkSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SpotlightCard extends StatelessWidget {
  const _SpotlightCard({
    required this.symptom,
    required this.emoji,
    required this.levelColor,
    required this.logged,
    required this.onTap,
  });

  final PregnantSymptom symptom;
  final String emoji;
  final Color levelColor;
  final bool logged;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 200,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: _SymPeach.white.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: logged ? _SymPeach.magenta : _SymPeach.bgMid,
            width: logged ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(emoji, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    symptom.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: _SymPeach.ink,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            if (logged)
              const Text(
                'Logged today',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: _SymPeach.magenta,
                ),
              )
            else
              Text(
                symptom.painLevel.label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: levelColor,
                ),
              ),
            const SizedBox(height: 2),
            Text(
              symptom.howCommon,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: _SymPeach.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SymptomCard extends StatefulWidget {
  const _SymptomCard({
    required this.symptom,
    required this.emoji,
    required this.levelColor,
    required this.logged,
    this.initiallyOpen = false,
    this.onLogFeeling,
  });

  final PregnantSymptom symptom;
  final String emoji;
  final Color levelColor;
  final bool logged;
  final bool initiallyOpen;
  final VoidCallback? onLogFeeling;

  @override
  State<_SymptomCard> createState() => _SymptomCardState();
}

class _SymptomCardState extends State<_SymptomCard> {
  late bool _open = widget.initiallyOpen;

  @override
  Widget build(BuildContext context) {
    final symptom = widget.symptom;
    final levelColor = widget.levelColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _SymPeach.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: widget.logged ? _SymPeach.magenta : _SymPeach.bgMid,
          width: widget.logged ? 1.5 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE0EC),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Image.asset(
                        symptom.imageAsset,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Center(
                          child: Text(
                            widget.emoji,
                            style: const TextStyle(fontSize: 24),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  symptom.title,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: _SymPeach.ink,
                                  ),
                                ),
                              ),
                              if (widget.logged)
                                Container(
                                  margin: const EdgeInsets.only(left: 6),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _SymPeach.magenta
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: const Text(
                                    'Today',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: _SymPeach.magenta,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${symptom.kindLabel} · ${symptom.howCommon}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: _SymPeach.inkSoft,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              for (var i = 1; i <= 4; i++) ...[
                                Expanded(
                                  child: Container(
                                    height: 5,
                                    margin: EdgeInsets.only(
                                      right: i < 4 ? 3 : 0,
                                    ),
                                    decoration: BoxDecoration(
                                      color: i <= symptom.painLevel.score
                                          ? levelColor
                                          : const Color(0xFFFFE8DC),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(width: 8),
                              Text(
                                symptom.painLevel.label,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: levelColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      _open
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      color: _SymPeach.magenta,
                    ),
                  ],
                ),
                if (_open) ...[
                  const SizedBox(height: 12),
                  const Divider(height: 1, color: _SymPeach.bgMid),
                  const SizedBox(height: 10),
                  _MiniBlock(
                    title: 'What it feels like',
                    body: symptom.whatItFeelsLike,
                    emoji: '💭',
                  ),
                  _MiniBlock(
                    title: 'What may help',
                    body: symptom.whatHelps,
                    emoji: '🫶',
                  ),
                  _MiniBlock(
                    title: 'Call your doctor if',
                    body: symptom.seekCareIf,
                    emoji: '📞',
                    accent: true,
                  ),
                  const SizedBox(height: 4),
                  if (widget.onLogFeeling != null) ...[
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: widget.logged ? null : widget.onLogFeeling,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _SymPeach.magenta,
                          side: const BorderSide(color: _SymPeach.magenta),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: Icon(
                          widget.logged
                              ? Icons.check_circle_outline_rounded
                              : Icons.add_circle_outline_rounded,
                          size: 18,
                        ),
                        label: Text(
                          widget.logged
                              ? 'Already in today’s log'
                              : 'I’m feeling this today',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ] else ...[
                  const SizedBox(height: 8),
                  Text(
                    'Tap for relief tips & when to call',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: _SymPeach.magenta.withValues(alpha: 0.9),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MiniBlock extends StatelessWidget {
  const _MiniBlock({
    required this.title,
    required this.body,
    required this.emoji,
    this.accent = false,
  });

  final String title;
  final String body;
  final String emoji;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      decoration: BoxDecoration(
        color: accent ? const Color(0xFFFFF1F0) : _SymPeach.cream,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: accent ? const Color(0xFFFFD2C2) : _SymPeach.bgMid,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$emoji $title',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: accent ? _SymPeach.coral : _SymPeach.magenta,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: const TextStyle(
              fontSize: 12.5,
              color: _SymPeach.inkSoft,
              height: 1.4,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
