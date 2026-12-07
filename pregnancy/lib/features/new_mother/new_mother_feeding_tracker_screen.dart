import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_baby_profile_screen.dart';
import 'new_mother_feeding_guide_screen.dart';
import 'new_mother_feeding_insights_screen.dart';

/// Feeding Tracker — Breastmilk / Formula / Solids / Other with today’s log.
class NewMotherFeedingTrackerScreen extends StatefulWidget {
  const NewMotherFeedingTrackerScreen({
    super.key,
    this.babyName = 'Baby',
    this.daysPostpartum,
  });

  final String babyName;
  final int? daysPostpartum;

  @override
  State<NewMotherFeedingTrackerScreen> createState() =>
      _NewMotherFeedingTrackerScreenState();
}

class _NewMotherFeedingTrackerScreenState
    extends State<NewMotherFeedingTrackerScreen> {
  static const _journeyId = 'new_mother';

  bool _loading = true;
  bool _saving = false;
  String _filter = 'breast'; // breast | formula | solid | other | all
  List<Map<String, dynamic>> _entries = [];
  late String _babyName = widget.babyName;
  int _daysPostpartum = 14;

  String get _todayKey => UserRepository.dailyTaskDateKey();

  List<Map<String, dynamic>> get _todayEntries {
    final list = [
      for (final e in _entries)
        if (e['dateKey']?.toString() == _todayKey) e,
    ];
    if (_filter == 'all') return list;
    return [
      for (final e in list)
        if (e['type']?.toString() == _filter) e,
    ];
  }

  String get _ageLabel {
    final days = _daysPostpartum.clamp(0, 9999);
    if (days <= 0) return 'Newborn today';
    if (days < 7) return '$days ${days == 1 ? 'Day' : 'Days'} Old';
    final weeks = days ~/ 7;
    final extra = days % 7;
    if (extra == 0) {
      return '$weeks ${weeks == 1 ? 'Week' : 'Weeks'} Old';
    }
    return '$weeks ${weeks == 1 ? 'Week' : 'Weeks'}, $extra ${extra == 1 ? 'Day' : 'Days'} Old';
  }

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _daysPostpartum = widget.daysPostpartum ?? 14;
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        UserRepository.instance.getFeedingLogs(journeyId: _journeyId),
        UserRepository.instance.hydrateLocalFromJourney(_journeyId),
      ]);
      final data = results[0] as Map<String, dynamic>;
      final journey = results[1] as Map<String, dynamic>?;

      var name = _babyName;
      var days = _daysPostpartum;
      if (journey != null) {
        final personalize = journey['personalize'];
        if (personalize is Map) {
          final map = Map<String, dynamic>.from(personalize);
          final bn = map['babyName']?.toString().trim();
          if (bn != null && bn.isNotEmpty) name = bn;
        }
        final jBaby = journey['babyName']?.toString().trim();
        if (jBaby != null && jBaby.isNotEmpty) name = jBaby;
        final d = journey['daysPostpartum'];
        if (d is num && d >= 0) days = d.round();
      }
      if (widget.daysPostpartum != null) {
        days = widget.daysPostpartum!;
      }

      final list = ((data['entries'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

      if (!mounted) return;
      setState(() {
        _babyName = name.isEmpty ? 'Baby' : name;
        _daysPostpartum = days;
        _entries = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String _typeLabel(String type) => switch (type) {
        'formula' => 'Formula',
        'solid' => 'Solids',
        'other' => 'Other',
        _ => 'Breastmilk',
      };

  IconData _typeIcon(String type) => switch (type) {
        'formula' => Icons.local_drink_outlined,
        'solid' => Icons.restaurant_rounded,
        'other' => Icons.shopping_bag_outlined,
        _ => Icons.water_drop_rounded,
      };

  String _formatTime(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    final period = d.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  String _detailLine(Map<String, dynamic> e) {
    final type = e['type']?.toString() ?? 'breast';
    final label = _typeLabel(type);
    final left = (e['leftMin'] as num?)?.toInt() ?? 0;
    final right = (e['rightMin'] as num?)?.toInt() ?? 0;
    final mins = (e['durationMin'] as num?)?.toInt() ?? 0;
    final ml = (e['amountMl'] as num?)?.toInt() ?? 0;
    final food = (e['foodLabel'] ?? '').toString().trim();
    final note = (e['note'] ?? '').toString().trim();

    if (type == 'breast') {
      if (left > 0 || right > 0) {
        final parts = <String>[
          if (left > 0) 'L $left min',
          if (right > 0) 'R $right min',
        ];
        return '$label (${parts.join(', ')})';
      }
      if (mins > 0) return '$label ($mins min)';
      return label;
    }
    if (type == 'formula') {
      return ml > 0 ? '$label ($ml ml)' : label;
    }
    if (type == 'solid') {
      if (food.isNotEmpty && ml > 0) return '$label ($food · $ml ml)';
      if (food.isNotEmpty) return '$label ($food)';
      if (ml > 0) return '$label ($ml ml)';
      return label;
    }
    if (note.isNotEmpty) return '$label ($note)';
    if (mins > 0) return '$label ($mins min)';
    return label;
  }

  Future<void> _saveEntry(Map<String, dynamic> entry) async {
    setState(() => _saving = true);
    try {
      await UserRepository.instance.addFeedingLog(
        journeyId: _journeyId,
        entry: entry,
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Feeding saved'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openAdd({String? initialType}) async {
    final type = initialType ??
        (_filter == 'all' ? 'breast' : _filter);
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => _AddFeedingScreen(initialType: type),
      ),
    );
    if (result == null || !mounted) return;
    await _saveEntry(result);
  }

  Future<void> _openInsights() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NewMotherFeedingInsightsScreen(babyName: _babyName),
      ),
    );
  }

  Future<void> _openGuide() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NewMotherFeedingGuideScreen(babyName: _babyName),
      ),
    );
  }

  Future<void> _openLog() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _FeedingLogScreen(
          entries: _entries,
          typeLabel: _typeLabel,
          typeIcon: _typeIcon,
          detailLine: _detailLine,
          formatTime: _formatTime,
        ),
      ),
    );
  }

  Future<void> _openProfile() async {
    final result = await Navigator.of(context).push<NewMotherBabyProfileData>(
      MaterialPageRoute(
        builder: (_) => NewMotherBabyProfileScreen(
          initial: NewMotherBabyProfileData(
            name: _babyName,
            weightKg: 3.5,
            heightCm: 50,
            feeding: 'Breastfeeding',
            birthDate:
                DateTime.now().subtract(Duration(days: _daysPostpartum)),
          ),
          daysPostpartum: _daysPostpartum,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _babyName = result.name);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
              child: SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Text(
                      'Feeding Tracker',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                    if (_saving)
                      const Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: EdgeInsets.only(right: 12),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.magenta,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppColors.magenta),
                    )
                  : RefreshIndicator(
                      color: AppColors.magenta,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                        children: [
                          _BabyCard(
                            name: _babyName,
                            ageLabel: _ageLabel,
                            onTap: _openProfile,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _LinkChip(
                                  label: 'Insights',
                                  icon: Icons.insights_rounded,
                                  onTap: _openInsights,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _LinkChip(
                                  label: 'Guide',
                                  icon: Icons.menu_book_rounded,
                                  onTap: _openGuide,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _TypeGrid(
                            selected: _filter,
                            onSelected: (t) {
                              setState(() => _filter = t);
                            },
                            onQuickAdd: (t) => _openAdd(initialType: t),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  "Today's Feeding",
                                  style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textDark,
                                  ),
                                ),
                              ),
                              InkWell(
                                onTap: _openLog,
                                borderRadius: BorderRadius.circular(8),
                                child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'View Log',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.magenta,
                                        ),
                                      ),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        size: 18,
                                        color: AppColors.magenta,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppColors.ringPink),
                            ),
                            child: _todayEntries.isEmpty
                                ? const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 28,
                                    ),
                                    child: Center(
                                      child: Text(
                                        'No feeds logged yet today.\nTap + Add Feeding to start.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          height: 1.4,
                                          fontWeight: FontWeight.w500,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ),
                                  )
                                : Column(
                                    children: [
                                      for (var i = 0;
                                          i < _todayEntries.length;
                                          i++) ...[
                                        if (i > 0)
                                          Divider(
                                            height: 1,
                                            color: AppColors.ringPink
                                                .withValues(alpha: 0.7),
                                          ),
                                        _FeedRow(
                                          entry: _todayEntries[i],
                                          icon: _typeIcon(
                                            _todayEntries[i]['type']
                                                    ?.toString() ??
                                                'breast',
                                          ),
                                          timeLabel: _formatTime(
                                            DateTime
                                                .fromMillisecondsSinceEpoch(
                                              (_todayEntries[i]['createdAtMs']
                                                          as num?)
                                                      ?.toInt() ??
                                                  0,
                                            ),
                                          ),
                                          detail: _detailLine(_todayEntries[i]),
                                        ),
                                      ],
                                    ],
                                  ),
                          ),
                        ],
                      ),
                    ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _saving ? null : () => _openAdd(),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.magenta,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    child: const Text(
                      '+ Add Feeding',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LinkChip extends StatelessWidget {
  const _LinkChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.ringPink),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: AppColors.magenta),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BabyCard extends StatelessWidget {
  const _BabyCard({
    required this.name,
    required this.ageLabel,
    required this.onTap,
  });

  final String name;
  final String ageLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFE4EE), Color(0xFFF8D6E8)],
            ),
            border: Border.all(color: AppColors.ringPink, width: 1.2),
          ),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2.5),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  'assets/images/new_mother_baby_face.png',
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: AppColors.white,
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.child_care_rounded,
                      color: AppColors.magenta,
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
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ageLabel,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textMuted,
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

