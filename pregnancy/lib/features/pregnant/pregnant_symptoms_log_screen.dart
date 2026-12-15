import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import 'pregnant_needs_dates_gate.dart';
import 'pregnant_pain_assessment_screen.dart';
import 'pregnant_symptom_guide.dart';
import 'pregnant_symptom_links.dart';
import 'pregnant_symptoms_health_screen.dart';
import 'pregnant_symptoms_screen.dart';
import 'pregnant_water_reminder_screen.dart';

abstract final class _LogPeach {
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

class _LogItem {
  const _LogItem({
    required this.id,
    required this.label,
    required this.emoji,
  });

  final String id;
  final String label;
  final String emoji;
}

class _LogCategory {
  const _LogCategory({
    required this.id,
    required this.title,
    required this.accent,
    required this.chipFill,
    required this.items,
    this.subtitle,
    this.icon = Icons.favorite_outline_rounded,
  });

  final String id;
  final String title;
  final String? subtitle;
  final Color accent;
  final Color chipFill;
  final List<_LogItem> items;
  final IconData icon;
}

const _categories = <_LogCategory>[
  _LogCategory(
    id: 'mood',
    title: 'Mood',
    icon: Icons.emoji_emotions_outlined,
    accent: Color(0xFFE06A45),
    chipFill: Color(0xFFFFE8DC),
    items: [
      _LogItem(id: 'mood_calm', label: 'Calm', emoji: '😌'),
      _LogItem(id: 'mood_happy', label: 'Happy', emoji: '😊'),
      _LogItem(id: 'mood_energetic', label: 'Energetic', emoji: '⚡'),
      _LogItem(id: 'mood_swings', label: 'Mood swings', emoji: '🎭'),
      _LogItem(id: 'mood_irritated', label: 'Irritated', emoji: '😤'),
      _LogItem(id: 'mood_sad', label: 'Sad', emoji: '😢'),
      _LogItem(id: 'mood_anxious', label: 'Anxious', emoji: '😰'),
      _LogItem(id: 'mood_low_energy', label: 'Low energy', emoji: '😮‍💨'),
      _LogItem(id: 'mood_confused', label: 'Confused', emoji: '😕'),
      _LogItem(id: 'mood_emotional', label: 'Emotional', emoji: '🥺'),
    ],
  ),
  _LogCategory(
    id: 'symptoms',
    title: 'Symptoms',
    icon: Icons.healing_outlined,
    accent: Color(0xFFC24D7F),
    chipFill: Color(0xFFFFE8F0),
    items: [
      _LogItem(id: 'sym_nausea', label: 'Nausea', emoji: '🤢'),
      _LogItem(id: 'sym_vomiting', label: 'Vomiting', emoji: '🤮'),
      _LogItem(id: 'sym_headache', label: 'Headache', emoji: '🤕'),
      _LogItem(id: 'sym_backache', label: 'Backache', emoji: '🦴'),
      _LogItem(id: 'sym_cramps', label: 'Cramps', emoji: '💢'),
      _LogItem(id: 'sym_breast', label: 'Breast tenderness', emoji: '🩷'),
      _LogItem(id: 'sym_dizziness', label: 'Dizziness', emoji: '😵‍💫'),
      _LogItem(id: 'sym_fatigue', label: 'Fatigue', emoji: '😴'),
      _LogItem(id: 'sym_swelling', label: 'Swelling', emoji: '🦵'),
      _LogItem(id: 'sym_heartburn', label: 'Heartburn', emoji: '🔥'),
      _LogItem(id: 'sym_pelvic', label: 'Pelvic pressure', emoji: '🤰'),
      _LogItem(id: 'sym_braxton', label: 'Braxton Hicks', emoji: '〰️'),
      _LogItem(id: 'sym_short_breath', label: 'Short of breath', emoji: '😮'),
      _LogItem(id: 'sym_none', label: 'Feeling fine', emoji: '✨'),
    ],
  ),
  _LogCategory(
    id: 'digestion',
    title: 'Digestion',
    icon: Icons.restaurant_outlined,
    accent: Color(0xFFD48A2E),
    chipFill: Color(0xFFFFF0E0),
    items: [
      _LogItem(id: 'dig_nausea', label: 'Nausea', emoji: '🤢'),
      _LogItem(id: 'dig_bloating', label: 'Bloating', emoji: '🎈'),
      _LogItem(id: 'dig_constipation', label: 'Constipation', emoji: '🔒'),
      _LogItem(id: 'dig_diarrhea', label: 'Diarrhea', emoji: '💧'),
      _LogItem(id: 'dig_gas', label: 'Gas', emoji: '💨'),
      _LogItem(id: 'dig_appetite_up', label: 'Hungry', emoji: '🍽️'),
      _LogItem(id: 'dig_appetite_down', label: 'Low appetite', emoji: '🥄'),
      _LogItem(id: 'dig_food_aversion', label: 'Food aversion', emoji: '🙅'),
      _LogItem(id: 'dig_cravings', label: 'Cravings', emoji: '🍫'),
    ],
  ),
  _LogCategory(
    id: 'discharge',
    title: 'Vaginal discharge',
    icon: Icons.water_drop_outlined,
    accent: Color(0xFF9B5DE5),
    chipFill: Color(0xFFF6EDFF),
    items: [
      _LogItem(id: 'dis_normal', label: 'Normal / milky', emoji: '🤍'),
      _LogItem(id: 'dis_clear', label: 'Clear / stretchy', emoji: '💧'),
      _LogItem(id: 'dis_increased', label: 'Increased', emoji: '⬆️'),
      _LogItem(id: 'dis_clumpy', label: 'Clumpy white', emoji: '🟣'),
      _LogItem(id: 'dis_gray', label: 'Gray', emoji: '🩶'),
      _LogItem(id: 'dis_yellow', label: 'Yellow / green', emoji: '🟡'),
      _LogItem(id: 'dis_bloody', label: 'Spotting / blood', emoji: '🔴'),
      _LogItem(id: 'dis_odor', label: 'Unusual odor', emoji: '👃'),
      _LogItem(id: 'dis_itch', label: 'Itching', emoji: '✨'),
    ],
  ),
  _LogCategory(
    id: 'baby',
    title: 'Baby & pregnancy',
    icon: Icons.child_care_outlined,
    accent: Color(0xFFC24D7F),
    chipFill: Color(0xFFFFE8DC),
    items: [
      _LogItem(id: 'baby_kicks', label: 'Felt kicks', emoji: '🦶'),
      _LogItem(id: 'baby_less_move', label: 'Less movement', emoji: '📉'),
      _LogItem(id: 'baby_hiccups', label: 'Hiccups', emoji: '🫧'),
      _LogItem(id: 'baby_roll', label: 'Rolling / stretch', emoji: '🌊'),
      _LogItem(id: 'preg_test_pos', label: 'Test positive', emoji: '➕'),
      _LogItem(id: 'preg_test_neg', label: 'Test negative', emoji: '➖'),
      _LogItem(id: 'preg_test_faint', label: 'Faint line', emoji: '〰️'),
      _LogItem(id: 'preg_test_none', label: "Didn't take tests", emoji: '🧪'),
    ],
  ),
  _LogCategory(
    id: 'activity',
    title: 'Physical activity',
    icon: Icons.directions_walk_rounded,
    accent: Color(0xFF2F8F8A),
    chipFill: Color(0xFFE6F5F3),
    items: [
      _LogItem(id: 'act_none', label: "Didn't exercise", emoji: '🛋️'),
      _LogItem(id: 'act_walk', label: 'Walking', emoji: '🚶'),
      _LogItem(id: 'act_yoga', label: 'Yoga', emoji: '🧘'),
      _LogItem(id: 'act_stretch', label: 'Stretching', emoji: '🙆'),
      _LogItem(id: 'act_swim', label: 'Swimming', emoji: '🏊'),
      _LogItem(id: 'act_prenatal', label: 'Prenatal class', emoji: '💞'),
      _LogItem(id: 'act_gym', label: 'Light gym', emoji: '🏋️'),
      _LogItem(id: 'act_dance', label: 'Dancing', emoji: '💃'),
      _LogItem(id: 'act_cycle', label: 'Cycling', emoji: '🚴'),
    ],
  ),
  _LogCategory(
    id: 'wellness',
    title: 'Self-care',
    icon: Icons.spa_outlined,
    accent: Color(0xFFE06A45),
    chipFill: Color(0xFFFFEDE6),
    items: [
      _LogItem(id: 'well_stress', label: 'Stress', emoji: '😫'),
      _LogItem(id: 'well_meditate', label: 'Meditation', emoji: '🧘‍♀️'),
      _LogItem(id: 'well_journal', label: 'Journaling', emoji: '📓'),
      _LogItem(id: 'well_kegel', label: 'Kegel exercises', emoji: '💪'),
      _LogItem(id: 'well_breathe', label: 'Breathing exercises', emoji: '🌬️'),
      _LogItem(id: 'well_rest', label: 'Extra rest', emoji: '🛏️'),
      _LogItem(id: 'well_water', label: 'Hydrated well', emoji: '💧'),
      _LogItem(id: 'well_illness', label: 'Disease or injury', emoji: '🩹'),
    ],
  ),
  _LogCategory(
    id: 'intimacy',
    title: 'Intimacy',
    icon: Icons.favorite_outline_rounded,
    accent: Color(0xFFC24D7F),
    chipFill: Color(0xFFFFE8F0),
    items: [
      _LogItem(id: 'int_sex', label: 'Sex', emoji: '❤️'),
      _LogItem(id: 'int_touch', label: 'Sensual touch', emoji: '🤲'),
      _LogItem(id: 'int_orgasm', label: 'Orgasm', emoji: '✨'),
      _LogItem(id: 'int_drive_high', label: 'High sex drive', emoji: '🔥'),
      _LogItem(id: 'int_drive_neutral', label: 'Neutral sex drive', emoji: '😐'),
      _LogItem(id: 'int_drive_low', label: 'Low sex drive', emoji: '🧊'),
      _LogItem(id: 'int_none', label: 'None today', emoji: '🌙'),
    ],
  ),
];

class PregnantSymptomsLogScreen extends StatefulWidget {
  const PregnantSymptomsLogScreen({
    super.key,
    this.journeyId = 'pregnant',
    this.weeksPregnant,
    this.initialDate,
  });

