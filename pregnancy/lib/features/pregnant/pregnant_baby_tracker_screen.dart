import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import 'pregnant_baby_growth_guide.dart';
import 'pregnant_baby_size.dart';
import 'pregnant_fetus_stages.dart';
import 'pregnant_fetus_view.dart';
import 'pregnant_needs_dates_gate.dart';

abstract final class _GrowPeach {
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

class PregnantBabyTrackerScreen extends StatefulWidget {
  const PregnantBabyTrackerScreen({
    super.key,
    this.weeksPregnant,
    this.journeyId,
  });

  final int? weeksPregnant;
  final String? journeyId;

  @override
  State<PregnantBabyTrackerScreen> createState() =>
      _PregnantBabyTrackerScreenState();
}

class _PregnantBabyTrackerScreenState extends State<PregnantBabyTrackerScreen> {
  bool _loading = true;
  bool _saving = false;

  late int _week;
  late int _myWeek;
  late int _day;
  late int _myDay;

  final Set<int> _bookmarks = {};
  final Map<String, String> _notesByWeek = {};
  List<Map<String, dynamic>> _entries = [];

  final TextEditingController _noteCtrl = TextEditingController();
  final ScrollController _weekStripCtrl = ScrollController();

  String get _journeyId =>
      widget.journeyId ??
      UserPreferences.instance.journeyId ??
      'pregnant';

  BabyGrowthWeek get _info => PregnantBabyGrowthGuide.forWeek(_week);

  bool get _isMyWeek => _week == _myWeek;
  bool get _isMyDay => _day == _myDay;
  bool get _isBookmarked => _bookmarks.contains(_week);

  String get _weekNote => _notesByWeek['$_week'] ?? '';

  bool get _hasDates => UserPreferences.instance.hasPregnancyDates;

  List<Map<String, dynamic>> get _weekEntries => [
        for (final e in _entries)
          if (((e['week'] as num?)?.toInt() ?? 0) == _week) e,
      ];

  List<String> get _careNudges {
    final w = _week;
    if (w <= 13) {
      return const [
        'Take prenatals with food if your stomach feels tender.',
        'Rest is productive — early building needs energy.',
        'Call care for heavy bleeding or severe pain.',
      ];
    }
    if (w <= 27) {
      return const [
        'Notice movement patterns when they become regular.',
        'Hydration and short walks ease swelling and back strain.',
        'Keep anatomy / glucose appointments on your calendar.',
      ];
    }
    return const [
      'Draft a hospital bag and birth preferences.',
      'Know reduced-movement guidance from your clinician.',
      'Save your care team’s number for quick access.',
    ];
  }

