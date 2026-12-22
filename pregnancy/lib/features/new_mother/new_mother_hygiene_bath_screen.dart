import 'package:flutter/material.dart';

import '../../core/preferences/user_preferences.dart';
import '../../core/services/user_repository.dart';
import '../../core/theme/app_colors.dart';
import 'new_mother_bath_diaper_log_forms.dart';
import 'new_mother_diaper_tracker_screen.dart';
import 'new_mother_oral_care_screen.dart';
import 'new_mother_skin_care_screen.dart';

const _kBathHero = 'assets/images/hygiene_bath_hero.jpg';
const _kIconBath = 'assets/images/hygiene_icon_bath.jpg';
const _kIconDiaper = 'assets/images/hygiene_icon_diaper.jpg';
const _kIconSkin = 'assets/images/hygiene_icon_skincare.jpg';
const _kIconOral = 'assets/images/hygiene_icon_oral.jpg';
const _kIconSponge = 'assets/images/hygiene_icon_sponge.jpg';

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

DateTime _bathAt(Map<String, dynamic> item) {
  final ms = (item['dateMs'] as num?)?.toInt() ?? 0;
  var at = ms > 0
      ? DateTime.fromMillisecondsSinceEpoch(ms)
      : DateTime.now();
  final hour = (item['hour'] as num?)?.toInt();
  final minute = (item['minute'] as num?)?.toInt();
  if (hour != null && minute != null && at.hour == 0 && at.minute == 0) {
    at = DateTime(at.year, at.month, at.day, hour, minute);
  }
  return at;
}

String _clock(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  final period = d.hour >= 12 ? 'PM' : 'AM';
  return '$h:$m $period';
}

String _dayTimeLabel(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  if (day == today) return 'Today, ${_clock(d)}';
  if (day == today.subtract(const Duration(days: 1))) {
    return 'Yesterday, ${_clock(d)}';
  }
  return '${_months[d.month - 1]} ${d.day}, ${_clock(d)}';
}

String _lastLoggedLabel(DateTime? at) {
  if (at == null) return 'Not logged yet';
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(at.year, at.month, at.day);
  if (day == today) return 'Last logged today';
  if (day == today.subtract(const Duration(days: 1))) {
    return 'Last logged yesterday';
  }
  return 'Last logged ${_months[at.month - 1]} ${at.day}';
}

/// Hygiene & Bath hub matching the baby-care mockup.
class NewMotherHygieneBathScreen extends StatefulWidget {
  const NewMotherHygieneBathScreen({
    super.key,
    this.babyName = 'Baby',
    this.daysPostpartum = 14,
  });

  final String babyName;
  final int daysPostpartum;

  @override
  State<NewMotherHygieneBathScreen> createState() =>
      _NewMotherHygieneBathScreenState();
}