class _TypeGrid extends StatelessWidget {
  const _TypeGrid({
    required this.selected,
    required this.onSelected,
    required this.onQuickAdd,
  });

  final String selected;
  final ValueChanged<String> onSelected;
  final ValueChanged<String> onQuickAdd;

  @override
  Widget build(BuildContext context) {
    final items = <({String id, String label, IconData icon})>[
      (id: 'breast', label: 'Breastmilk', icon: Icons.water_drop_rounded),
      (id: 'formula', label: 'Formula', icon: Icons.local_drink_outlined),
      (id: 'solid', label: 'Solids', icon: Icons.restaurant_rounded),
      (id: 'other', label: 'Other', icon: Icons.shopping_bag_outlined),
    ];

    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: _TypeTile(
              label: items[i].label,
              icon: items[i].icon,
              selected: selected == items[i].id,
              onTap: () => onSelected(items[i].id),
              onLongPress: () => onQuickAdd(items[i].id),
            ),
          ),
        ],
      ],
    );
  }
}

class _TypeTile extends StatelessWidget {
  const _TypeTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.magenta : AppColors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? AppColors.magenta
                  : AppColors.ringPink,
              width: 1.2,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            child: Column(
              children: [
                Icon(
                  icon,
                  size: 26,
                  color: selected ? Colors.white : const Color(0xFF8B4F9A),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : AppColors.textDark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedRow extends StatelessWidget {
  const _FeedRow({
    required this.entry,
    required this.icon,
    required this.timeLabel,
    required this.detail,
  });

  final Map<String, dynamic> entry;
  final IconData icon;
  final String timeLabel;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFFDEAF1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.magenta, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  timeLabel,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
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

// ─── Add Feeding ────────────────────────────────────────────────────────────

class _AddFeedingScreen extends StatefulWidget {
  const _AddFeedingScreen({required this.initialType});

  final String initialType;

  @override
  State<_AddFeedingScreen> createState() => _AddFeedingScreenState();
}

class _AddFeedingScreenState extends State<_AddFeedingScreen> {
  late String _type;
  late DateTime _startAt;
  int _leftMin = 15;
  int _rightMin = 12;
  int _amountMl = 90;
  int _otherMin = 10;
  final _notesCtrl = TextEditingController();
  final _foodCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _type = switch (widget.initialType) {
      'formula' || 'solid' || 'other' || 'breast' => widget.initialType,
      _ => 'breast',
    };
    _startAt = DateTime.now();
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    _foodCtrl.dispose();
    super.dispose();
  }

  String _startLabel() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(_startAt.year, _startAt.month, _startAt.day);
    final h = _startAt.hour % 12 == 0 ? 12 : _startAt.hour % 12;
    final m = _startAt.minute.toString().padLeft(2, '0');
    final period = _startAt.hour >= 12 ? 'PM' : 'AM';
    final dayLabel = day == today
        ? 'Today'
        : day == today.subtract(const Duration(days: 1))
            ? 'Yesterday'
            : '${_startAt.day}/${_startAt.month}';
    return '$dayLabel, $h:$m $period';
  }

  Future<void> _pickStart() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _startAt,
      firstDate: DateTime.now().subtract(const Duration(days: 14)),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.magenta,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_startAt),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.magenta,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (time == null || !mounted) return;
    setState(() {
      _startAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  void _save() {
    final left = _type == 'breast' ? _leftMin : 0;
    final right = _type == 'breast' ? _rightMin : 0;
    final side = left > 0 && right > 0
        ? 'both'
        : left > 0
            ? 'left'
            : right > 0
                ? 'right'
                : 'none';
    final duration = switch (_type) {
      'breast' => left + right,
      'other' => _otherMin,
      _ => 0,
    };
    final amount = (_type == 'formula' || _type == 'solid') ? _amountMl : 0;

    Navigator.of(context).pop(<String, dynamic>{
      'createdAtMs': _startAt.millisecondsSinceEpoch,
      'dateKey': UserRepository.dailyTaskDateKey(_startAt),
      'type': _type,
      'side': side,
      'leftMin': left,
      'rightMin': right,
      'durationMin': duration,
      'amountMl': amount,
      'foodLabel': _type == 'solid' ? _foodCtrl.text.trim() : '',
      'note': _notesCtrl.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.softPink,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
              child: SizedBox(
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Text(
                      'Add Feeding',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textDark,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: AppColors.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0F0F2),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Row(
                      children: [
                        for (final t in const [
                          ('breast', 'Breastmilk'),
                          ('formula', 'Formula'),
                          ('solid', 'Solids'),
                          ('other', 'Other'),
                        ])
                          Expanded(
                            child: Material(
                              color: _type == t.$1
                                  ? AppColors.magenta
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(24),
                              child: InkWell(
                                onTap: () => setState(() => _type = t.$1),
                                borderRadius: BorderRadius.circular(24),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 10),
                                  child: Text(
                                    t.$2,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: _type == t.$1
                                          ? Colors.white
                                          : AppColors.textMuted,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Start Time',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Material(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      onTap: _pickStart,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.ringPink),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_month_rounded,
                              color: Color(0xFF8B4F9A),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _startLabel(),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              color: AppColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _type == 'breast' || _type == 'other'
                        ? 'Duration / Amount'
                        : 'Amount',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_type == 'breast') ...[
                    _StepperRow(
                      label: 'Left Breast',
                      valueLabel: '$_leftMin min',
                      onMinus: () => setState(
                        () => _leftMin = (_leftMin - 1).clamp(0, 60),
                      ),
                      onPlus: () => setState(
                        () => _leftMin = (_leftMin + 1).clamp(0, 60),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _StepperRow(
                      label: 'Right Breast',
                      valueLabel: '$_rightMin min',
                      onMinus: () => setState(
                        () => _rightMin = (_rightMin - 1).clamp(0, 60),
                      ),
                      onPlus: () => setState(
                        () => _rightMin = (_rightMin + 1).clamp(0, 60),
                      ),
                    ),
                  ] else if (_type == 'formula' || _type == 'solid') ...[
                    if (_type == 'solid') ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.ringPink),
                        ),
                        child: TextField(
                          controller: _foodCtrl,
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            hintText: 'Food (e.g., rice cereal)',
                            hintStyle: TextStyle(
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    _StepperRow(
                      label: _type == 'formula' ? 'Formula' : 'Amount',
                      valueLabel: '$_amountMl ml',
                      onMinus: () => setState(
                        () => _amountMl = (_amountMl - 10).clamp(0, 300),
                      ),
                      onPlus: () => setState(
                        () => _amountMl = (_amountMl + 10).clamp(0, 300),
                      ),
                    ),
                  ] else
                    _StepperRow(
                      label: 'Duration',
                      valueLabel: '$_otherMin min',
                      onMinus: () => setState(
                        () => _otherMin = (_otherMin - 1).clamp(0, 120),
                      ),
                      onPlus: () => setState(
                        () => _otherMin = (_otherMin + 1).clamp(0, 120),
                      ),
                    ),
                  const SizedBox(height: 18),
                  const Text(
                    'Notes (optional)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.ringPink),
                    ),
                    child: TextField(
                      controller: _notesCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        hintText: 'e.g., fed well, no spit-up',
                        hintStyle: TextStyle(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textDark,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.magenta,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    child: const Text(
                      'Save',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.valueLabel,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String valueLabel;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.ringPink),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
          ),
          _RoundIconButton(icon: Icons.remove_rounded, onTap: onMinus),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              valueLabel,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
          ),
          _RoundIconButton(icon: Icons.add_rounded, onTap: onPlus),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.magenta,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 30,
          height: 30,
          child: Icon(icon, size: 18, color: Colors.white),
        ),
      ),
    );
  }
}

// ─── Full log ───────────────────────────────────────────────────────────────

class _FeedingLogScreen extends StatelessWidget {
  const _FeedingLogScreen({
    required this.entries,
    required this.typeLabel,
    required this.typeIcon,
    required this.detailLine,
    required this.formatTime,
  });

  final List<Map<String, dynamic>> entries;
  final String Function(String) typeLabel;
  final IconData Function(String) typeIcon;
  final String Function(Map<String, dynamic>) detailLine;
  final String Function(DateTime) formatTime;

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<Map<String, dynamic>>>{};
    final order = <String>[];
    final todayKey = UserRepository.dailyTaskDateKey();
    final yesterdayKey = UserRepository.dailyTaskDateKey(
      DateTime.now().subtract(const Duration(days: 1)),
    );

    for (final e in entries) {
      final key = e['dateKey']?.toString() ?? todayKey;
      if (!groups.containsKey(key)) {
        groups[key] = [];
        order.add(key);
      }
      groups[key]!.add(e);
    }

    return Scaffold(
      backgroundColor: AppColors.softPink,
      appBar: AppBar(
        backgroundColor: AppColors.softPink,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: AppColors.textDark,
          ),
        ),
        title: const Text(
          'Feeding Log',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        centerTitle: true,
      ),
      body: entries.isEmpty
          ? const Center(
              child: Text(
                'No feeding history yet.',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              itemCount: order.length,
              itemBuilder: (context, i) {
                final key = order[i];
                final list = groups[key]!;
                final title = key == todayKey
                    ? 'Today'
                    : key == yesterdayKey
                        ? 'Yesterday'
                        : key;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.ringPink),
                        ),
                        child: Column(
                          children: [
                            for (var j = 0; j < list.length; j++) ...[
                              if (j > 0)
                                Divider(
                                  height: 1,
                                  color: AppColors.ringPink
                                      .withValues(alpha: 0.7),
                                ),
                              _FeedRow(
                                entry: list[j],
                                icon: typeIcon(
                                  list[j]['type']?.toString() ?? 'breast',
                                ),
                                timeLabel: formatTime(
                                  DateTime.fromMillisecondsSinceEpoch(
                                    (list[j]['createdAtMs'] as num?)
                                            ?.toInt() ??
                                        0,
                                  ),
                                ),
                                detail: detailLine(list[j]),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
