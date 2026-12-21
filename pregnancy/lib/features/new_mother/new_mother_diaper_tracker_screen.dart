import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_bath_diaper_log_forms.dart';

const _kWetIcon = 'assets/images/diaper_icon_wet.png';
const _kDirtyIcon = 'assets/images/diaper_icon_dirty.png';
const _kMixedIcon = 'assets/images/diaper_icon_mixed.png';
const _kCalendarIcon = 'assets/images/diaper_icon_calendar.png';
const _kCardBorder = Color(0xFFF0D5DE);

const _months = [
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

String _iconFor(String type) => switch (type) {
      'dirty' => _kDirtyIcon,
      'mixed' => _kMixedIcon,
      _ => _kWetIcon,
    };

String _historyTitle(String type) => switch (type) {
      'dirty' => 'Dirty diaper',
      'mixed' => 'Mixed diaper',
      _ => 'Wet diaper',
    };

/// Diaper Tracker — wet/dirty/mixed counts, day history, and Firebase logging.
class NewMotherDiaperTrackerScreen extends StatefulWidget {
  const NewMotherDiaperTrackerScreen({super.key});

  @override
  State<NewMotherDiaperTrackerScreen> createState() =>
      _NewMotherDiaperTrackerScreenState();
}

class _NewMotherDiaperTrackerScreenState
    extends State<NewMotherDiaperTrackerScreen> {
  static const _journeyId = 'new_mother';
  static const _babyDailyTool = 'baby_daily';

  bool _loading = true;
  bool _saving = false;
  List<Map<String, dynamic>> _entries = [];
  late DateTime _day;

  String get _dayKey => UserRepository.dailyTaskDateKey(_day);

  bool get _isToday {
    final now = DateTime.now();
    return _day.year == now.year &&
        _day.month == now.month &&
        _day.day == now.day;
  }

  List<Map<String, dynamic>> get _dayEntries {
    final list = [
      for (final e in _entries)
        if (e['dateKey']?.toString() == _dayKey) e,
    ];
    list.sort((a, b) {
      final aMs = (a['createdAtMs'] as num?)?.toInt() ?? 0;
      final bMs = (b['createdAtMs'] as num?)?.toInt() ?? 0;
      return bMs.compareTo(aMs);
    });
    return list;
  }

  int _countFor(String type) =>
      _dayEntries.where((e) => (e['type']?.toString() ?? 'wet') == type).length;

  String get _dateLabel {
    final prefix = _isToday ? 'Today, ' : '';
    return '$prefix${_months[_day.month - 1]} ${_day.day}, ${_day.year}';
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _day = DateTime(now.year, now.month, now.day);
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await UserRepository.instance.getDiaperLogs(
        journeyId: _journeyId,
      );
      final list = ((data['entries'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (!mounted) return;
      setState(() {
        _entries = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String _formatTime(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final m = d.minute.toString().padLeft(2, '0');
    final period = d.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  void _shiftDay(int delta) {
    final next = _day.add(Duration(days: delta));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (next.isAfter(today)) return;
    setState(() => _day = next);
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime.now().subtract(const Duration(days: 90)),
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
    if (picked == null || !mounted) return;
    setState(() => _day = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _syncBabyDailyCount() async {
    try {
      final todayKey = UserRepository.dailyTaskDateKey();
      final count = _entries
          .where((e) => e['dateKey']?.toString() == todayKey)
          .length
          .clamp(0, 40);
      final items = await UserRepository.instance.getProfileToolItems(
        journeyId: _journeyId,
        toolType: _babyDailyTool,
      );
      Map<String, dynamic>? existing;
      for (final item in items) {
        if (item['id']?.toString() == todayKey) {
          existing = Map<String, dynamic>.from(item);
          break;
        }
      }
      final today = existing ??
          <String, dynamic>{
            'id': todayKey,
            'title': 'Baby care $todayKey',
            'note': 'Daily baby care stats',
            'done': false,
            'dateMs': DateTime.now().millisecondsSinceEpoch,
            'feedCount': 0,
            'diaperCount': 0,
            'sleepHours': 0,
            'tummyMin': 0,
          };
      today['diaperCount'] = count;
      today['updatedAtMs'] = DateTime.now().millisecondsSinceEpoch;
      final next = <Map<String, dynamic>>[
        today,
        ...items.where((e) => e['id']?.toString() != todayKey),
      ];
      await UserRepository.instance.saveProfileToolItems(
        journeyId: _journeyId,
        toolType: _babyDailyTool,
        items: next.take(14).toList(),
      );
      if (count > 0) {
        await UserRepository.instance.setDailyTaskDone(
          journeyId: _journeyId,
          taskId: 'diaper',
          done: true,
        );
      }
    } catch (_) {}
  }

  Future<void> _saveEntry(Map<String, dynamic> entry) async {
    setState(() => _saving = true);
    try {
      await UserRepository.instance.addDiaperLog(
        journeyId: _journeyId,
        entry: entry,
      );
      await _load();
      await _syncBabyDailyCount();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Diaper change saved'),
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

  Future<void> _confirmDelete(Map<String, dynamic> entry) async {
    final id = entry['id']?.toString() ?? '';
    if (id.isEmpty) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this change?'),
        content: const Text(
          'This removes it from your history.',
          style: TextStyle(height: 1.35),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.magenta),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _deleteEntry(id);
  }

  Future<void> _deleteEntry(String id) async {
    final previous = List<Map<String, dynamic>>.from(_entries);
    setState(() {
      _entries = [
        for (final e in _entries)
          if (e['id']?.toString() != id) e,
      ];
      _saving = true;
    });
    try {
      await UserRepository.instance.deleteDiaperLog(
        journeyId: _journeyId,
        entryId: id,
      );
      await _syncBabyDailyCount();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Removed from your history'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _entries = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openAddSheet({String initialType = 'wet'}) async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => LogDiaperScreen(
          initialType: initialType,
          initialDay: _day,
        ),
      ),
    );
    if (result == null || !mounted) return;
    await _saveEntry(result);
  }

  Future<void> _openDetail(Map<String, dynamic> entry) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final ms = (entry['createdAtMs'] as num?)?.toInt() ?? 0;
        final at = DateTime.fromMillisecondsSinceEpoch(ms);
        final note = (entry['note'] ?? '').toString().trim();
        final rash = entry['rash'] == true;
        final type = entry['type']?.toString() ?? 'wet';
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Image.asset(_iconFor(type), width: 36, height: 36),
                  const SizedBox(width: 10),
                  Text(
                    _historyTitle(type),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _formatTime(at),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              if (rash) ...[
                const SizedBox(height: 10),
                const Text(
                  'Diaper rash noted',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.magenta,
                  ),
                ),
              ],
              if (note.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  note,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textDark,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _confirmDelete(entry);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.magenta,
                    side: const BorderSide(color: AppColors.magenta),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Delete',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final history = _dayEntries;

    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F7),
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.magenta),
              )
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
                    child: SizedBox(
                      height: 48,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const Text(
                            'Diaper Tracker',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF2C2430),
                            ),
                          ),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: IconButton(
                              onPressed: () =>
                                  Navigator.of(context).maybePop(),
                              icon: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                size: 18,
                                color: Color(0xFF2C2430),
                              ),
                            ),
                          ),
                          if (_saving)
                            const Align(
                              alignment: Alignment.centerRight,
                              child: Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                  width: 18,
                                  height: 18,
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
                    child: RefreshIndicator(
                      color: AppColors.magenta,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        children: [
                          Container(
                            height: 52,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(28),
                              border: Border.all(color: _kCardBorder),
                            ),
                            child: Row(
                              children: [
                                IconButton(
                                  onPressed: () => _shiftDay(-1),
                                  icon: const Icon(
                                    Icons.chevron_left_rounded,
                                    size: 26,
                                    color: Color(0xFF2C2430),
                                  ),
                                ),
                                Expanded(
                                  child: InkWell(
                                    onTap: _pickDay,
                                    borderRadius: BorderRadius.circular(20),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Image.asset(
                                          _kCalendarIcon,
                                          width: 20,
                                          height: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            _dateLabel,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFF2C2430),
                                            ),
                                          ),
                                        ),
                                        const Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          size: 22,
                                          color: Color(0xFF2C2430),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () => _shiftDay(1),
                                  icon: const Icon(
                                    Icons.chevron_right_rounded,
                                    size: 26,
                                    color: Color(0xFF2C2430),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: _CountCard(
                                  icon: _kWetIcon,
                                  label: 'Wet',
                                  count: _countFor('wet'),
                                  onTap: () =>
                                      _openAddSheet(initialType: 'wet'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _CountCard(
                                  icon: _kDirtyIcon,
                                  label: 'Dirty',
                                  count: _countFor('dirty'),
                                  onTap: () =>
                                      _openAddSheet(initialType: 'dirty'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _CountCard(
                                  icon: _kMixedIcon,
                                  label: 'Mixed',
                                  count: _countFor('mixed'),
                                  onTap: () =>
                                      _openAddSheet(initialType: 'mixed'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          Text(
                            _isToday ? "Today's History" : 'History',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF2C2430),
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (history.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: _kCardBorder),
                              ),
                              child: Text(
                                _isToday
                                    ? 'No diaper changes logged yet today.'
                                    : 'No diaper changes logged for this day.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            )
                          else
                            for (final entry in history) ...[
                              _HistoryCard(
                                icon: _iconFor(
                                  entry['type']?.toString() ?? 'wet',
                                ),
                                title: _historyTitle(
                                  entry['type']?.toString() ?? 'wet',
                                ),
                                time: _formatTime(
                                  DateTime.fromMillisecondsSinceEpoch(
                                    (entry['createdAtMs'] as num?)?.toInt() ??
                                        0,
                                  ),
                                ),
                                onTap: () => _openDetail(entry),
                              ),
                              const SizedBox(height: 10),
                            ],
                        ],
                      ),
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                      child: SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: FilledButton(
                          onPressed: _saving ? null : () => _openAddSheet(),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFC24D7F),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                          ),
                          child: const Text(
                            'Log diaper',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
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

class _CountCard extends StatelessWidget {
  const _CountCard({
    required this.icon,
    required this.label,
    required this.count,
    required this.onTap,
  });

  final String icon;
  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kCardBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 16, 8, 14),
            child: Column(
              children: [
                Image.asset(icon, width: 32, height: 32),
                const SizedBox(height: 8),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF8A7A84),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF2C2430),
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

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.icon,
    required this.title,
    required this.time,
    required this.onTap,
  });

  final String icon;
  final String title;
  final String time;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Ink(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _kCardBorder),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
            child: Row(
              children: [
                Image.asset(icon, width: 36, height: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF2C2430),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        time,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF8A7A84),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFFB0A4AC),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