class _NewMotherHygieneBathScreenState
    extends State<NewMotherHygieneBathScreen> {
  static const _journeyId = 'new_mother';

  bool _loading = true;
  List<Map<String, dynamic>> _baths = const [];
  List<Map<String, dynamic>> _skinLogs = const [];
  List<Map<String, dynamic>> _oralLogs = const [];
  List<Map<String, dynamic>> _diapers = const [];

  @override
  void initState() {
    super.initState();
    UserPreferences.instance.setJourneyId(_journeyId);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        UserRepository.instance.getProfileToolItems(
          journeyId: _journeyId,
          toolType: 'baby_baths',
        ),
        UserRepository.instance.getProfileToolItems(
          journeyId: _journeyId,
          toolType: 'baby_skin_care',
        ),
        UserRepository.instance.getProfileToolItems(
          journeyId: _journeyId,
          toolType: 'baby_oral_care',
        ),
        UserRepository.instance.getDiaperLogs(journeyId: _journeyId),
      ]);
      final diaperData = results[3] as Map<String, dynamic>;
      final diapers = ((diaperData['entries'] as List?) ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
      if (!mounted) return;
      setState(() {
        _baths = results[0] as List<Map<String, dynamic>>;
        _skinLogs = results[1] as List<Map<String, dynamic>>;
        _oralLogs = results[2] as List<Map<String, dynamic>>;
        _diapers = diapers;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Map<String, dynamic>? _latest(List<Map<String, dynamic>> items) {
    if (items.isEmpty) return null;
    final sorted = [...items]..sort(
        (a, b) => _bathAt(b).compareTo(_bathAt(a)),
      );
    return sorted.first;
  }

  String get _lastBathSubtitle {
    final bath = _latest(_baths);
    if (bath == null) return 'Not logged yet';
    final at = _bathAt(bath);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(at.year, at.month, at.day);
    if (day == today) return 'Last bath today at ${_clock(at)}';
    if (day == today.subtract(const Duration(days: 1))) {
      return 'Last bath yesterday at ${_clock(at)}';
    }
    return 'Last bath ${_months[at.month - 1]} ${at.day} at ${_clock(at)}';
  }

  int get _diaperToday {
    final key = UserRepository.dailyTaskDateKey();
    return _diapers.where((e) => e['dateKey']?.toString() == key).length;
  }

  List<_ActivityItem> get _recent {
    final items = <_ActivityItem>[];
    for (final s in _skinLogs) {
      items.add(
        _ActivityItem(
          title: 'Skin care',
          subtitle: (s['title']?.toString().trim().isNotEmpty ?? false)
              ? s['title'].toString()
              : 'Moisturizer applied',
          at: _bathAt(s),
        ),
      );
    }
    for (final d in _diapers) {
      final ms = (d['createdAtMs'] as num?)?.toInt() ?? 0;
      final at = ms > 0
          ? DateTime.fromMillisecondsSinceEpoch(ms)
          : DateTime.now();
      final type = d['type']?.toString() ?? 'wet';
      final label = switch (type) {
        'dirty' => 'Dirty diaper',
        'mixed' => 'Wet + dirty diaper',
        _ => 'Wet diaper',
      };
      items.add(
        _ActivityItem(
          title: 'Diaper change',
          subtitle: label,
          at: at,
        ),
      );
    }
    for (final b in _baths) {
      final sponge = b['bathType']?.toString() == 'sponge';
      items.add(
        _ActivityItem(
          title: 'Bath',
          subtitle: sponge ? 'Sponge bath' : 'Regular bath',
          at: _bathAt(b),
        ),
      );
    }
    for (final o in _oralLogs) {
      items.add(
        _ActivityItem(
          title: 'Oral care',
          subtitle: (o['title']?.toString().trim().isNotEmpty ?? false)
              ? o['title'].toString()
              : 'Gums wiped',
          at: _bathAt(o),
        ),
      );
    }
    items.sort((a, b) => b.at.compareTo(a.at));
    return items.take(6).toList();
  }

  Future<void> _open(Widget page) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => page),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F7),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 16, 4),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 18,
                      color: Color(0xFF2C2430),
                    ),
                  ),
                  const Expanded(
                    child: Text(
                      'Hygiene & Bath',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2C2430),
                      ),
                    ),
                  ),
                ],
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
                        padding: const EdgeInsets.fromLTRB(0, 0, 0, 28),
                        children: [
                          Image.asset(
                            _kBathHero,
                            width: double.infinity,
                            fit: BoxFit.fitWidth,
                            filterQuality: FilterQuality.high,
                            errorBuilder: (context, error, stackTrace) =>
                                const SizedBox(
                              height: 140,
                              child: Icon(
                                Icons.bathtub_outlined,
                                size: 56,
                                color: AppColors.magenta,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Today's Hygiene",
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF2C2430),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                _HygieneRow(
                                  iconAsset: _kIconBath,
                                  title: 'Bath Tracker',
                                  subtitle: _lastBathSubtitle,
                                  onTap: () => _open(
                                    NewMotherBathTrackerScreen(
                                      babyName: widget.babyName,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _HygieneRow(
                                  iconAsset: _kIconDiaper,
                                  title: 'Diaper Tracker',
                                  subtitle: _diaperToday <= 0
                                      ? 'No changes today'
                                      : '$_diaperToday ${_diaperToday == 1 ? 'change' : 'changes'} today',
                                  onTap: () => _open(
                                    const NewMotherDiaperTrackerScreen(),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _HygieneRow(
                                  iconAsset: _kIconSkin,
                                  title: 'Skin Care',
                                  subtitle: _lastLoggedLabel(
                                    _latest(_skinLogs) == null
                                        ? null
                                        : _bathAt(_latest(_skinLogs)!),
                                  ),
                                  onTap: () => _open(
                                    const NewMotherSkinCareScreen(),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _HygieneRow(
                                  iconAsset: _kIconOral,
                                  title: 'Oral Care',
                                  subtitle: _lastLoggedLabel(
                                    _latest(_oralLogs) == null
                                        ? null
                                        : _bathAt(_latest(_oralLogs)!),
                                  ),
                                  onTap: () => _open(
                                    NewMotherOralCareScreen(
                                      daysPostpartum: widget.daysPostpartum,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 22),
                                const Text(
                                  'Recent Activity',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF2C2430),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                if (_recent.isEmpty)
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                    child: const Text(
                                      'No hygiene activity yet. Log a bath, diaper, or care step to see it here.',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        height: 1.4,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  )
                                else
                                  _RecentActivityCard(items: _recent),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivityItem {
  const _ActivityItem({
    required this.title,
    required this.subtitle,
    required this.at,
  });

  final String title;
  final String subtitle;
  final DateTime at;
}

class _HygieneRow extends StatelessWidget {
  const _HygieneRow({
    required this.iconAsset,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String iconAsset;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
          child: Row(
            children: [
              Image.asset(
                iconAsset,
                width: 42,
                height: 42,
                fit: BoxFit.contain,
              ),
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
                      subtitle,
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
    );
  }
}

class _RecentActivityCard extends StatelessWidget {
  const _RecentActivityCard({required this.items});

  final List<_ActivityItem> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++)
            _ActivityRow(
              item: items[i],
              isLast: i == items.length - 1,
            ),
        ],
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.item, required this.isLast});

  final _ActivityItem item;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 18,
            child: Column(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(top: 4),
                  decoration: const BoxDecoration(
                    color: Color(0xFFE8A0B8),
                    shape: BoxShape.circle,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: const Color(0xFFF3D6E2),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 8 : 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF2C2430),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.subtitle,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF8A7A84),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    _dayTimeLabel(item.at),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF8A7A84),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bath Tracker — last bath, history, and Log bath.
class NewMotherBathTrackerScreen extends StatefulWidget {
  const NewMotherBathTrackerScreen({
    super.key,
    this.babyName = 'Baby',
  });

  final String babyName;

  @override
  State<NewMotherBathTrackerScreen> createState() =>
      _NewMotherBathTrackerScreenState();
}

class _NewMotherBathTrackerScreenState
    extends State<NewMotherBathTrackerScreen> {
  static const _journeyId = 'new_mother';
  static const _toolType = 'baby_baths';

  bool _loading = true;
  List<Map<String, dynamic>> _baths = const [];
  late DateTime _day;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _day = DateTime(now.year, now.month, now.day);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final baths = await UserRepository.instance.getProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
      );
      if (!mounted) return;
      setState(() {
        _baths = [...baths]..sort(
            (a, b) => _bathAt(b).compareTo(_bathAt(a)),
          );
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  String get _dayLabel {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final prefix = _day == today ? 'Today, ' : '';
    return '$prefix${_months[_day.month - 1]} ${_day.day}, ${_day.year}';
  }

  Map<String, dynamic>? get _lastBath =>
      _baths.isEmpty ? null : _baths.first;

  String _bathTitle(Map<String, dynamic> bath) {
    if (bath['bathType']?.toString() == 'sponge') return 'Sponge bath';
    final title = bath['title']?.toString().trim() ?? '';
    if (title.toLowerCase().contains('sponge')) return 'Sponge bath';
    return 'Regular bath';
  }

  String _bathDetail(Map<String, dynamic> bath) {
    final type = _bathTitle(bath);
    if (type == 'Sponge bath') return 'Sponge bath · Soft cloth';
    return 'Regular bath · Warm water';
  }

  Future<void> _shiftDay(int delta) async {
    final next = _day.add(Duration(days: delta));
    final today = DateTime.now();
    final todayOnly = DateTime(today.year, today.month, today.day);
    if (next.isAfter(todayOnly)) return;
    setState(() => _day = next);
  }

  Future<void> _logBath() async {
    final saved = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => LogBathScreen(initialDay: _day),
      ),
    );
    if (saved == null || !mounted) return;
    final next = [saved, ..._baths];
    setState(() => _baths = next);
    try {
      await UserRepository.instance.saveProfileToolItems(
        journeyId: _journeyId,
        toolType: _toolType,
        items: next.take(60).toList(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bath saved'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final last = _lastBath;
    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F7),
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
                      'Bath Tracker',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF2C2430),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 18,
                          color: Color(0xFF2C2430),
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
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                onPressed: () => _shiftDay(-1),
                                icon: const Icon(
                                  Icons.chevron_left_rounded,
                                  color: Color(0xFF2C2430),
                                ),
                              ),
                              const Icon(
                                Icons.calendar_today_outlined,
                                size: 16,
                                color: AppColors.magenta,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _dayLabel,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF2C2430),
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () => _shiftDay(1),
                                icon: const Icon(
                                  Icons.chevron_right_rounded,
                                  color: Color(0xFF2C2430),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              Image.asset(
                                _kIconBath,
                                width: 52,
                                height: 52,
                                fit: BoxFit.contain,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Last Bath',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF8A7A84),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      last == null
                                          ? 'Not logged yet'
                                          : _dayTimeLabel(_bathAt(last)),
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF2C2430),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      last == null
                                          ? 'Log a bath to start tracking'
                                          : _bathDetail(last),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: Color(0xFF8A7A84),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'History',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF2C2430),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_baths.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Text(
                              'No baths logged yet. Tap Log bath to add the first one.',
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.4,
                                color: AppColors.textMuted,
                              ),
                            ),
                          )
                        else
                          for (final bath in _baths) ...[
                            _BathHistoryTile(
                              title: _bathTitle(bath),
                              subtitle: _dayTimeLabel(_bathAt(bath)),
                              sponge: bath['bathType']?.toString() == 'sponge' ||
                                  (bath['title']
                                          ?.toString()
                                          .toLowerCase()
                                          .contains('sponge') ??
                                      false),
                            ),
                            const SizedBox(height: 10),
                          ],
                      ],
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
                    onPressed: _loading ? null : _logBath,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFC24D7F),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                    ),
                    child: const Text(
                      'Log bath',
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

class _BathHistoryTile extends StatelessWidget {
  const _BathHistoryTile({
    required this.title,
    required this.subtitle,
    required this.sponge,
  });

  final String title;
  final String subtitle;
  final bool sponge;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Image.asset(
            sponge ? _kIconSponge : _kIconBath,
            width: 40,
            height: 40,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF2C2430),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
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
    );
  }
}

class _CareLogScreen extends StatefulWidget {
  const _CareLogScreen({
    required this.title,
    required this.toolType,
    required this.iconAsset,
    required this.options,
  });

  final String title;
  final String toolType;
  final String iconAsset;
  final List<String> options;

  @override
  State<_CareLogScreen> createState() => _CareLogScreenState();
}

class _CareLogScreenState extends State<_CareLogScreen> {
  static const _journeyId = 'new_mother';

  bool _loading = true;
  bool _saving = false;
  List<Map<String, dynamic>> _logs = const [];
  late String _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.options.first;
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final logs = await UserRepository.instance.getProfileToolItems(
        journeyId: _journeyId,
        toolType: widget.toolType,
      );
      if (!mounted) return;
      setState(() {
        _logs = [...logs]..sort(
            (a, b) => _bathAt(b).compareTo(_bathAt(a)),
          );
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final now = DateTime.now();
    final entry = <String, dynamic>{
      'id': '${widget.toolType}_${now.millisecondsSinceEpoch}',
      'title': _selected,
      'note': '',
      'done': true,
      'dateMs': now.millisecondsSinceEpoch,
      'hour': now.hour,
      'minute': now.minute,
      'dateKey': UserRepository.dailyTaskDateKey(now),
    };
    final next = [entry, ..._logs];
    try {
      await UserRepository.instance.saveProfileToolItems(
        journeyId: _journeyId,
        toolType: widget.toolType,
        items: next.take(60).toList(),
      );
      if (!mounted) return;
      setState(() {
        _logs = next;
        _saving = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${widget.title} logged'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(UserRepository.instance.messageFor(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF5F7),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF5F7),
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: Color(0xFF2C2430),
          ),
        ),
        title: Text(
          widget.title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: Color(0xFF2C2430),
          ),
        ),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.magenta),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Image.asset(
                        widget.iconAsset,
                        width: 48,
                        height: 48,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _logs.isEmpty
                              ? 'Not logged yet'
                              : _lastLoggedLabel(_bathAt(_logs.first)),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF2C2430),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'What did you do?',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF2C2430),
                  ),
                ),
                const SizedBox(height: 10),
                for (final option in widget.options) ...[
                  Material(
                    color: _selected == option
                        ? const Color(0xFFF8E4EC)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      onTap: () => setState(() => _selected = option),
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                option,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF2C2430),
                                ),
                              ),
                            ),
                            Icon(
                              _selected == option
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_off_rounded,
                              color: AppColors.magenta,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.magenta,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(26),
                      ),
                    ),
                    child: Text(
                      _saving ? 'Saving…' : 'Log ${widget.title.toLowerCase()}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                if (_logs.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  const Text(
                    'History',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF2C2430),
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final log in _logs.take(12))
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              log['title']?.toString() ?? widget.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF2C2430),
                              ),
                            ),
                          ),
                          Text(
                            _dayTimeLabel(_bathAt(log)),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textMuted,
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