  @override
  void initState() {
    super.initState();
    _myDay = UserPreferences.instance.gestationalDays.clamp(
      PregnantFetusStages.minDay,
      PregnantFetusStages.maxDay,
    );
    _myWeek = (widget.weeksPregnant ??
            UserPreferences.instance.currentPregnancyWeek)
        .clamp(
      PregnantBabyGrowthGuide.minWeek,
      PregnantBabyGrowthGuide.maxWeek,
    );
    _day = _myDay;
    _week = _myWeek;
    if (UserPreferences.instance.hasPregnancyDates) {
      _load();
    } else {
      _loading = false;
    }
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    _weekStripCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await UserRepository.instance.getBabyGrowthProgress(
        journeyId: _journeyId,
      );
      if (!mounted) return;
      final bookmarks = <int>{
        for (final w in (data['bookmarkedWeeks'] as List?) ?? const [])
          if (w is num)
            w.toInt().clamp(
              PregnantBabyGrowthGuide.minWeek,
              PregnantBabyGrowthGuide.maxWeek,
            ),
      };
      final notes = <String, String>{};
      final notesRaw = data['notesByWeek'];
      if (notesRaw is Map) {
        notesRaw.forEach((k, v) {
          final text = v?.toString().trim() ?? '';
          if (text.isNotEmpty) notes[k.toString()] = text;
        });
      }
      final entries = <Map<String, dynamic>>[
        for (final e in (data['entries'] as List?) ?? const [])
          if (e is Map) Map<String, dynamic>.from(e),
      ];

      setState(() {
        _week = _myWeek;
        _day = _myDay;
        _bookmarks
          ..clear()
          ..addAll(bookmarks);
        _notesByWeek
          ..clear()
          ..addAll(notes);
        _entries = entries;
        _noteCtrl.text = notes['$_week'] ?? '';
        _loading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollWeekStrip());
      try {
        await UserRepository.instance.setBabyGrowthViewedWeek(
          journeyId: _journeyId,
          week: _myWeek,
        );
      } catch (_) {}
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  void _scrollWeekStrip() {
    if (!_weekStripCtrl.hasClients) return;
    final index = _week - PregnantBabyGrowthGuide.minWeek;
    final target = (index * 56.0) - 80;
    _weekStripCtrl.animateTo(
      target.clamp(0.0, _weekStripCtrl.position.maxScrollExtent),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _selectWeek(int week, {bool persist = true}) async {
    final clamped = week.clamp(
      PregnantBabyGrowthGuide.minWeek,
      PregnantBabyGrowthGuide.maxWeek,
    );
    HapticFeedback.selectionClick();
    final day = clamped == _myWeek
        ? _myDay
        : (clamped * 7).clamp(
            PregnantFetusStages.minDay,
            PregnantFetusStages.maxDay,
          );
    setState(() {
      _week = clamped;
      _day = day;
      _noteCtrl.text = _notesByWeek['$clamped'] ?? '';
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollWeekStrip());
    if (!persist) return;
    try {
      await UserRepository.instance.setBabyGrowthViewedWeek(
        journeyId: _journeyId,
        week: clamped,
      );
    } catch (_) {}
  }

  Future<void> _selectDay(int day, {bool persist = true}) async {
    final clamped = day.clamp(
      PregnantFetusStages.minDay,
      PregnantFetusStages.maxDay,
    );
    HapticFeedback.selectionClick();
    final week = PregnantFetusStages.weekFromDay(clamped).clamp(
      PregnantBabyGrowthGuide.minWeek,
      PregnantBabyGrowthGuide.maxWeek,
    );
    setState(() {
      _day = clamped;
      _week = week;
      _noteCtrl.text = _notesByWeek['$week'] ?? '';
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollWeekStrip());
    if (!persist) return;
    try {
      await UserRepository.instance.setBabyGrowthViewedWeek(
        journeyId: _journeyId,
        week: week,
      );
    } catch (_) {}
  }

  Future<void> _toggleBookmark() async {
    HapticFeedback.lightImpact();
    setState(() {
      if (_bookmarks.contains(_week)) {
        _bookmarks.remove(_week);
      } else {
        _bookmarks.add(_week);
      }
    });
    try {
      await UserRepository.instance.toggleBabyGrowthBookmark(
        journeyId: _journeyId,
        week: _week,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save bookmark. Try again.')),
      );
    }
  }

  Future<void> _saveNote() async {
    if (_saving) return;
    setState(() => _saving = true);
    final text = _noteCtrl.text.trim();
    setState(() {
      if (text.isEmpty) {
        _notesByWeek.remove('$_week');
      } else {
        _notesByWeek['$_week'] = text;
      }
    });
    try {
      await UserRepository.instance.saveBabyGrowthWeekNote(
        journeyId: _journeyId,
        week: _week,
        note: text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            text.isEmpty ? 'Week note cleared' : 'Week $_week note saved',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save note. Try again.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _addEntrySheet() async {
    final draft = await showModalBottomSheet<_MeasurementDraft>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _GrowPeach.cream,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => _MeasurementSheet(week: _week),
    );

    if (draft == null || !mounted) return;

    if (draft.lengthCm == null &&
        draft.weightG == null &&
        draft.note.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add a measurement or note first.')),
      );
      return;
    }

    setState(() => _saving = true);
    final entry = <String, dynamic>{
      'id': 'bg_${DateTime.now().millisecondsSinceEpoch}',
      'week': _week,
      'createdAtMs': DateTime.now().millisecondsSinceEpoch,
      'source': draft.source,
      'note': draft.note,
      if (draft.lengthCm != null) 'lengthCm': draft.lengthCm,
      if (draft.weightG != null) 'weightG': draft.weightG,
    };
    try {
      await UserRepository.instance.addBabyGrowthEntry(
        journeyId: _journeyId,
        entry: entry,
      );
      if (!mounted) return;
      setState(() {
        _entries = [entry, ..._entries];
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Measurement saved')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save measurement.')),
      );
    }
  }

  Future<void> _deleteEntry(String id) async {
    setState(() {
      _entries = [for (final e in _entries) if (e['id']?.toString() != id) e];
    });
    try {
      await UserRepository.instance.deleteBabyGrowthEntry(
        journeyId: _journeyId,
        entryId: id,
      );
    } catch (_) {}
  }

  void _openTimeline() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _GrowPeach.bgTop,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          builder: (_, scrollCtrl) {
            return ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _GrowPeach.bgMid,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Size timeline',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: _GrowPeach.ink,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Friendly fruit comparisons by week. Tap any milestone to explore.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.35,
                    color: _GrowPeach.inkSoft,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 14),
                for (final w in PregnantBabyGrowthGuide.fruitMilestones)
                  _TimelineTile(
                    week: w,
                    selected: _week == w,
                    isMine: w == _myWeek,
                    onTap: () {
                      Navigator.pop(ctx);
                      _selectWeek(w);
                    },
                  ),
              ],
            );
          },
        );
      },
    );
  }