  final String journeyId;
  final int? weeksPregnant;
  final DateTime? initialDate;

  @override
  State<PregnantSymptomsLogScreen> createState() =>
      _PregnantSymptomsLogScreenState();
}

class _PregnantSymptomsLogScreenState extends State<PregnantSymptomsLogScreen> {
  late DateTime _day;
  bool _loading = true;
  bool _saving = false;
  bool _completed = false;
  String _query = '';
  final _searchCtrl = TextEditingController();
  final Set<String> _selected = {};
  List<Map<String, dynamic>> _recent = [];

  int get _weeks =>
      (widget.weeksPregnant ?? UserPreferences.instance.currentPregnancyWeek)
          .clamp(1, 42);

  List<PregnantSymptom> get _careTips =>
      PregnantSymptomLinks.tipsForSelected(_selected, _weeks);

  bool get _canDone => !_loading && !_saving && _selected.isNotEmpty;

  bool get _isToday {
    final now = DateTime.now();
    return _day.year == now.year &&
        _day.month == now.month &&
        _day.day == now.day;
  }

  String get _dateKey => UserRepository.dailyTaskDateKey(_day);

  String get _dayTitle {
    if (_isToday) return 'Today';
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 1));
    if (_day.year == yesterday.year &&
        _day.month == yesterday.month &&
        _day.day == yesterday.day) {
      return 'Yesterday';
    }
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${_day.day} ${months[_day.month - 1]}';
  }

  String get _daySubtitle {
    if (!UserPreferences.instance.hasPregnancyDates) {
      return 'Log your last period first';
    }
    final days = UserPreferences.instance.gestationalDays;
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    final dayOnly = DateTime(_day.year, _day.month, _day.day);
    final delta = dayOnly.difference(todayOnly).inDays;
    final gDay = (days + delta).clamp(0, 294);
    final w = (gDay ~/ 7).clamp(1, 42);
    final d = gDay % 7;
    return 'Week $w · Day $d';
  }

  @override
  void initState() {
    super.initState();
    final seed = widget.initialDate ?? DateTime.now();
    _day = DateTime(seed.year, seed.month, seed.day);
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final entry = await UserRepository.instance.getSymptomLogEntry(
        journeyId: widget.journeyId,
        dateKey: _dateKey,
      );
      final recent = await UserRepository.instance.getRecentSymptomLogs(
        journeyId: widget.journeyId,
        days: 7,
      );
      if (!mounted) return;
      final map = Map<String, bool>.from(
        (entry['selected'] as Map?)?.map(
              (k, v) => MapEntry(k.toString(), v == true),
            ) ??
            const {},
      );
      final completed = entry['completed'] == true && map.values.any((v) => v);
      setState(() {
        _selected
          ..clear()
          ..addAll(map.entries.where((e) => e.value).map((e) => e.key));
        _recent = recent;
        _completed = completed;
        _loading = false;
      });
      if (completed) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          _openHealthSummary(replace: true);
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _shiftDay(int delta) async {
    final next = _day.add(Duration(days: delta));
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    if (next.isAfter(todayOnly)) return;
    setState(() => _day = next);
    await _load();
  }

  void _toggle(String id) {
    if (_completed) return;
    HapticFeedback.selectionClick();
    setState(() {
      if (_selected.contains(id)) {
        _selected.remove(id);
      } else {
        // "Feeling fine" clears other symptom chips in that category.
        if (id == 'sym_none') {
          _selected.removeWhere((e) => e.startsWith('sym_'));
        } else if (id.startsWith('sym_')) {
          _selected.remove('sym_none');
        }
        _selected.add(id);
      }
    });
  }

  Future<void> _done() async {
    if (!_canDone) return;
    setState(() => _saving = true);
    try {
      await UserRepository.instance.saveSymptomLog(
        journeyId: widget.journeyId,
        dateKey: _dateKey,
        selected: {for (final id in _selected) id: true},
        completed: true,
      );
      if (!mounted) return;
      setState(() {
        _completed = true;
        _saving = false;
      });
      await _openHealthSummary(replace: true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  Future<void> _openHealthSummary({bool replace = false}) async {
    final route = MaterialPageRoute<bool>(
      builder: (_) => PregnantSymptomsHealthScreen(
        selectedIds: Set<String>.from(_selected),
        weeksPregnant: _weeks,
        journeyId: widget.journeyId,
        dateLabel: _dayTitle,
        popResult: true,
      ),
    );
    if (replace) {
      await Navigator.of(context).pushReplacement(route);
      return;
    }
    await Navigator.of(context).push(route);
  }

  String _recentDayLabel(int dateMs) {
    final d = DateTime.fromMillisecondsSinceEpoch(dateMs);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yday';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${d.day} ${months[d.month - 1]}';
  }

  Future<void> _openGuide({PregnantSymptom? focus}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PregnantSymptomsScreen(
          weeksPregnant: _weeks,
          highlightTitle: focus?.title,
        ),
      ),
    );
  }

  List<_LogCategory> get _filteredCategories {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _categories;
    return [
      for (final cat in _categories)
        if (cat.title.toLowerCase().contains(q) ||
            cat.items.any((i) => i.label.toLowerCase().contains(q)))
          _LogCategory(
            id: cat.id,
            title: cat.title,
            subtitle: cat.subtitle,
            accent: cat.accent,
            chipFill: cat.chipFill,
            icon: cat.icon,
            items: [
              for (final i in cat.items)
                if (cat.title.toLowerCase().contains(q) ||
                    i.label.toLowerCase().contains(q))
                  i,
            ],
          ),
    ].where((c) => c.items.isNotEmpty).toList();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final categories = _filteredCategories;
    final hasDates = UserPreferences.instance.hasPregnancyDates;

    return Scaffold(
      backgroundColor: _LogPeach.bgTop,
      appBar: hasDates
          ? null
          : AppBar(
              backgroundColor: _LogPeach.bgTop,
              elevation: 0,
              leading: IconButton(
                onPressed: () => Navigator.of(context).maybePop(false),
                icon: const Icon(
                  Icons.close_rounded,
                  color: _LogPeach.ink,
                ),
              ),
              title: const Text(
                'Symptoms',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: _LogPeach.ink,
                ),
              ),
              centerTitle: true,
            ),
      body: PregnantDatesGate(
        message:
            'Symptom logging uses your pregnancy week for context. Add your date to unlock it.',
        onDatesAdded: () {
          setState(() {});
          _load();
        },
        child: Column(
          children: [
            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    _LogPeach.bgMid,
                    _LogPeach.bgTop,
                  ],
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 2, 8, 12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: () =>
                                Navigator.of(context).maybePop(false),
                            icon: const Icon(
                              Icons.close_rounded,
                              color: _LogPeach.ink,
                            ),
                          ),
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _RoundIconButton(
                                  icon: Icons.chevron_left_rounded,
                                  onTap: () => _shiftDay(-1),
                                ),
                                const SizedBox(width: 8),
                                Column(
                                  children: [
                                    Text(
                                      _dayTitle,
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                        color: _LogPeach.ink,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _LogPeach.white
                                            .withValues(alpha: 0.75),
                                        borderRadius: BorderRadius.circular(99),
                                      ),
                                      child: Text(
                                        _daySubtitle,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: _LogPeach.inkSoft,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 8),
                                _RoundIconButton(
                                  icon: Icons.chevron_right_rounded,
                                  onTap: _isToday ? null : () => _shiftDay(1),
                                  enabled: !_isToday,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Symptoms guide',
                            onPressed: () => _openGuide(),
                            icon: const Icon(
                              Icons.menu_book_rounded,
                              color: _LogPeach.magenta,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: TextField(
                          controller: _searchCtrl,
                          onChanged: (v) => setState(() => _query = v),
                          style: const TextStyle(
                            color: _LogPeach.ink,
                            fontWeight: FontWeight.w600,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search symptoms, mood, activity…',
                            hintStyle: TextStyle(
                              color: _LogPeach.inkSoft.withValues(alpha: 0.7),
                              fontWeight: FontWeight.w500,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: _LogPeach.magenta,
                            ),
                            suffixIcon: _query.isEmpty
                                ? null
                                : IconButton(
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      setState(() => _query = '');
                                    },
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      color: _LogPeach.inkSoft,
                                    ),
                                  ),
                            filled: true,
                            fillColor: _LogPeach.cream,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 0,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                color: _LogPeach.bgDeep,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: const BorderSide(
                                color: _LogPeach.magenta,
                                width: 1.4,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                        color: _LogPeach.magenta,
                      ),
                    )
                  : ListView(
                      padding:
                          EdgeInsets.fromLTRB(16, 12, 16, 110 + bottomPad),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                _LogPeach.bgMid,
                                _LogPeach.bgDeep,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: _LogPeach.white.withValues(alpha: 0.9),
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: const Icon(
                                  Icons.edit_note_rounded,
                                  color: _LogPeach.magenta,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'How do you feel?',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w900,
                                        color: _LogPeach.ink,
                                      ),
                                    ),
                                    Text(
                                      _selected.isEmpty
                                          ? 'Select at least one option, then tap Done.'
                                          : '${_selected.length} selected · tap Done to see your health summary',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: _LogPeach.inkSoft,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_selected.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _LogPeach.magenta,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    '${_selected.length}',
                                    style: const TextStyle(
                                      color: _LogPeach.white,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (_recent.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          const Text(
                            'This week',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: _LogPeach.ink,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 64,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: _recent.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (context, i) {
                                final row = _recent[i];
                                final dateMs =
                                    (row['dateMs'] as num?)?.toInt() ?? 0;
                                final count =
                                    (row['count'] as num?)?.toInt() ?? 0;
                                final key =
                                    row['dateKey']?.toString() ?? '';
                                final selectedDay = key == _dateKey;
                                return GestureDetector(
                                  onTap: () async {
                                    if (dateMs <= 0) return;
                                    final d =
                                        DateTime.fromMillisecondsSinceEpoch(
                                      dateMs,
                                    );
                                    setState(() {
                                      _day = DateTime(
                                        d.year,
                                        d.month,
                                        d.day,
                                      );
                                    });
                                    await _load();
                                  },
                                  child: Container(
                                    width: 72,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selectedDay
                                          ? _LogPeach.magenta
                                          : _LogPeach.cream,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: selectedDay
                                            ? _LogPeach.magenta
                                            : _LogPeach.bgMid,
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          _recentDayLabel(dateMs),
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                            color: selectedDay
                                                ? _LogPeach.white
                                                : _LogPeach.ink,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '$count',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w900,
                                            color: selectedDay
                                                ? _LogPeach.white
                                                : _LogPeach.magenta,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                        if (_careTips.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          const Text(
                            'Care tips for you',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: _LogPeach.ink,
                            ),
                          ),
                          const SizedBox(height: 8),
                          for (final tip in _careTips.take(3))
                            _CareTipCard(
                              symptom: tip,
                              onOpenGuide: () => _openGuide(focus: tip),
                            ),
                        ],
                        if (_selected.isNotEmpty &&
                            (PregnantSymptomLinks.suggestsHydration(
                                  _selected,
                                ) ||
                                PregnantSymptomLinks.suggestsPainTool(
                                  _selected,
                                ) ||
                                PregnantSymptomLinks.suggestsRest(
                                  _selected,
                                ))) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              if (PregnantSymptomLinks.suggestsHydration(
                                _selected,
                              ))
                                _QuickActionChip(
                                  icon: Icons.water_drop_outlined,
                                  label: 'Log water',
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            PregnantWaterReminderScreen(
                                          journeyId: widget.journeyId,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              if (PregnantSymptomLinks.suggestsPainTool(
                                _selected,
                              ))
                                _QuickActionChip(
                                  icon: Icons.healing_outlined,
                                  label: 'Pain log',
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            PregnantPainAssessmentScreen(
                                          journeyId: widget.journeyId,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              if (PregnantSymptomLinks.suggestsRest(_selected))
                                _QuickActionChip(
                                  icon: Icons.menu_book_rounded,
                                  label: 'Week guide',
                                  onTap: () => _openGuide(),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 14),
                        if (categories.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(28),
                          decoration: BoxDecoration(
                            color: _LogPeach.cream,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: _LogPeach.bgMid),
                          ),
                          child: const Text(
                            'No matching items. Try another search.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _LogPeach.inkSoft,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      else
                        for (final cat in categories) ...[
                          _CategoryCard(
                            category: cat,
                            selected: _selected,
                            onToggle: _toggle,
                          ),
                          const SizedBox(height: 12),
                        ],
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _LogPeach.cream,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _LogPeach.bgMid),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: _LogPeach.coral,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Urgent signs (heavy bleeding, severe pain, sudden swelling, reduced baby movement) need same-day clinical advice. This log is not a diagnosis.',
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: _LogPeach.inkSoft,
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
          ],
        ),
      ),
      bottomNavigationBar: !hasDates
          ? null
          : Container(
              decoration: BoxDecoration(
                color: _LogPeach.bgTop.withValues(alpha: 0.96),
                border: const Border(
                  top: BorderSide(color: _LogPeach.bgMid),
                ),
                boxShadow: [
                  BoxShadow(
                    color: _LogPeach.coral.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: SizedBox(
                    height: 54,
                    child: FilledButton(
                      onPressed: _canDone ? _done : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: _LogPeach.magenta,
                        foregroundColor: _LogPeach.white,
                        disabledBackgroundColor:
                            _LogPeach.magenta.withValues(alpha: 0.35),
                        disabledForegroundColor:
                            _LogPeach.white.withValues(alpha: 0.85),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      child: Text(
                        _saving
                            ? 'Saving…'
                            : (_selected.isEmpty
                                ? 'Select options to continue'
                                : 'Done · see my health'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _CareTipCard extends StatelessWidget {
  const _CareTipCard({
    required this.symptom,
    required this.onOpenGuide,
  });

  final PregnantSymptom symptom;
  final VoidCallback onOpenGuide;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: _LogPeach.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _LogPeach.bgMid),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  symptom.title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: _LogPeach.ink,
                  ),
                ),
              ),
              TextButton(
                onPressed: onOpenGuide,
                style: TextButton.styleFrom(
                  foregroundColor: _LogPeach.magenta,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Full guide',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            symptom.whatHelps,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: _LogPeach.inkSoft,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Call your clinician if: ${symptom.seekCareIf}',
            style: const TextStyle(
              fontSize: 11.5,
              height: 1.3,
              color: _LogPeach.coral,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  const _QuickActionChip({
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
      color: _LogPeach.white,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: _LogPeach.bgMid),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: _LogPeach.magenta),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _LogPeach.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _LogPeach.white.withValues(alpha: enabled ? 0.85 : 0.4),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: enabled ? onTap : null,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(
            icon,
            color: enabled ? _LogPeach.ink : _LogPeach.inkSoft.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.selected,
    required this.onToggle,
  });

  final _LogCategory category;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final count =
        category.items.where((i) => selected.contains(i.id)).length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: _LogPeach.cream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _LogPeach.bgMid),
        boxShadow: [
          BoxShadow(
            color: _LogPeach.coral.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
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
                  color: category.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  category.icon,
                  size: 18,
                  color: category.accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.title,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                        color: _LogPeach.ink,
                      ),
                    ),
                    if (category.subtitle != null)
                      Text(
                        category.subtitle!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: _LogPeach.inkSoft,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ),
              if (count > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: category.accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: category.accent,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in category.items)
                _SymptomChip(
                  item: item,
                  selected: selected.contains(item.id),
                  accent: category.accent,
                  fill: category.chipFill,
                  onTap: () => onToggle(item.id),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SymptomChip extends StatelessWidget {
  const _SymptomChip({
    required this.item,
    required this.selected,
    required this.accent,
    required this.fill,
    required this.onTap,
  });

  final _LogItem item;
  final bool selected;
  final Color accent;
  final Color fill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 170),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
              decoration: BoxDecoration(
                color: selected
                    ? Color.lerp(fill, accent, 0.12)
                    : _LogPeach.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected ? accent : _LogPeach.bgMid,
                  width: selected ? 1.7 : 1,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.18),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(item.emoji, style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 6),
                  Text(
                    item.label,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: selected ? _LogPeach.ink : _LogPeach.inkSoft,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Positioned(
                right: -3,
                bottom: -3,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                    border: Border.all(color: _LogPeach.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: accent.withValues(alpha: 0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    size: 12,
                    color: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