  void _onDatesAdded() {
    if (!UserPreferences.instance.hasPregnancyDates) return;
    setState(() {
      _myDay = UserPreferences.instance.gestationalDays.clamp(
        PregnantFetusStages.minDay,
        PregnantFetusStages.maxDay,
      );
      _myWeek = UserPreferences.instance.currentPregnancyWeek.clamp(
        PregnantBabyGrowthGuide.minWeek,
        PregnantBabyGrowthGuide.maxWeek,
      );
      _day = _myDay;
      _week = _myWeek;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    final size = info.sizeCompare;
    final stage = PregnantFetusStages.forDay(_day);

    final Widget content = _loading
        ? const Center(
            child: CircularProgressIndicator(color: _GrowPeach.magenta),
          )
        : ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 36),
            children: [
              _GuideBanner(
                isMyWeek: _isMyWeek,
                myWeek: _myWeek,
                viewingWeek: _week,
                ageLabel: PregnantFetusStages.ageLabel(
                  _isMyDay ? _myDay : _day,
                ),
                myAgeLabel: PregnantFetusStages.ageLabel(_myDay),
                onJumpHome: () => _selectDay(_myDay),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: PregnantFetusPager(
                  day: _day,
                  height: 300,
                  onDayChanged: _selectDay,
                ),
              ),
              const SizedBox(height: 10),
              PregnantDayStrip(
                selectedDay: _day,
                anchorDay: _myDay,
                span: 9,
                onSelect: _selectDay,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _DayNav(
                    label: 'Earlier',
                    icon: Icons.chevron_left_rounded,
                    leading: true,
                    onTap: _day <= PregnantFetusStages.minDay
                        ? null
                        : () => _selectDay(_day - 1),
                  ),
                  const Spacer(),
                  if (!_isMyDay)
                    TextButton(
                      onPressed: () => _selectDay(_myDay),
                      style: TextButton.styleFrom(
                        foregroundColor: _GrowPeach.magenta,
                      ),
                      child: const Text(
                        'Today',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  const Spacer(),
                  _DayNav(
                    label: 'Later',
                    icon: Icons.chevron_right_rounded,
                    leading: false,
                    onTap: _day >= PregnantFetusStages.maxDay
                        ? null
                        : () => _selectDay(_day + 1),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Jump by week',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: _GrowPeach.inkSoft,
                ),
              ),
              const SizedBox(height: 8),
              _WeekStrip(
                controller: _weekStripCtrl,
                selected: _week,
                myWeek: _myWeek,
                bookmarks: _bookmarks,
                onSelect: _selectWeek,
              ),
              const SizedBox(height: 16),
              _SizeHero(info: info, size: size),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      emoji: '📏',
                      label: 'Length',
                      value: info.lengthLabel,
                      caption: info.week < 20
                          ? 'Crown to rump · approx.'
                          : 'Crown to heel · approx.',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      emoji: '⚖️',
                      label: 'Weight',
                      value: info.weightLabel,
                      caption: 'Typical average',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _PeachCard(
                title: 'What’s growing this week',
                subtitle: stage.blurb,
                icon: Icons.auto_awesome_rounded,
                accent: _GrowPeach.magenta,
                child: Column(
                  children: [
                    for (var i = 0; i < info.highlights.length; i++) ...[
                      _BulletRow(
                        index: i + 1,
                        text: info.highlights[i],
                      ),
                      if (i < info.highlights.length - 1)
                        const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      info.development,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: _GrowPeach.inkSoft,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _PeachCard(
                title: 'Gentle care for you',
                subtitle: info.momTip,
                icon: Icons.favorite_rounded,
                accent: _GrowPeach.coral,
                child: Column(
                  children: [
                    for (final nudge in _careNudges) ...[
                      _CareNudge(text: nudge),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _PeachCard(
                title: 'Your week notes',
                subtitle: 'Jot clinic updates, kicks, or how you feel.',
                icon: Icons.edit_note_rounded,
                accent: _GrowPeach.teal,
                trailing: TextButton(
                  onPressed: _saving ? null : _saveNote,
                  style: TextButton.styleFrom(
                    foregroundColor: _GrowPeach.magenta,
                  ),
                  child: Text(
                    _saving ? 'Saving…' : 'Save',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                child: TextField(
                  controller: _noteCtrl,
                  maxLines: 3,
                  style: const TextStyle(
                    color: _GrowPeach.ink,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: InputDecoration(
                    hintText: _weekNote.isEmpty
                        ? 'Example: felt strong kicks after dinner…'
                        : null,
                    hintStyle: TextStyle(
                      color: _GrowPeach.inkSoft.withValues(alpha: 0.7),
                    ),
                    filled: true,
                    fillColor: _GrowPeach.white.withValues(alpha: 0.85),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _PeachCard(
                title: 'Scan measurements',
                subtitle:
                    'Optional — log numbers from your ultrasound report.',
                icon: Icons.monitor_heart_outlined,
                accent: const Color(0xFF9B5DE5),
                trailing: TextButton(
                  onPressed: _saving ? null : _addEntrySheet,
                  style: TextButton.styleFrom(
                    foregroundColor: _GrowPeach.magenta,
                  ),
                  child: const Text(
                    'Add',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                child: _weekEntries.isEmpty
                    ? const Text(
                        'No entries this week yet. Your clinician’s report is always the source of truth.',
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.4,
                          color: _GrowPeach.inkSoft,
                          fontWeight: FontWeight.w500,
                        ),
                      )
                    : Column(
                        children: [
                          for (final e in _weekEntries)
                            _EntryTile(
                              entry: e,
                              onDelete: () =>
                                  _deleteEntry(e['id']?.toString() ?? ''),
                            ),
                        ],
                      ),
              ),
              if (_bookmarks.isNotEmpty) ...[
                const SizedBox(height: 12),
                _PeachCard(
                  title: 'Saved weeks',
                  subtitle: 'Quick jump back to weeks you bookmarked.',
                  icon: Icons.bookmarks_rounded,
                  accent: _GrowPeach.magenta,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final w in (_bookmarks.toList()..sort()))
                        ActionChip(
                          label: Text(
                            w == _myWeek ? 'Week $w · yours' : 'Week $w',
                          ),
                          onPressed: () => _selectWeek(w),
                          backgroundColor: w == _week
                              ? _GrowPeach.magenta
                              : _GrowPeach.white,
                          labelStyle: TextStyle(
                            color: w == _week
                                ? _GrowPeach.white
                                : _GrowPeach.ink,
                            fontWeight: FontWeight.w700,
                          ),
                          side: BorderSide(
                            color: w == _week
                                ? _GrowPeach.magenta
                                : _GrowPeach.bgMid,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _openTimeline,
                  style: FilledButton.styleFrom(
                    backgroundColor: _GrowPeach.magenta,
                    foregroundColor: _GrowPeach.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Browse size timeline',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Averages only for comfort and curiosity — your scan and clinician guidance always come first.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: _GrowPeach.inkSoft.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          );

    return Scaffold(
      backgroundColor: _GrowPeach.bgTop,
      appBar: AppBar(
        backgroundColor: _GrowPeach.bgTop,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: _GrowPeach.ink,
          ),
        ),
        title: const Text(
          'Baby Growth',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: _GrowPeach.ink,
          ),
        ),
        centerTitle: true,
        actions: [
          if (_hasDates)
            IconButton(
              tooltip: _isBookmarked ? 'Remove save' : 'Save this week',
              onPressed: _loading ? null : _toggleBookmark,
              icon: Icon(
                _isBookmarked
                    ? Icons.bookmark_rounded
                    : Icons.bookmark_border_rounded,
                color: _GrowPeach.magenta,
              ),
            ),
        ],
      ),
      body: PregnantDatesGate(
        message:
            'Baby growth, week size, and day-by-day development unlock after you add your date.',
        onDatesAdded: _onDatesAdded,
        child: content,
      ),
    );
  }
}

class _GuideBanner extends StatelessWidget {
  const _GuideBanner({
    required this.isMyWeek,
    required this.myWeek,
    required this.viewingWeek,
    required this.ageLabel,
    required this.myAgeLabel,
    required this.onJumpHome,
  });

  final bool isMyWeek;
  final int myWeek;
  final int viewingWeek;
  final String ageLabel;
  final String myAgeLabel;
  final VoidCallback onJumpHome;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isMyWeek
              ? const [_GrowPeach.bgMid, _GrowPeach.bgDeep]
              : const [Color(0xFFFFF0E8), _GrowPeach.bgMid],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _GrowPeach.bgDeep.withValues(alpha: 0.55)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _GrowPeach.white.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isMyWeek ? Icons.spa_rounded : Icons.travel_explore_rounded,
              color: _GrowPeach.magenta,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isMyWeek
                      ? 'Your baby this week'
                      : 'Browsing week $viewingWeek',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: _GrowPeach.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isMyWeek
                      ? '$ageLabel · swipe days or tap weeks to explore ahead or behind.'
                      : 'You are $myAgeLabel (week $myWeek). Explore freely, then jump back anytime.',
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: _GrowPeach.inkSoft,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (!isMyWeek) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: onJumpHome,
                    child: const Text(
                      'Jump to my week →',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _GrowPeach.magenta,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SizeHero extends StatelessWidget {
  const _SizeHero({required this.info, required this.size});

  final BabyGrowthWeek info;
  final PregnantBabySize size;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _GrowPeach.bgMid,
            _GrowPeach.bgDeep,
            Color(0xFFE8A090),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _GrowPeach.coral.withValues(alpha: 0.16),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
          children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Week ${info.week}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: _GrowPeach.inkSoft,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'About a ${size.fruitName.toLowerCase()}',
                    style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: _GrowPeach.ink,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${info.trimesterLabel} · ${info.monthLabel}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: _GrowPeach.inkSoft,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  size.blurb,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: _GrowPeach.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
                Container(
            width: 92,
            height: 92,
            padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
              color: _GrowPeach.cream.withValues(alpha: 0.95),
                    shape: BoxShape.circle,
                    border: Border.all(
                color: _GrowPeach.white.withValues(alpha: 0.8),
                width: 2,
                    ),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                size.imageAsset,
                      fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.child_care_rounded,
                  color: _GrowPeach.magenta,
                  size: 36,
                    ),
                  ),
                ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.emoji,
    required this.label,
    required this.value,
    required this.caption,
  });

  final String emoji;
  final String label;
  final String value;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _GrowPeach.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _GrowPeach.bgMid),
      ),
                  child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
          Text('$emoji  $label', style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: _GrowPeach.inkSoft,
          )),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: _GrowPeach.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            caption,
            style: const TextStyle(
              fontSize: 11,
              color: _GrowPeach.inkSoft,
              fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
    );
  }
}

class _PeachCard extends StatelessWidget {
  const _PeachCard({
    required this.title,
    required this.child,
    required this.icon,
    required this.accent,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final IconData icon;
  final Color accent;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
        color: _GrowPeach.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _GrowPeach.bgMid),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: accent, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: _GrowPeach.ink,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          fontSize: 12.5,
                          height: 1.3,
                          color: _GrowPeach.inkSoft,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
            ],
                  ),
                  const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _BulletRow extends StatelessWidget {
  const _BulletRow({required this.index, required this.text});

  final int index;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _GrowPeach.magenta.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$index',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: _GrowPeach.magenta,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.4,
              color: _GrowPeach.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _CareNudge extends StatelessWidget {
  const _CareNudge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: _GrowPeach.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(12),
      ),
                      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
            Icons.check_circle_outline_rounded,
            size: 16,
            color: _GrowPeach.coral,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
              text,
                              style: const TextStyle(
                fontSize: 13,
                height: 1.35,
                color: _GrowPeach.ink,
                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
      ),
    );
  }
}

class _DayNav extends StatelessWidget {
  const _DayNav({
    required this.label,
    required this.icon,
    required this.leading,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool leading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(foregroundColor: _GrowPeach.inkSoft),
      child: Row(
        children: [
          if (leading) Icon(icon, size: 18),
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          if (!leading) Icon(icon, size: 18),
        ],
      ),
    );
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.controller,
    required this.selected,
    required this.myWeek,
    required this.bookmarks,
    required this.onSelect,
  });

  final ScrollController controller;
  final int selected;
  final int myWeek;
  final Set<int> bookmarks;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 58,
      child: ListView.separated(
        controller: controller,
        scrollDirection: Axis.horizontal,
        itemCount: PregnantBabyGrowthGuide.maxWeek -
            PregnantBabyGrowthGuide.minWeek +
            1,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final week = PregnantBabyGrowthGuide.minWeek + index;
          final isSelected = week == selected;
          final isMine = week == myWeek;
          final bookmarked = bookmarks.contains(week);
          return GestureDetector(
            onTap: () => onSelect(week),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 50,
              decoration: BoxDecoration(
                color: isSelected
                    ? _GrowPeach.magenta
                    : _GrowPeach.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: isMine && !isSelected
                      ? _GrowPeach.magenta.withValues(alpha: 0.5)
                      : _GrowPeach.bgMid,
                  width: isMine ? 1.6 : 1,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$week',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: isSelected ? _GrowPeach.white : _GrowPeach.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Icon(
                    bookmarked
                        ? Icons.bookmark_rounded
                        : (isMine ? Icons.circle : Icons.circle_outlined),
                    size: bookmarked || isMine ? 8 : 6,
                    color: isSelected
                        ? _GrowPeach.white.withValues(alpha: 0.85)
                        : (bookmarked || isMine
                            ? _GrowPeach.magenta
                            : _GrowPeach.bgDeep),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MeasurementDraft {
  const _MeasurementDraft({
    required this.source,
    required this.note,
    this.lengthCm,
    this.weightG,
  });

  final String source;
  final String note;
  final double? lengthCm;
  final int? weightG;
}

class _MeasurementSheet extends StatefulWidget {
  const _MeasurementSheet({required this.week});

  final int week;

  @override
  State<_MeasurementSheet> createState() => _MeasurementSheetState();
}

class _MeasurementSheetState extends State<_MeasurementSheet> {
  final TextEditingController _lengthCtrl = TextEditingController();
  final TextEditingController _weightCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();
  String _source = 'ultrasound';

  @override
  void dispose() {
    _lengthCtrl.dispose();
    _weightCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final length = double.tryParse(_lengthCtrl.text.trim());
    final weight = int.tryParse(_weightCtrl.text.trim());
    Navigator.pop(
      context,
      _MeasurementDraft(
        source: _source,
        note: _noteCtrl.text.trim(),
        lengthCm: (length != null && length > 0) ? length : null,
        weightG: (weight != null && weight > 0) ? weight : null,
      ),
    );
  }

  InputDecoration _field(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: _GrowPeach.white,
      labelStyle: const TextStyle(color: _GrowPeach.inkSoft),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: _GrowPeach.bgMid,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Log scan · Week ${widget.week}',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: _GrowPeach.ink,
                      ),
                    ),
                  const SizedBox(height: 6),
          const Text(
            'Optional values from your ultrasound. Your clinician’s numbers always win.',
            style: TextStyle(
              fontSize: 13,
              height: 1.35,
              color: _GrowPeach.inkSoft,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Text('Ultrasound'),
                  selected: _source == 'ultrasound',
                  selectedColor: _GrowPeach.magenta,
                  labelStyle: TextStyle(
                    color: _source == 'ultrasound'
                        ? _GrowPeach.white
                        : _GrowPeach.ink,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => _source = 'ultrasound'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: const Text('My note'),
                  selected: _source == 'self',
                  selectedColor: _GrowPeach.magenta,
                  labelStyle: TextStyle(
                    color:
                        _source == 'self' ? _GrowPeach.white : _GrowPeach.ink,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => setState(() => _source = 'self'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _lengthCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: _field('Length (cm)'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _weightCtrl,
                  keyboardType: TextInputType.number,
                  decoration: _field('Weight (g)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _noteCtrl,
            maxLines: 3,
            decoration: _field('Note', hint: 'EFW, position, clinic notes…'),
          ),
          const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: _save,
                      style: FilledButton.styleFrom(
                backgroundColor: _GrowPeach.magenta,
                foregroundColor: _GrowPeach.white,
                elevation: 0,
                        shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                'Save measurement',
                style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry, required this.onDelete});

  final Map<String, dynamic> entry;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final length = (entry['lengthCm'] as num?)?.toDouble();
    final weight = (entry['weightG'] as num?)?.toInt();
    final note = entry['note']?.toString() ?? '';
    final source = entry['source']?.toString() ?? 'self';
    final ms = (entry['createdAtMs'] as num?)?.toInt();
    final when = ms == null
        ? ''
        : DateTime.fromMillisecondsSinceEpoch(ms)
            .toLocal()
            .toString()
            .split(' ')
            .first;

    final parts = <String>[
      if (length != null) '${length.toStringAsFixed(1)} cm',
      if (weight != null) '$weight g',
      if (note.isNotEmpty) note,
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      decoration: BoxDecoration(
        color: _GrowPeach.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _GrowPeach.bgMid),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  parts.isEmpty ? 'Saved entry' : parts.join(' · '),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: _GrowPeach.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$source${when.isEmpty ? '' : ' · $when'}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: _GrowPeach.inkSoft,
              ),
            ),
          ],
        ),
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            color: _GrowPeach.inkSoft,
          ),
        ],
      ),
    );
  }
}

class _TimelineTile extends StatelessWidget {
  const _TimelineTile({
    required this.week,
    required this.selected,
    required this.isMine,
    required this.onTap,
  });

  final int week;
  final bool selected;
  final bool isMine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final size = PregnantBabySize.forWeek(week);
    final info = PregnantBabyGrowthGuide.forWeek(week);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: selected
              ? _GrowPeach.bgMid.withValues(alpha: 0.65)
              : _GrowPeach.cream,
        borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? _GrowPeach.magenta : _GrowPeach.bgMid,
          ),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                size.imageAsset,
                width: 52,
                height: 52,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  width: 52,
                  height: 52,
                  color: _GrowPeach.bgMid,
                  child: const Icon(
                    Icons.child_care_rounded,
                    color: _GrowPeach.magenta,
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
                    'Week $week · ${size.fruitName}${isMine ? ' · yours' : ''}',
              style: const TextStyle(
                      fontSize: 14,
                fontWeight: FontWeight.w800,
                      color: _GrowPeach.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${info.lengthLabel} · ${info.weightLabel}',
                  style: const TextStyle(
                      fontSize: 12,
                      color: _GrowPeach.inkSoft,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
            const Icon(
              Icons.chevron_right_rounded,
              color: _GrowPeach.inkSoft,
            ),
          ],
        ),
      ),
    );
  }
}
